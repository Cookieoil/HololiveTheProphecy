-- Three ways the health checks could report a sick store as healthy, and one bound that could
-- take the health check down at the worst possible moment.
--
-- 1. **`ingest_stalled` healed itself.** 015 compared the window with the one before it, so a
--    total outage was `critical` for exactly `p_window_hours` (24 h by default) and then flipped
--    back to `ok` - both windows empty, which is the shape of a fresh deploy. The longer the
--    outage ran, the quieter the check got. It now asks whether the store has *ever* received a
--    run: an empty store stays quiet (a new deployment pages nobody), and a store that has
--    stopped stays `critical` until something arrives again.
--
-- 2. **A paused or wedged retention job looked scheduled.** `retention_scheduled` read
--    `cron.job` without its `active` flag, so a job somebody paused reported `ok` while the store
--    grew; and `retention_ran` only judged the latest run's *status*, so an hourly job whose last
--    run was three days ago still reported `ok` as long as that run had succeeded. Both now say
--    what they mean: a paused job is `critical`, and a run older than two hours (the schedule 016
--    installs is hourly) is `critical` too.
--
-- 3. **Two throttling verdicts were invisible.** `rate_limit_pressure` counted only per-IP
--    *request* caps, so (a) a client refused for sending too many *events* in one batch - the
--    counter increments once per request, so its request count stays at 1 - read as healthy, and
--    (b) the shared breaker refusing everybody read as healthy by design, because 020 reported it
--    but never judged it. The breaker now has its own verdict and its own advice, and the event
--    cap has one too. Both thresholds are parameters, because both live in `supabase secrets
--    set` (`RATE_LIMIT_MAX_EVENTS`, `RATE_LIMIT_GLOBAL_MAX_REQUESTS`) where no migration can
--    read them.
--
-- 4. **The ops view could overflow mid-incident.** 022 summed the sharded breaker into `int`
--    columns, and a flood is exactly when those sums are large: `22003` would abort the health
--    call that was supposed to describe the flood. The sums are clamped to the `int` ceiling
--    instead, so the view keeps its column types (a `create or replace view` cannot change one)
--    and cannot fail on the numbers it exists to report.
--
-- The signature gains two arguments, and PostgreSQL resolves `check_telemetry_health()` by
-- arity: a defaulted argument does not extend the zero-argument call, it makes it ambiguous. So
-- the ten-argument function replaces the eight-argument one (dropped first, as 020 dropped 015's),
-- and because a fresh function body is a fresh default ACL, the revoke/grant block is re-stated
-- below. Do not alter the argument list here without re-stating it.
--
-- Apply with: `supabase db push` (or `psql -f 023_health_verdicts_that_cannot_go_quiet.sql`).

drop function if exists public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int);

-- ---------------------------------------------------------------------------
-- The checks. One row per check:
--   check_name  a stable identifier, safe to key an alert or a dashboard on
--   severity    ok | warning | critical
--   observed    what the numbers are right now, in words
--   threshold   what would have to be true for this check to stay quiet
--   advice      where to go next (Server/OPS_RUNBOOK.md)
-- ---------------------------------------------------------------------------
create or replace function public.check_telemetry_health(
    p_window_hours               int     default 24,
    p_clock_skew_secs            int     default 86400,
    p_debug_share_pct            numeric default 25,
    p_storage_bytes              bigint  default 2147483648,
    p_storage_critical_bytes     bigint  default 6442450944,
    p_raw_context_days           int     default 60,
    p_retention_backlog_rows     bigint  default 25000,
    p_rate_limit_bucket_requests int     default 30,
    p_rate_limit_bucket_events   int     default 6000,
    p_rate_limit_global_requests int     default 2000
)
returns table (
    check_name text,
    severity   text,
    observed   text,
    threshold  text,
    advice     text
)
language plpgsql
-- Runs with the caller's privileges, like 009/010/011/014/016/019/020: the operator (the service
-- role, or a privileged psql) already bypasses RLS, so INVOKER is enough and keeps this out of
-- every privilege-escalation path.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_hours          int := greatest(coalesce(p_window_hours, 24), 1);
    v_window         interval;
    v_now            timestamptz := now();
    v_recent         int := 0;
    v_previous       int := 0;
    v_last_received  timestamptz;
    v_skewed         int := 0;
    v_debris         int := 0;
    v_bytes          bigint := 0;
    v_warn_bytes     bigint := greatest(coalesce(p_storage_bytes, 0), 0);
    v_crit_bytes     bigint := greatest(coalesce(p_storage_critical_bytes, 0), 0);
    v_raw_days       int := greatest(coalesce(p_raw_context_days, 0), 0);
    v_backlog_limit  bigint := greatest(coalesce(p_retention_backlog_rows, 0), 0);
    v_ip_cap         int := greatest(coalesce(p_rate_limit_bucket_requests, 0), 0);
    v_ip_event_cap   int := greatest(coalesce(p_rate_limit_bucket_events, 0), 0);
    v_global_cap     int := greatest(coalesce(p_rate_limit_global_requests, 0), 0);
    v_backlog        bigint := 0;
    v_turn_backlog   bigint := 0;
    v_pressure       int := 0;
    v_event_pressure int := 0;
    v_buckets        int := 0;
    v_breaker_seen   int := 0;
    v_breaker_events int := 0;
    v_sched          text;
    v_active         boolean;
    v_last_status    text;
    v_last_start     timestamptz;
begin
    v_window := make_interval(hours => v_hours);

    -- 1. Is anything arriving at all? A store that has *ever* received a run and now has none in
    --    the window is the signature of a broken pipeline, however long the outage has lasted -
    --    015's comparison with the previous window went quiet after one window, which is exactly
    --    when somebody needs the page. A store that never had traffic stays quiet: both windows
    --    are empty and there is nothing to have stopped.
    select count(*) into v_recent
      from telemetry_runs
     where received_at >= v_now - v_window;
    select count(*) into v_previous
      from telemetry_runs
     where received_at >= v_now - (v_window * 2)
       and received_at <  v_now - v_window;
    select max(received_at) into v_last_received
      from telemetry_runs;

    if v_recent = 0 and v_last_received is not null then
        return query select 'ingest_stalled', 'critical',
            format('0 run(s) in the last %s h; the last run arrived %s',
                   v_hours, v_last_received),
            format('at least one run in %s h', v_hours),
            'the pipeline is down: check the function and gateway logs, then Server/OPS_RUNBOOK.md section 1';
    else
        return query select 'ingest_stalled', 'ok',
            format('%s run(s) in the last %s h (%s in the window before)',
                   v_recent, v_hours, v_previous),
            format('at least one run in %s h', v_hours),
            'none';
    end if;

    -- 2. Is the store still bounded? 011's prune only bounds it if something runs it, and 013's
    --    schedule needs pg_cron - which is exactly the step a deploy can silently miss. A job
    --    somebody paused is the same failure with a greener-looking schedule, so `active` is read
    --    too.
    if exists (select 1 from pg_extension where extname = 'pg_cron') then
        select schedule, active into v_sched, v_active
          from cron.job where jobname = 'telemetry-retention';
        if v_sched is null then
            return query select 'retention_scheduled', 'critical',
                'pg_cron is installed but there is no telemetry-retention job',
                'an active cron job named telemetry-retention',
                'the store is unbounded: run the cron.schedule snippet in Server/README.md (OPS_RUNBOOK.md section 1)';
        elsif not coalesce(v_active, true) then
            return query select 'retention_scheduled', 'critical',
                format('the telemetry-retention job exists but is paused (active = false, schedule %s)', v_sched),
                'an active cron job named telemetry-retention',
                'the store is unbounded while the job is paused: cron.alter_job(job_id, active => true), then OPS_RUNBOOK.md section 1';
        else
            return query select 'retention_scheduled', 'ok',
                format('telemetry-retention is scheduled (%s)', v_sched),
                'an active cron job named telemetry-retention',
                'none';
        end if;
    else
        return query select 'retention_scheduled', 'ok',
            'pg_cron is not installed: the database does not schedule retention',
            'an active cron job named telemetry-retention',
            'none (schedule the prune from outside the database if pg_cron is unavailable)';
    end if;

    -- 2b. Is the job that keeps the store bounded actually *succeeding*, and recently? A
    --     scheduled job that throws every night is the failure a schedule alone hides; a job
    --     whose last success was days ago is the failure a status alone hides, because `failed`
    --     is the only status 016 looked for. 016 schedules the sweep hourly, so two hours
    --     without a run means the scheduler stopped, not that the store is quiet.
    if to_regclass('cron.job_run_details') is not null then
        select d.status, d.start_time into v_last_status, v_last_start
          from cron.job_run_details d
          join cron.job j on j.jobid = d.jobid
         where j.jobname = 'telemetry-retention'
         order by d.start_time desc
         limit 1;

        if v_last_status = 'failed' then
            return query select 'retention_ran', 'critical',
                format('the last telemetry-retention run failed (started %s)', v_last_start),
                'the most recent telemetry-retention run succeeded',
                'read cron.job_run_details.return_message for this job, then Server/OPS_RUNBOOK.md section 3b';
        elsif v_last_start is not null and v_last_start < v_now - interval '2 hours' then
            return query select 'retention_ran', 'critical',
                format('the last telemetry-retention run started %s, more than two hours ago for an hourly job', v_last_start),
                'a telemetry-retention run in the last two hours',
                'the sweep has stopped running: check cron.job and the scheduler, then Server/OPS_RUNBOOK.md section 3b';
        elsif v_last_status is null then
            return query select 'retention_ran', 'ok',
                'the telemetry-retention job has not run yet',
                'the most recent telemetry-retention run succeeded',
                'none (it has not been due since it was scheduled; check again after the next run)';
        else
            return query select 'retention_ran', 'ok',
                format('the last telemetry-retention run is %s (started %s)', v_last_status, v_last_start),
                'the most recent telemetry-retention run succeeded',
                'none';
        end if;
    else
        return query select 'retention_ran', 'ok',
            'the database records no retention run (no cron.job_run_details)',
            'the most recent telemetry-retention run succeeded',
            'none (schedule the prune from outside the database if pg_cron is unavailable)';
    end if;

    -- 3. A client clock that is wrong skews every time-based reading, and it is the client's to
    --    get wrong. The 86400 default matches the window v_ops_ingest_daily calls skewed, so the
    --    view and this check agree unless an operator deliberately changes one of them.
    select count(*) into v_skewed
      from telemetry_runs
     where received_at >= v_now - v_window
       and started_at is not null
       and abs(extract(epoch from (received_at - started_at))) > p_clock_skew_secs;

    if v_skewed > 0 then
        return query select 'clock_skew', 'warning',
            format('%s of %s run(s) in the window are more than %s s off the server clock',
                   v_skewed, v_recent, p_clock_skew_secs),
            format('more than %s s between started_at and received_at', p_clock_skew_secs),
            'the client clock is wrong: see v_ops_ingest_daily.clock_skewed_runs';
    else
        return query select 'clock_skew', 'ok',
            format('no run in the window is more than %s s off the server clock', p_clock_skew_secs),
            format('more than %s s between started_at and received_at', p_clock_skew_secs),
            'none';
    end if;

    -- 4. A developer build reaching players means the build pipeline shipped the wrong binary,
    --    and it is the one way a run can be in the store yet never belong in a balance number.
    if v_recent > 0 then
        select count(*) into v_debris
          from telemetry_runs
         where received_at >= v_now - v_window
           and (is_debug_build or was_debug_tainted);

        if (v_debris::numeric * 100.0 / v_recent) > p_debug_share_pct then
            return query select 'debug_share', 'warning',
                format('%s of %s run(s) in the window are a developer build or tester-tainted (%s%%)',
                       v_debris, v_recent, round(v_debris::numeric * 100.0 / v_recent, 1)),
                format('more than %s%% of the window''s runs', p_debug_share_pct),
                'the build pipeline may have shipped a developer build: see v_ops_versions';
        else
            return query select 'debug_share', 'ok',
                format('%s of %s run(s) in the window are debug or tainted', v_debris, v_recent),
                format('more than %s%% of the window''s runs', p_debug_share_pct),
                'none';
        end if;
    else
        return query select 'debug_share', 'ok',
            'no runs in the window to judge',
            format('more than %s%% of the window''s runs', p_debug_share_pct),
            'none';
    end if;

    -- 5. How full is the disk? Two thresholds, because the two failures are different in kind:
    --    past `p_storage_bytes` the store is getting expensive (a warning, and the answer is to
    --    read the footprint and a dry-run prune); past `p_storage_critical_bytes` the plan quota
    --    is close and the endpoint stops accepting writes. A 5xx there is transient to the
    --    client, so every run stays queued and the only visible symptom is telemetry that
    --    quietly stopped - which is why that tier is critical and pages. A critical threshold of
    --    0 disables the tier, exactly as a retention window of 0 turns that tier off in 011.
    select coalesce(sum(total_bytes), 0) into v_bytes from v_ops_storage_footprint;

    if v_crit_bytes > 0 and v_bytes > v_crit_bytes then
        return query select 'storage_growth', 'critical',
            format('the telemetry relations hold %s bytes, past the %s-byte critical line (warning at %s)',
                   v_bytes, v_crit_bytes, v_warn_bytes),
            format('more than %s bytes', v_crit_bytes),
            'the database is close to its quota: dry-run the prune now, then Server/OPS_RUNBOOK.md section 3b';
    elsif v_bytes > v_warn_bytes then
        return query select 'storage_growth', 'warning',
            format('the telemetry relations hold %s bytes, past the %s-byte warning line (critical at %s)',
                   v_bytes, v_warn_bytes, v_crit_bytes),
            format('more than %s bytes', v_warn_bytes),
            'run a dry-run prune and read the footprint: Server/OPS_RUNBOOK.md section 3b';
    else
        return query select 'storage_growth', 'ok',
            format('the telemetry relations hold %s bytes (warning at %s, critical at %s)',
                   v_bytes, v_warn_bytes, v_crit_bytes),
            format('more than %s bytes', v_warn_bytes),
            'none';
    end if;

    -- 6. Is the compaction *keeping up*, rather than merely succeeding? `retention_ran` proves
    --    each hourly call finished, and the raw-context tier clears at most `p_batch_limit`
    --    decisions and `p_batch_limit` turns per call, so its daily ceiling is finite. Arrival
    --    above that ceiling makes the backlog grow monotonically while every other check stays
    --    green - the store just gets bigger until the 2 GiB line trips. The scan stops at the
    --    threshold plus one, so it is bounded by the answer rather than by the table, and the
    --    turn count is capped at whatever is left of that bound after the decisions, because the
    --    two together are one number. `p_raw_context_days` mirrors 011's default of 60; a window
    --    of 0 turns the tier off there, so there is no backlog to keep up with here either.
    if v_raw_days > 0 then
        select count(*) into v_backlog
          from (
              select 1
                from telemetry_decisions d
               where (d.offered_options is not null or d.immediate_outcome is not null)
                 and exists (
                     select 1 from telemetry_runs r
                      where r.run_id = d.run_id
                        and r.received_at < v_now - make_interval(days => v_raw_days)
                 )
               limit v_backlog_limit + 1
          ) decision_rows;

        if v_backlog <= v_backlog_limit then
            select count(*) into v_turn_backlog
              from (
                  select 1
                    from telemetry_turns t
                   where (t.intents_json is not null or t.hand_start_json is not null
                          or t.enemy_damage_json is not null)
                     and exists (
                         select 1 from telemetry_runs r
                          where r.run_id = t.run_id
                            and r.received_at < v_now - make_interval(days => v_raw_days)
                     )
                   limit (v_backlog_limit + 1) - v_backlog
              ) turn_rows;

            v_backlog := v_backlog + v_turn_backlog;
        end if;
    end if;

    if v_backlog > v_backlog_limit then
        return query select 'retention_backlog', 'warning',
            format('at least %s row(s) on runs older than %s days still carry their verbose context (counting stopped at %s)',
                   v_backlog, v_raw_days, v_backlog_limit + 1),
            format('at most %s such row(s)', v_backlog_limit),
            'the sweep is not keeping up: dry-run the prune to read the real backlog, then Server/OPS_RUNBOOK.md section 2';
    else
        return query select 'retention_backlog', 'ok',
            format('%s row(s) on runs older than %s days still carry their verbose context (limit %s)',
                   v_backlog, v_raw_days, v_backlog_limit),
            format('at most %s such row(s)', v_backlog_limit),
            'none';
    end if;

    -- 7. Is the endpoint throttling real clients? 017 made the per-IP window and the shared
    --    breaker one atomic call and 012 exposed the live buckets as v_ops_rate_limit_pressure,
    --    but nothing read that view on a schedule - so a flood looks like a healthy store, because
    --    a refusal is a *dip* in ingest volume and `ingest_stalled` only looks for zero.
    --
    --    Three verdicts, because they need three different playbooks:
    --      * a per-IP bucket at its request cap - one address being refused;
    --      * a per-IP bucket at its event cap - a client whose batches are too large (the counter
    --        increments once per request, so its request count can sit at 1 while it is refused);
    --      * the shared breaker at its own cap - the endpoint throttling everybody, which 020
    --        reported but never judged, so the worst case of all read as `ok`.
    --
    --    A bucket at a cap is a client that has been refused at least once: the counter increments
    --    before it decides. The `global` bucket is the aggregate every caller draws on (the literal
    --    key `GLOBAL_BUCKET` in rate_limit.ts, summed across shards by 022), so it is judged
    --    separately and never counted as a per-IP bucket. Both caps are parameters because both
    --    live in `supabase secrets set` (RATE_LIMIT_MAX_EVENTS, RATE_LIMIT_GLOBAL_MAX_REQUESTS),
    --    where no migration can read them.
    select count(*),
           count(*) filter (where bucket_key <> 'global' and request_count >= v_ip_cap),
           count(*) filter (where bucket_key <> 'global'
                              and v_ip_event_cap > 0
                              and event_count >= v_ip_event_cap),
           coalesce(max(case when bucket_key = 'global' then request_count end), 0),
           coalesce(max(case when bucket_key = 'global' then event_count end), 0)
      into v_buckets, v_pressure, v_event_pressure, v_breaker_seen, v_breaker_events
      from v_ops_rate_limit_pressure;

    if v_pressure > 0 then
        return query select 'rate_limit_pressure', 'warning',
            format('%s of %s live bucket(s) reached the %s-request cap (the shared breaker saw %s)',
                   v_pressure, v_buckets, v_ip_cap, v_breaker_seen),
            format('no per-IP bucket at or past %s requests in the last hour', v_ip_cap),
            'someone is being throttled: read v_ops_rate_limit_pressure, then Server/OPS_RUNBOOK.md section 3a';
    elsif v_event_pressure > 0 then
        return query select 'rate_limit_pressure', 'warning',
            format('%s of %s live bucket(s) reached the %s-event cap without reaching the request cap (the shared breaker saw %s)',
                   v_event_pressure, v_buckets, v_ip_event_cap, v_breaker_seen),
            format('no per-IP bucket at or past %s events in the last hour', v_ip_event_cap),
            'a client is sending oversized batches: read v_ops_rate_limit_pressure, then Server/OPS_RUNBOOK.md section 3a';
    elsif v_global_cap > 0 and v_breaker_seen >= v_global_cap then
        return query select 'rate_limit_pressure', 'warning',
            format('the shared breaker saw %s request(s) in the last hour, at or past its %s-request cap (%s event(s) across its shards)',
                   v_breaker_seen, v_global_cap, v_breaker_events),
            format('the shared breaker under %s requests in the last hour', v_global_cap),
            'the whole endpoint is throttling everyone, not one address: read v_ops_rate_limit_pressure and the edge limits, then Server/OPS_RUNBOOK.md section 3a';
    else
        return query select 'rate_limit_pressure', 'ok',
            format('%s live bucket(s) in the last hour, none at the %s-request cap (the shared breaker saw %s)',
                   v_buckets, v_ip_cap, v_breaker_seen),
            format('no per-IP bucket at or past %s requests in the last hour', v_ip_cap),
            'none';
    end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Lock the function down.
--
-- This block is not optional here: the function was *dropped* above to change its arity, so
-- unlike 020's `create or replace` there is no preserved ACL to lean on - a new function body
-- starts with EXECUTE granted to PUBLIC. Guarded rather than unconditional, exactly like
-- 008-022: the migration test applies this chain to a plain PostgreSQL that may have none of
-- these roles, and each step is a no-op where the role does not exist.
-- ---------------------------------------------------------------------------
revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int) from public;

do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int) to service_role';
    end if;
end $$;

-- ---------------------------------------------------------------------------
-- The sweep's bucket cleanup, batched.
--
-- 021 moved expired-bucket cleanup here and made it the only thing that clears
-- telemetry_rate_limits, deleting everything older than two hours in one statement. That is
-- fine at indie traffic and is not fine during the flood that creates the rows: a botnet with
-- a fresh address per request can leave millions of buckets in two hours, and one DELETE of all
-- of them is a long transaction holding row locks on the table the counter is still writing.
-- The committed path now deletes in `p_batch_limit * 10`-row statements until the eligible set
-- is empty, and reports the total it cleared, exactly as 021 did. The dry run is unchanged: it
-- reports the whole eligible backlog, the number a scheduler logs before it commits.
-- ---------------------------------------------------------------------------
create or replace function public.prune_telemetry_data(
    p_debug_retention_days int     default 14,
    p_raw_context_days     int     default 60,
    p_run_retention_days   int     default 180,
    p_batch_limit          int     default 1000,
    p_dry_run              boolean default false
)
returns jsonb
language plpgsql
-- Runs with the caller's privileges: the scheduler (pg_cron or a privileged psql) already
-- bypasses RLS, so no definer escalation is needed, and INVOKER keeps this function out of
-- every privilege-escalation path the way 008/009/010/011/021 keep the views and the RPCs in line.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_now        timestamptz := now();
    v_debug_days int := greatest(coalesce(p_debug_retention_days, 0), 0);
    v_raw_days   int := greatest(coalesce(p_raw_context_days, 0), 0);
    v_run_days   int := greatest(coalesce(p_run_retention_days, 0), 0);
    v_batch      int := greatest(coalesce(p_batch_limit, 0), 1);
    v_noise      int := 0;
    v_decisions  int := 0;
    v_turns      int := 0;
    v_expired    int := 0;
    v_balances   int := 0;
    v_buckets    int := 0;
    v_swept      int := 0;
begin
    -- 1. Operational debris: developer builds, tester-tainted runs and orphan skeletons.
    if v_debug_days > 0 then
        if p_dry_run then
            -- A dry run reports the whole eligible backlog, the number a scheduler logs
            -- before it commits. The committed path below reports what it actually cleared
            -- instead, so this full-table count is not paid twice on the live path.
            select count(*) into v_noise
              from telemetry_runs
             where received_at < v_now - make_interval(days => v_debug_days)
               and (is_debug_build or was_debug_tainted
                    or (start_received_at is null and end_received_at is null));
        else
            delete from telemetry_runs
             where run_id in (
                select run_id from telemetry_runs
                 where received_at < v_now - make_interval(days => v_debug_days)
                   and (is_debug_build or was_debug_tainted
                        or (start_received_at is null and end_received_at is null))
                 order by received_at
                 limit v_batch
             );
            get diagnostics v_noise = row_count;
        end if;
    end if;

    -- 2. Compact the verbose JSONB on older runs, keeping every promoted scalar column.
    if v_raw_days > 0 then
        if p_dry_run then
            -- Only a dry run needs the eligible backlog, so the two EXISTS probes over the
            -- decisions and turns tables run on that path alone; the committed path reports
            -- the rows it actually compacted (below) rather than counting them first.
            select count(*) into v_decisions
              from telemetry_decisions d
             where (d.offered_options is not null or d.immediate_outcome is not null)
               and exists (
                   select 1 from telemetry_runs r
                    where r.run_id = d.run_id
                      and r.received_at < v_now - make_interval(days => v_raw_days)
               );

            select count(*) into v_turns
              from telemetry_turns t
             where (t.intents_json is not null or t.hand_start_json is not null
                    or t.enemy_damage_json is not null)
               and exists (
                   select 1 from telemetry_runs r
                    where r.run_id = t.run_id
                      and r.received_at < v_now - make_interval(days => v_raw_days)
               );
        else
            -- Batched by `ctid`, because neither table has a single-column key: a first
            -- sweep over a large backlog must not rewrite the whole table in one transaction.
            update telemetry_decisions d
               set offered_options = null, immediate_outcome = null
             where d.ctid in (
                select b.ctid
                  from telemetry_decisions b
                 where (b.offered_options is not null or b.immediate_outcome is not null)
                   and exists (
                       select 1 from telemetry_runs r
                        where r.run_id = b.run_id
                          and r.received_at < v_now - make_interval(days => v_raw_days)
                   )
                 limit v_batch
             );
            get diagnostics v_decisions = row_count;

            update telemetry_turns t
               set intents_json = null, hand_start_json = null, enemy_damage_json = null
             where t.ctid in (
                select b.ctid
                  from telemetry_turns b
                 where (b.intents_json is not null or b.hand_start_json is not null
                        or b.enemy_damage_json is not null)
                   and exists (
                       select 1 from telemetry_runs r
                        where r.run_id = b.run_id
                          and r.received_at < v_now - make_interval(days => v_raw_days)
                   )
                 limit v_batch
             );
            get diagnostics v_turns = row_count;
        end if;
    end if;

    -- 3. Age out whole runs, in batches, cascading to their turns and decisions.
    if v_run_days > 0 then
        if p_dry_run then
            select count(*) into v_expired
              from telemetry_runs
             where received_at < v_now - make_interval(days => v_run_days);
        else
            delete from telemetry_runs
             where run_id in (
                select run_id from telemetry_runs
                 where received_at < v_now - make_interval(days => v_run_days)
                 order by received_at
                 limit v_batch
             );
            get diagnostics v_expired = row_count;
        end if;

        -- A balance fingerprint no surviving run references is dead weight. The count is the
        -- number reported on both paths (the delete below is not batched), so it always runs.
        select count(*) into v_balances
          from balance_versions bv
         where bv.first_seen_at < v_now - make_interval(days => v_run_days)
           and not exists (
               select 1 from telemetry_runs r where r.balance_hash = bv.balance_hash
           );

        if not p_dry_run then
            delete from balance_versions bv
             where bv.first_seen_at < v_now - make_interval(days => v_run_days)
               and not exists (
                   select 1 from telemetry_runs r where r.balance_hash = bv.balance_hash
               );
        end if;
    end if;

    -- 4. Expired rate-limit buckets are throwaway (010 marks the table UNLOGGED), and since
    --    021 removed the counter's sampled 1% prune this sweep is the only thing that clears
    --    them - hourly, per 016. Two hours, not 011's one day: with nothing else helping, a
    --    day of keys is a day of rows, and two hours is still comfortably past any window the
    --    counter accepts. A dry run reports the eligible backlog; a committed call clears it in
    --    bounded statements and reports the total, so one flood-sized backlog is not one
    --    transaction.
    if p_dry_run then
        select count(*) into v_buckets
          from telemetry_rate_limits
         where window_start < v_now - interval '2 hours';
    else
        loop
            delete from telemetry_rate_limits
             where ctid in (
                select ctid
                  from telemetry_rate_limits
                 where window_start < v_now - interval '2 hours'
                 limit greatest(v_batch * 10, 1000)
             );
            get diagnostics v_swept = row_count;
            v_buckets := v_buckets + v_swept;
            exit when v_swept = 0;
        end loop;
    end if;

    return jsonb_build_object(
        'dry_run',                 p_dry_run,
        'noise_runs',              v_noise,
        'compacted_decisions',     v_decisions,
        'compacted_turns',         v_turns,
        'expired_runs',            v_expired,
        'orphan_balance_versions', v_balances,
        'rate_limit_buckets',      v_buckets
    );
end;
$$;

-- ---------------------------------------------------------------------------
-- The ops view, overflow-safe.
--
-- 022's sums are cast back to `int` to keep the column types a `create or replace view` cannot
-- change - and a sharded breaker under a flood is exactly the input that overflows them, so the
-- health check would die on `22003` in the middle of the incident it exists to describe. Clamping
-- each sum to the `int` ceiling keeps the types, keeps the ordering and cannot fail; a number at
-- 2 147 483 647 is already "everything", which is all the check needs to know.
-- ---------------------------------------------------------------------------
create or replace view public.v_ops_rate_limit_pressure as
select
    case
        when bucket_key = 'global' or bucket_key like 'global:%' then 'global'
        else bucket_key
    end                                        as bucket_key,
    min(window_start)                          as window_start,
    least(sum(request_count), 2147483647)::int as request_count,
    least(sum(event_count), 2147483647)::int   as event_count,
    least(sum(request_count + event_count), 2147483647)::int as total_activity
from telemetry_rate_limits
where window_start > now() - interval '1 hour'
group by 1
order by event_count desc, request_count desc;

-- ---------------------------------------------------------------------------
-- Re-state the lock-down from 012/022 (and the service_role grant from 018) on the redefined
-- view, including the revoke from PUBLIC that 022 relied on the role guards to imply: a view runs
-- with its owner's privileges unless `security_invoker` is set, and PUBLIC holds no privilege on
-- a fresh object only until something grants it - say so rather than assume it.
-- ---------------------------------------------------------------------------
do $$
declare
    invoker_ok boolean := current_setting('server_version_num')::int >= 150000;
begin
    if invoker_ok then
        execute 'alter view public.v_ops_rate_limit_pressure set (security_invoker = true)';
    end if;
    execute 'revoke all on public.v_ops_rate_limit_pressure from public';
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on public.v_ops_rate_limit_pressure from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on public.v_ops_rate_limit_pressure from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant select on public.v_ops_rate_limit_pressure to service_role';
    end if;
end $$;
