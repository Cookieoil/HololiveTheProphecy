-- `ingest_stalled` is a traffic SLA at launch; before launch it was measuring the calendar.
--
-- 023 made the check critical whenever a store that has *ever* received a run has none in the
-- window - the right verdict for a shipped game, and the wrong one for a project that has not
-- shipped yet: a quiet day is then indistinguishable from an outage, the hourly poll goes red
-- every time play falls quiet, and the channel that has to be believed on launch day is muted
-- long before it. The fix is an argument for the *expectation*, not a blind spot for the check:
-- `p_expect_traffic = false` downgrades `ingest_stalled` alone to `ok` and keeps reporting the
-- last arrival, so a paused window is still visible in the poll's output.
--
-- The default is `true`, so the launch-safe posture is the one nothing has to remember and a
-- caller that never passes the argument is judged exactly as 023 judged it. Turning the
-- expectation off is not a gap in coverage: `Server/check_health.sql` documents the flag, and
-- `.github/workflows/health_check.yml` probes the ingest path itself every hour with an empty
-- batch - Worker, Edge Function and database in one `POST {}` that writes nothing - so a broken
-- pipeline is still caught within the hour with no player traffic at all.
--
-- Signature note: `check_telemetry_health` gains a twelfth argument, and PostgreSQL resolves the
-- zero-argument call by arity, so the eleven-argument function is dropped first - as 019, 020,
-- 023 and 025 each dropped the arity before theirs. A fresh body starts with EXECUTE granted to
-- PUBLIC, so the revoke/grant block is re-stated for it at the end of this file. Everything the
-- body does apart from the `ingest_stalled` branch is 025's, unchanged.
--
-- Apply with: `supabase db push` (or `psql -f 029_ingest_stalled_expects_traffic.sql`).

-- ---------------------------------------------------------------------------
-- The verdict function, with the traffic expectation as its twelfth argument.
-- ---------------------------------------------------------------------------
drop function if exists public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int);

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
    p_rate_limit_global_requests int     default 2000,
    p_rate_limit_global_events   int     default 400000,
    p_expect_traffic             boolean default true
)
returns table (
    check_name text,
    severity   text,
    observed   text,
    threshold  text,
    advice     text
)
language plpgsql
-- Runs with the caller's privileges, like 009/010/011/014/016/019/020/023: the operator (the
-- service role, or a privileged psql) already bypasses RLS, so INVOKER is enough and keeps this
-- out of every privilege-escalation path.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_hours            int := greatest(coalesce(p_window_hours, 24), 1);
    v_window           interval;
    v_now              timestamptz := now();
    v_recent           int := 0;
    v_previous         int := 0;
    v_last_received    timestamptz;
    v_skewed           int := 0;
    v_debris           int := 0;
    v_bytes            bigint := 0;
    v_warn_bytes       bigint := greatest(coalesce(p_storage_bytes, 0), 0);
    v_crit_bytes       bigint := greatest(coalesce(p_storage_critical_bytes, 0), 0);
    v_raw_days         int := greatest(coalesce(p_raw_context_days, 0), 0);
    v_backlog_limit    bigint := greatest(coalesce(p_retention_backlog_rows, 0), 0);
    v_ip_cap           int := greatest(coalesce(p_rate_limit_bucket_requests, 0), 0);
    v_ip_event_cap     int := greatest(coalesce(p_rate_limit_bucket_events, 0), 0);
    v_global_cap       int := greatest(coalesce(p_rate_limit_global_requests, 0), 0);
    v_global_event_cap int := greatest(coalesce(p_rate_limit_global_events, 0), 0);
    v_backlog          bigint := 0;
    v_turn_backlog     bigint := 0;
    v_pressure         int := 0;
    v_event_pressure   int := 0;
    v_buckets          int := 0;
    v_breaker_seen     int := 0;
    v_breaker_events   int := 0;
    v_sched            text;
    v_active           boolean;
    v_last_status      text;
    v_last_start       timestamptz;
    v_expect           boolean := coalesce(p_expect_traffic, true);
begin
    v_window := make_interval(hours => v_hours);

    -- 1. Is anything arriving at all? A store that has *ever* received a run and now has none in
    --    the window is the signature of a broken pipeline, however long the outage has lasted -
    --    015's comparison with the previous window went quiet after one window, which is exactly
    --    when somebody needs the page. A store that never had traffic stays quiet: both windows
    --    are empty and there is nothing to have stopped.
    --
    --    `p_expect_traffic` is the one case that is not a verdict on the pipeline: a project
    --    still in development has no players, so an empty window measures the calendar. Off, the
    --    check degrades to `ok` and keeps reporting the last arrival, so the pause is visible in
    --    the poll's output rather than silent - and the workflow's own ingest probe covers the
    --    pipeline meanwhile. It is this check only: retention, storage and the rate-limit
    --    verdicts keep their severity.
    select count(*) into v_recent
      from telemetry_runs
     where received_at >= v_now - v_window;
    select count(*) into v_previous
      from telemetry_runs
     where received_at >= v_now - (v_window * 2)
       and received_at <  v_now - v_window;
    select max(received_at) into v_last_received
      from telemetry_runs;

    if v_recent = 0 and v_last_received is not null and v_expect then
        return query select 'ingest_stalled', 'critical',
            format('0 run(s) in the last %s h; the last run arrived %s',
                   v_hours, v_last_received),
            format('at least one run in %s h', v_hours),
            'the pipeline is down: check the function and gateway logs, then Server/OPS_RUNBOOK.md section 1';
    elsif not v_expect then
        return query select 'ingest_stalled', 'ok',
            format('no traffic expected (p_expect_traffic = false): %s run(s) in the last %s h, the last arrived %s',
                   v_recent, v_hours, coalesce(v_last_received::text, 'never')),
            'none while p_expect_traffic is false',
            'none - the health poll probes the ingest path itself; drop EXPECT_LIVE_TRAFFIC on the monitoring environment once players are expected';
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
    --    Four verdicts, because they need four different playbooks, and the shared breaker is
    --    asked about *first*: a flood large enough to be worth alerting on reaches the per-IP
    --    caps and the breaker together, and 023's order answered that compound state with the
    --    per-address advice every time, hiding the one finding that says every player is being
    --    refused.
    --
    --      * the shared breaker at its request cap - the endpoint throttling everybody;
    --      * the shared breaker at its *event* cap - the same thing reached by batch size, which
    --        800 full batches trip long before 2000 requests do (`p_rate_limit_global_events`);
    --      * a per-IP bucket at its request cap - one address being refused;
    --      * a per-IP bucket at its event cap - a client whose batches are too large (the counter
    --        increments once per request, so its request count can sit at 1 while it is refused).
    --
    --    A bucket at a cap is a client that has been refused at least once: the counter increments
    --    before it decides. The `global` bucket is the aggregate every caller draws on (the literal
    --    key `GLOBAL_BUCKET` in rate_limit.ts, summed across shards by 022), so it is judged
    --    separately and never counted as a per-IP bucket. Every cap is a parameter because every
    --    one lives in `supabase secrets set` (RATE_LIMIT_MAX_REQUESTS, RATE_LIMIT_MAX_EVENTS,
    --    RATE_LIMIT_GLOBAL_MAX_REQUESTS, RATE_LIMIT_GLOBAL_MAX_EVENTS), where no migration can
    --    read them - and a cap of 0 means "not enforced" there, so it disables its own verdict
    --    here rather than counting every bucket as past it.
    select count(*),
           count(*) filter (where bucket_key <> 'global'
                              and v_ip_cap > 0
                              and request_count >= v_ip_cap),
           count(*) filter (where bucket_key <> 'global'
                              and v_ip_event_cap > 0
                              and event_count >= v_ip_event_cap),
           coalesce(max(case when bucket_key = 'global' then request_count end), 0),
           coalesce(max(case when bucket_key = 'global' then event_count end), 0)
      into v_buckets, v_pressure, v_event_pressure, v_breaker_seen, v_breaker_events
      from v_ops_rate_limit_pressure;

    if v_global_cap > 0 and v_breaker_seen >= v_global_cap then
        return query select 'rate_limit_pressure', 'warning',
            format('the shared breaker saw %s request(s) in the last hour, at or past its %s-request cap (%s event(s) across its shards)',
                   v_breaker_seen, v_global_cap, v_breaker_events),
            format('the shared breaker under %s requests in the last hour', v_global_cap),
            'the whole endpoint is throttling everyone, not one address: read v_ops_rate_limit_pressure and the edge limits, then Server/OPS_RUNBOOK.md section 3a';
    elsif v_global_event_cap > 0 and v_breaker_events >= v_global_event_cap then
        return query select 'rate_limit_pressure', 'warning',
            format('the shared breaker carried %s event(s) in the last hour, at or past its %s-event cap (%s request(s) across its shards)',
                   v_breaker_events, v_global_event_cap, v_breaker_seen),
            format('the shared breaker under %s events in the last hour', v_global_event_cap),
            'the whole endpoint is throttling everyone and the batches are too large: read v_ops_rate_limit_pressure and the edge limits, then Server/OPS_RUNBOOK.md section 3a';
    elsif v_pressure > 0 then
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
-- Not optional here: the eleven-argument function was *dropped* above to change its arity, so
-- there is no preserved ACL to lean on - a fresh function body starts with EXECUTE granted to
-- PUBLIC. Guarded rather than unconditional, exactly like 008-028: the migration test applies
-- this chain to a plain PostgreSQL that may have none of these roles, and each step is a no-op
-- where the role does not exist.
-- ---------------------------------------------------------------------------
revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean) from public;
do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean) to service_role';
    end if;
end $$;
