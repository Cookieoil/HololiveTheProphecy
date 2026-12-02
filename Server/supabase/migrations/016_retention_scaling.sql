-- Retention that keeps up, and a health check that notices when it does not.
--
-- 011 built the batched, dry-runnable prune and 013 scheduled it once a day. Two gaps have
-- surfaced since:
--
--   1. Throughput. `prune_telemetry_data` retires at most `p_batch_limit` (1000) decisions and
--      1000 turns per call, and 013 ran it once a day - so the raw-context tier could drop at
--      most 1000 decision rows a day. A run carries 30-40 decisions, so roughly 25-35 runs a day
--      already arrives faster than the sweep clears it, and the backlog it has to walk grows
--      without bound. This migration reschedules the job to run hourly, which raises the daily
--      ceiling to `24 * p_batch_limit` while leaving every individual call bounded exactly as 011
--      promised, and adds the partial indexes the two compaction scans need so choosing a batch
--      stays a bounded lookup instead of a full table scan that gets slower every day.
--
--   2. Verification. `check_telemetry_health` (015) proves the retention job is *scheduled*; it
--      cannot tell that the job has been *failing* every night, which is the failure mode a
--      scheduled-but-broken prune has. This migration redefines the function to add one check -
--      `retention_ran` - that reads `cron.job_run_details` and reports the last run's outcome, so
--      a prune that throws is visible instead of silent.
--
-- Apply with: `supabase db push` (or `psql -f 016_retention_scaling.sql`).

-- ---------------------------------------------------------------------------
-- 1. The indexes the compaction scans need.
--
-- 011's raw-context tier walks `telemetry_decisions` / `telemetry_turns` for the rows that still
-- carry their verbose JSONB, then takes the first `p_batch_limit` of them. Without an index that
-- selection is a full table scan, and it gets slower as the table grows - exactly when the sweep
-- most needs to keep up. A partial index holds only the not-yet-compacted rows, so the scan is
-- proportional to the backlog rather than the table, and it shrinks as the compaction proceeds
-- (an updated row leaves the partial index behind).
-- ---------------------------------------------------------------------------
create index if not exists telemetry_decisions_verbose_idx
    on telemetry_decisions (run_id)
 where offered_options is not null or immediate_outcome is not null;

create index if not exists telemetry_turns_verbose_idx
    on telemetry_turns (run_id)
 where intents_json is not null or hand_start_json is not null
    or enemy_damage_json is not null;

-- ---------------------------------------------------------------------------
-- 2. Reschedule the prune to run hourly.
--
-- Same two promises 013 makes, and the same idempotence: the job is created only where `pg_cron`
-- is installed, is cleared by name first so re-applying can never leave two sweeps racing over
-- the same tables, and is a no-op that prints a notice on a plain PostgreSQL. What changes is
-- only the interval - `0 * * * *` instead of `0 3 * * *` - which multiplies the daily ceiling by
-- 24 without raising the per-call bound the WAL safety rests on.
-- ---------------------------------------------------------------------------
do $do$
declare
    v_job_id bigint;
begin
    if not exists (select 1 from pg_extension where extname = 'pg_cron') then
        raise notice 'pg_cron is not installed: telemetry retention is NOT rescheduled (enable pg_cron, then see Server/OPS_RUNBOOK.md section 1)';
        return;
    end if;

    delete from cron.job where jobname = 'telemetry-retention';

    v_job_id := cron.schedule('telemetry-retention', '0 * * * *',
                              'select public.prune_telemetry_data();');

    raise notice 'telemetry retention rescheduled as cron job % (hourly at :00)', v_job_id;
end
$do$;

-- ---------------------------------------------------------------------------
-- 3. The health check, with the retention run's own outcome added.
--
-- 015's five checks and their thresholds are unchanged; the one addition is `retention_ran`,
-- described at the point it is emitted below. The signature is byte-for-byte 015's, so this is a
-- `create or replace` and the ACL 015 set on the function (EXECUTE revoked from PUBLIC / anon /
-- authenticated, granted to service_role) is preserved - `create or replace` keeps a function's
-- privileges, and only a changed signature would silently hand out a fresh default. Do not alter
-- the argument list here without re-stating that revoke/grant block.
-- ---------------------------------------------------------------------------
create or replace function public.check_telemetry_health(
    p_window_hours     int     default 24,
    p_clock_skew_secs  int     default 86400,
    p_debug_share_pct  numeric default 25,
    p_storage_bytes    bigint  default 2147483648
)
returns table (
    check_name text,
    severity   text,
    observed   text,
    threshold  text,
    advice     text
)
language plpgsql
-- Runs with the caller's privileges, like 009/010/011/014: the operator (the service role, or a
-- privileged psql) already bypasses RLS, so INVOKER is enough and keeps this out of every
-- privilege-escalation path.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_hours       int := greatest(coalesce(p_window_hours, 24), 1);
    v_window      interval;
    v_now         timestamptz := now();
    v_recent      int := 0;
    v_previous    int := 0;
    v_skewed      int := 0;
    v_debris      int := 0;
    v_bytes       bigint := 0;
    v_sched       text;
    v_last_status text;
    v_last_start  timestamptz;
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

    -- 5. The quota is the one limit that takes the endpoint down when it is hit, and it grows
    --    quietly - so the number the retention sweep is judged against is itself checked.
    select coalesce(sum(total_bytes), 0) into v_bytes from v_ops_storage_footprint;

    if v_bytes > p_storage_bytes then
        return query select 'storage_growth', 'warning',
            format('the telemetry relations hold %s bytes', v_bytes),
            format('more than %s bytes', p_storage_bytes),
            'run a dry-run prune and read the footprint: Server/OPS_RUNBOOK.md section 3b';
    else
        return query select 'storage_growth', 'ok',
            format('the telemetry relations hold %s bytes', v_bytes),
            format('more than %s bytes', p_storage_bytes),
            'none';
    end if;
end;
$$;

-- `create or replace` above preserved 015's ACL on this function (EXECUTE revoked from PUBLIC,
-- `anon` and `authenticated`, granted to service_role), so nothing is re-stated here - and the
-- migration test still asserts that boundary, so a future signature change that silently reset
-- it would fail there rather than in production.



