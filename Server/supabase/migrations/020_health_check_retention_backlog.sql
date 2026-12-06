-- Two failures the store has, that every existing check reports as healthy.
--
-- 015/016/019 answer "is anything arriving, is retention scheduled and running, is the clock
-- right, is the build clean, is the disk full". Two of the failures this store actually has
-- slip through all of them:
--
--   1. **Retention falls behind while succeeding.** 016 gave the sweep an hourly schedule and
--      a per-call bound (`p_batch_limit`, 1000 decisions and 1000 turns), so its daily ceiling
--      is `24 * p_batch_limit` rows. `retention_ran` proves each call *completed* - it cannot
--      see that the calls are not keeping up with what arrives. A run carries 30-40 decisions,
--      so the ceiling is finite, and once arrival outruns it the backlog grows monotonically
--      while `retention_ran` stays `ok` every hour. The store only tells anyone once it passes
--      the storage line, which is 2 GiB later. ADR 0006 names this exact signal - "high
--      `expired_runs` across several days" - as the trigger that would reopen the partitioning
--      question, and until now it was a number a human had to go and look for.
--
--   2. **The endpoint is throttling clients, and nobody is told.** `v_ops_rate_limit_pressure`
--      (012) was built to answer "is anyone being throttled", and 017 made the per-IP window
--      and the shared breaker one atomic call - but nothing ever *reads* the view on a schedule.
--      A flood therefore looks like a healthy store: runs are being refused, so ingest volume
--      dips, and a dip is not what `ingest_stalled` looks for (it wants zero). Meanwhile a real
--      player behind a shared address is being handed 429s.
--
-- Both are added here as checks that return a row whether or not they fire, exactly like 015's,
-- and both thresholds are parameters so an operator can tighten one call without a migration -
-- which matters more here than anywhere else in this function, because the rate-limit threshold
-- has to track `RATE_LIMIT_MAX_REQUESTS`, and that is a `supabase secrets set` value rather than
-- anything a migration can read.
--
-- The signature gains three arguments, and PostgreSQL resolves `check_telemetry_health()` by
-- arity: a defaulted argument would make the zero-argument call ambiguous rather than extend it,
-- so the eight-argument function replaces the five-argument one. A fresh function body is also a
-- fresh default ACL (EXECUTE to PUBLIC), so 019's revoke/grant block is re-stated below. Do not
-- alter the argument list here without re-stating that block.
--
-- Apply with: `supabase db push` (or `psql -f 020_health_check_retention_backlog.sql`).

drop function if exists public.check_telemetry_health(int, int, numeric, bigint, bigint);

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
    p_rate_limit_bucket_requests int     default 30
)
returns table (
    check_name text,
    severity   text,
    observed   text,
    threshold  text,
    advice     text
)
language plpgsql
-- Runs with the caller's privileges, like 009/010/011/014/016/019: the operator (the service
-- role, or a privileged psql) already bypasses RLS, so INVOKER is enough and keeps this out of
-- every privilege-escalation path.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_hours         int := greatest(coalesce(p_window_hours, 24), 1);
    v_window        interval;
    v_now           timestamptz := now();
    v_recent        int := 0;
    v_previous      int := 0;
    v_skewed        int := 0;
    v_debris        int := 0;
    v_bytes         bigint := 0;
    v_warn_bytes    bigint := greatest(coalesce(p_storage_bytes, 0), 0);
    v_crit_bytes    bigint := greatest(coalesce(p_storage_critical_bytes, 0), 0);
    v_raw_days      int := greatest(coalesce(p_raw_context_days, 0), 0);
    v_backlog_limit bigint := greatest(coalesce(p_retention_backlog_rows, 0), 0);
    v_ip_cap        int := greatest(coalesce(p_rate_limit_bucket_requests, 0), 0);
    v_backlog       bigint := 0;
    v_turn_backlog  bigint := 0;
    v_pressure      int := 0;
    v_buckets       int := 0;
    v_breaker_seen  int := 0;
    v_sched         text;
    v_last_status   text;
    v_last_start    timestamptz;
begin
    v_window := make_interval(hours => v_hours);

    -- 1. Is anything arriving at all? A quiet window after a busy one is the signature of a
    --    broken pipeline rather than of a game nobody played - and on a store that has never had
    --    traffic both windows are empty, so a fresh deploy does not page anyone.
    select count(*) into v_recent
      from telemetry_runs
     where received_at >= v_now - v_window;
    select count(*) into v_previous
      from telemetry_runs
     where received_at >= v_now - (v_window * 2)
       and received_at <  v_now - v_window;

    if v_recent = 0 and v_previous > 0 then
        return query select 'ingest_stalled', 'critical',
            format('0 run(s) in the last %s h; %s in the %s h before that',
                   v_hours, v_previous, v_hours),
            format('no run received in %s h while the window before it had some', v_hours),
            'the pipeline is down: check the function and gateway logs, then Server/OPS_RUNBOOK.md section 1';
    else
        return query select 'ingest_stalled', 'ok',
            format('%s run(s) in the last %s h (%s in the window before)',
                   v_recent, v_hours, v_previous),
            format('at least one run in %s h', v_hours),
            'none';
    end if;

    -- 2. Is the store still bounded? 011's prune only bounds it if something runs it, and 013's
    --    schedule needs pg_cron - which is exactly the step a deploy can silently miss.
    if exists (select 1 from pg_extension where extname = 'pg_cron') then
        select schedule into v_sched from cron.job where jobname = 'telemetry-retention';
        if v_sched is null then
            return query select 'retention_scheduled', 'critical',
                'pg_cron is installed but there is no telemetry-retention job',
                'a cron job named telemetry-retention',
                'the store is unbounded: run the cron.schedule snippet in Server/README.md (OPS_RUNBOOK.md section 1)';
        else
            return query select 'retention_scheduled', 'ok',
                format('telemetry-retention is scheduled (%s)', v_sched),
                'a cron job named telemetry-retention',
                'none';
        end if;
    else
        return query select 'retention_scheduled', 'ok',
            'pg_cron is not installed: the database does not schedule retention',
            'a cron job named telemetry-retention',
            'none (schedule the prune from outside the database if pg_cron is unavailable)';
    end if;

    -- 2b. Is the job that keeps the store bounded actually *succeeding*? 015 proves the job is
    --     scheduled; a job that is scheduled and throwing every night is the failure a schedule
    --     alone hides, and it is the failure this store actually has - the store simply grows
    --     while every other check stays green. `cron.job_run_details` records the outcome of each
    --     run, so its most recent row for the job is the signal. Guarded on the relation's own
    --     existence as well as the extension's: `job_run_details` arrived in a later pg_cron than
    --     `job` did, and a health check must not fail on a deployment running the older one.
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
    --
    --    * past `p_storage_bytes` the store is getting expensive - a warning, and the answer is
    --      to read the footprint and a dry-run prune (003b in the runbook);
    --    * past `p_storage_critical_bytes` the plan quota is close, and the failure waiting
    --      there is not "expensive" but "the endpoint stops accepting writes". A 5xx there is
    --      transient to the client, so every run stays queued and the only visible symptom is
    --      telemetry that quietly stopped - which is why this one is critical and pages.
    --
    --    A critical threshold of 0 disables the tier (an operator who would rather keep the
    --    single warning line), exactly as a retention window of 0 turns that tier off in 011.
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

    -- 6. Is the compaction *keeping up*, rather than merely succeeding? This is the gap between
    --    016 and this migration: `retention_ran` proves each hourly call finished, and the
    --    raw-context tier clears at most `p_batch_limit` decisions and `p_batch_limit` turns per
    --    call, so its daily ceiling is finite. Arrival above that ceiling makes the backlog grow
    --    monotonically while every other check stays green - the store just gets bigger until the
    --    2 GiB line trips, which is months of lead time on a slow leak and none at all on a fast
    --    one.
    --
    --    The backlog is "rows that still carry their verbose JSONB on a run older than the
    --    raw-context window", which is exactly what 011's tier 2 selects. The scan stops at the
    --    threshold plus one, so it is bounded by the answer rather than by the table: the check
    --    only ever needs to know *is it past the line*, never by how much. The turn count is
    --    capped at whatever is left of that bound after the decisions, because the two together
    --    are one number - bounding each at the full limit would report up to twice the threshold
    --    and leave the "counting stopped at" figure in the advice wrong. A decision count already
    --    past the line skips the second scan altogether: the verdict cannot change.
    --
    --    `p_raw_context_days` mirrors 011's default of 60. It is a mirror, not a read - the sweep
    --    takes its windows per call, so an operator who shortens them makes the real backlog
    --    smaller than this thinks, which errs toward staying quiet. A window of 0 turns the tier
    --    off in 011, and there is then no backlog to keep up with, so this stays quiet too.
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
    --    A bucket at the cap is a client that has been refused at least once: the counter
    --    increments before it decides, so `request_count >= cap` means "a request in this window
    --    was over". The `global` bucket is the shared breaker every caller draws on (the literal
    --    key `GLOBAL_BUCKET` in rate_limit.ts), so it is reported separately - it being near its
    --    cap is the endpoint throttling everyone, not one address.
    --
    --    `p_rate_limit_bucket_requests` has to track `RATE_LIMIT_MAX_REQUESTS` on the deployed
    --    function (default 30, the same default rate_limit.ts ships), which is why it is a
    --    parameter: that value lives in `supabase secrets set`, not in any migration.
    --
    --    The cap is a filter on the *counting*, not a `where` on the scan: that is what keeps the
    --    breaker's own count a reading rather than a second verdict. A `where request_count >=
    --    cap` would report the shared breaker as 0 whenever it is merely below the per-IP cap,
    --    which is the ordinary state of a healthy endpoint and exactly what the advice line
    --    exists to disprove.
    select count(*),
           count(*) filter (where bucket_key <> 'global' and request_count >= v_ip_cap),
           coalesce(max(case when bucket_key = 'global' then request_count end), 0)
      into v_buckets, v_pressure, v_breaker_seen
      from v_ops_rate_limit_pressure;

    if v_pressure > 0 then
        return query select 'rate_limit_pressure', 'warning',
            format('%s of %s live bucket(s) reached the %s-request cap (the shared breaker saw %s)',
                   v_pressure, v_buckets, v_ip_cap, v_breaker_seen),
            format('no per-IP bucket at or past %s requests in the last hour', v_ip_cap),
            'someone is being throttled: read v_ops_rate_limit_pressure, then Server/OPS_RUNBOOK.md section 3a';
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
-- Supabase grants EXECUTE on a new function to PUBLIC by default and publishes every public
-- function under /rest/v1/rpc/. This one reads no personal data - only counts and byte sizes -
-- but it does report the operational picture, so it is locked down the way 011/014/015/019 are
-- rather than left open for an anon-key holder to poll.
--
-- This block is not optional here: the function was *dropped* above to change its arity, so
-- unlike 016's `create or replace` there is no preserved ACL to lean on - a new function body
-- starts with EXECUTE granted to PUBLIC. Guarded rather than unconditional, exactly like
-- 008-020: the migration test applies this chain to a plain PostgreSQL that may have none of
-- these roles, and each step is a no-op where the role does not exist.
-- ---------------------------------------------------------------------------
revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int) from public;

do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int) to service_role';
    end if;
end $$;

