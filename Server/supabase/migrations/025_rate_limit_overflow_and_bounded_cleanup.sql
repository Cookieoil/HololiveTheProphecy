-- Four layers that only meet a flood, and broke on it: an ops view whose sum overflowed, a
-- counter that could, a throttling verdict a flood could mask, and a sweep whose "bounded" loop
-- was bounded per statement rather than per call.
--
--   1. **The ops view died on the numbers it exists to report.** 023 clamped every sum to the
--      `int` ceiling so a flood could not raise `22003` - but `total_activity` summed
--      `request_count + event_count` *inside* the clamp, and `int4 + int4` is evaluated in
--      `int4`, so one bucket near the ceiling raised `22003` before `sum()` or `least()` ran.
--      That took the view down and the health call that reads it with it, in the middle of the
--      incident the view exists for. Both terms widen to `bigint` before they are added now.
--
--   2. **The counter could overflow, and an overflow reads as "allow".** `request_count` and
--      `event_count` are `int`, and `check_ingest_rate_limits` increments them unconditionally -
--      including for a bucket already past its cap, which is exactly the state a flood produces.
--      `rate_limit.ts` reads *any* RPC error as a transient database blip and fails open (the
--      right posture for a blip, the wrong one for a flood), so overflow was a hole in the very
--      limiter counting it. The increments saturate at the `int` ceiling instead, which every
--      comparison downstream already reads as "over the cap".
--
--   3. **A masked breaker, and an event ceiling nobody judged.** `rate_limit_pressure` tested
--      the per-IP caps *before* the shared breaker, so the one scenario that matters - addresses
--      being refused *and* the endpoint-wide breaker tripping - always reported "someone is
--      being throttled" and never "the whole endpoint is". Nor was the breaker's *event* ceiling
--      (`RATE_LIMIT_GLOBAL_MAX_EVENTS`) checked, though the check already read the number: 800
--      full batches trip it, well under the 2000-request ceiling it was judged on alone. The
--      breaker is judged first now, on both ceilings, with `p_rate_limit_global_events` as the
--      parameter for the second.
--
--   4. **The bucket sweep was not bounded per call.** 023 deletes in `p_batch_limit * 10`-row
--      statements until the eligible set is empty, and calls that "so one flood-sized backlog is
--      not one transaction" - but a plpgsql function cannot commit between statements, so a
--      backlog bigger than a few statements still ran to completion inside a single transaction
--      (or died at `statement_timeout`) and rolled the noise, compaction and age tiers back with
--      it. A call now spends at most ten such statements and reports what it cleared, so a
--      backlog drains over several hourly runs instead of one uncommittable pass.
--
-- Signature note: `check_telemetry_health` gains an eleventh argument, and PostgreSQL resolves
-- the zero-argument call by arity, so a defaulted argument does not extend it - the ten-argument
-- function is dropped first, as 020 dropped 015's and 023 dropped 020's. A fresh function body
-- starts with EXECUTE granted to PUBLIC, so the revoke/grant block is re-stated for it below.
-- The three routines whose signature is unchanged are `create or replace`, which keeps their
-- ACLs, and need no re-statement.
--
-- Apply with: `supabase db push` (or `psql -f 025_rate_limit_overflow_and_bounded_cleanup.sql`).

-- ---------------------------------------------------------------------------
-- 1. The ops view, overflow-safe on every sum.
--
-- Columns, order, types, the `global`/`global:*` collapse and the hour filter are 022/023's,
-- unchanged - `create or replace view` cannot change a column type, and the health check reads
-- this shape. What changes is one expression: the addition widens to `bigint` before it runs, so
-- only `sum()`'s own (already `bigint`) result reaches `least()`.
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
    least(sum(request_count::bigint + event_count::bigint), 2147483647)::int as total_activity
from telemetry_rate_limits
where window_start > now() - interval '1 hour'
group by 1
order by event_count desc, request_count desc;

-- Re-state the lock-down 012/022/023 set, including both readers: `service_role` (018) and
-- `analytics_reader` (024), whose SELECT on every `v_*` view the migration test asserts. A view
-- runs with its owner's privileges unless `security_invoker` is set, and that needs PostgreSQL
-- 15+, so the step is guarded exactly like 008/012/022/023.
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
    if exists (select 1 from pg_roles where rolname = 'analytics_reader') then
        execute 'grant select on public.v_ops_rate_limit_pressure to analytics_reader';
    end if;
end $$;

-- ---------------------------------------------------------------------------
-- 2. The counter, with saturating increments.
--
-- The signature, the two-bucket order (per-IP first, the breaker only for a request the per-IP
-- window did not already refuse) and the returned jsonb are 017/021's, unchanged. The only edit
-- is in the two `on conflict do update` clauses: the fresh-window arms still write `1` / the
-- request's cost, and the incrementing arms widen to `bigint` and land on the `int` ceiling
-- instead of overflowing. A bucket pinned at 2147483647 is past any cap a deployment sets, so
-- every `<=` comparison below reads it exactly as the flood it is - which is the answer an
-- overflow (and the `fail_open` that followed it) never gave.
-- ---------------------------------------------------------------------------
create or replace function public.check_ingest_rate_limits(
    p_ip_key              text,
    p_global_key          text,
    p_event_cost          int,
    p_max_requests        int,
    p_max_events          int,
    p_global_max_requests int,
    p_global_max_events   int,
    p_window_seconds      int
)
returns jsonb
language plpgsql
-- Runs with the caller's privileges: the Edge Function connects as the service role (which
-- bypasses RLS), so no definer escalation is needed, and INVOKER keeps this function out of
-- every privilege-escalation path the way 008/009/010 keep the views and the RPCs in line.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_now      timestamptz := now();
    v_window_s int := greatest(coalesce(p_window_seconds, 60), 1);
    v_max_req  int := greatest(coalesce(p_max_requests, 0), 0);
    v_max_evt  int := greatest(coalesce(p_max_events, 0), 0);
    v_gmax_req int := greatest(coalesce(p_global_max_requests, 0), 0);
    v_gmax_evt int := greatest(coalesce(p_global_max_events, 0), 0);
    v_cost     int := greatest(coalesce(p_event_cost, 0), 0);
    v_requests int;
    v_events   int;
    v_window   timestamptz;
begin
    -- 1. The per-IP window, when there is an address to bucket on. Judged first, and
    --    returned from immediately when it is over, so the shared breaker is never advanced
    --    for a request that was already refused.
    if p_ip_key is not null and p_ip_key <> '' then
        insert into telemetry_rate_limits as rl (bucket_key, window_start, request_count, event_count)
        values (p_ip_key, v_now, 1, v_cost)
        on conflict (bucket_key) do update set
            window_start  = case
                when rl.window_start + make_interval(secs => v_window_s) <= v_now then v_now
                else rl.window_start
            end,
            request_count = case
                when rl.window_start + make_interval(secs => v_window_s) <= v_now then 1
                else least(rl.request_count::bigint + 1, 2147483647)::int
            end,
            event_count   = case
                when rl.window_start + make_interval(secs => v_window_s) <= v_now then v_cost
                else least(rl.event_count::bigint + v_cost::bigint, 2147483647)::int
            end
        returning request_count, event_count, window_start
        into v_requests, v_events, v_window;

        if not ((v_max_req = 0 or v_requests <= v_max_req)
            and (v_max_evt = 0 or v_events <= v_max_evt)) then
            return jsonb_build_object(
                'allowed', false,
                'scope', 'ip',
                'remaining_requests', greatest(v_max_req - v_requests, 0),
                'remaining_events', greatest(v_max_evt - v_events, 0),
                'retry_after_seconds',
                    greatest(1, ceil(extract(epoch from
                        (v_window + make_interval(secs => v_window_s) - v_now)))::int)
            );
        end if;
    end if;

    -- 2. The shared breaker. Always reached unless the per-IP window already refused above,
    --    and the only limit for a caller that presented no address.
    if p_global_key is not null and p_global_key <> '' then
        insert into telemetry_rate_limits as rl (bucket_key, window_start, request_count, event_count)
        values (p_global_key, v_now, 1, v_cost)
        on conflict (bucket_key) do update set
            window_start  = case
                when rl.window_start + make_interval(secs => v_window_s) <= v_now then v_now
                else rl.window_start
            end,
            request_count = case
                when rl.window_start + make_interval(secs => v_window_s) <= v_now then 1
                else least(rl.request_count::bigint + 1, 2147483647)::int
            end,
            event_count   = case
                when rl.window_start + make_interval(secs => v_window_s) <= v_now then v_cost
                else least(rl.event_count::bigint + v_cost::bigint, 2147483647)::int
            end
        returning request_count, event_count, window_start
        into v_requests, v_events, v_window;

        if not ((v_gmax_req = 0 or v_requests <= v_gmax_req)
            and (v_gmax_evt = 0 or v_events <= v_gmax_evt)) then
            return jsonb_build_object(
                'allowed', false,
                'scope', 'global',
                'remaining_requests', greatest(v_gmax_req - v_requests, 0),
                'remaining_events', greatest(v_gmax_evt - v_events, 0),
                'retry_after_seconds',
                    greatest(1, ceil(extract(epoch from
                        (v_window + make_interval(secs => v_window_s) - v_now)))::int)
            );
        end if;

        -- The allowed path reports the breaker's own budget, the field 010 returned.
        return jsonb_build_object(
            'allowed', true,
            'scope', null,
            'remaining_requests', greatest(v_gmax_req - v_requests, 0),
            'remaining_events', greatest(v_gmax_evt - v_events, 0),
            'retry_after_seconds', 0
        );
    end if;

    -- No breaker configured: nothing refused, and no budget to report.
    return jsonb_build_object(
        'allowed', true,
        'scope', null,
        'remaining_requests', 0,
        'remaining_events', 0,
        'retry_after_seconds', 0
    );
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. The sweep, bounded per call rather than per statement.
--
-- Everything 023's version does is unchanged - the dry run still reports the whole eligible
-- backlog, the noise / compaction / age tiers and their batched statements are identical, and the
-- return keys a scheduler logs are the same. Only step 4 changes: the loop that clears expired
-- rate-limit buckets stops after ten statements instead of running until the eligible set is
-- empty. The bound is then explicit - 10 * `greatest(p_batch_limit * 10, 1000)` rows per call,
-- 100 000 at the shipped batch size and 2.4M a day at 016's hourly schedule - which is far above
-- the churn an hour produces and no longer unbounded when a flood outruns it.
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
    v_calls      int := 10;
    v_call       int;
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
    --    counter accepts. A dry run reports the eligible backlog; a committed call clears at
    --    most `v_calls` statements of `greatest(v_batch * 10, 1000)` rows each, so a
    --    flood-sized backlog drains over several hourly runs instead of inside this one
    --    transaction - which a plpgsql function cannot commit between, whatever the loop does.
    if p_dry_run then
        select count(*) into v_buckets
          from telemetry_rate_limits
         where window_start < v_now - interval '2 hours';
    else
        for v_call in 1..v_calls loop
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
-- 4. The health check: the shared breaker judged first, on both of its ceilings.
--
-- `rate_limit_pressure` was an `if / elsif` chain that asked about per-IP request caps before
-- anything else, so a flood that tripped an address *and* the endpoint-wide breaker always
-- answered with the per-address advice - the milder of the two, and the wrong playbook. The
-- breaker is now the first question, and it is asked twice: on `p_rate_limit_global_requests`
-- (its request ceiling) and on the new `p_rate_limit_global_events` (its event ceiling, which
-- 800 full batches trip long before the request ceiling is anywhere near). Both caps are
-- parameters because both live in `supabase secrets set`, where no migration can read them.
-- Every other check - ingest_stalled, retention_scheduled, retention_ran, clock_skew,
-- debug_share, storage_growth, retention_backlog - is 023's, unchanged.
--
-- The signature gains one argument, so the ten-argument function is dropped first: PostgreSQL
-- resolves `check_telemetry_health()` by arity, and a defaulted eleventh argument does not
-- extend the zero-argument call - it makes it ambiguous. A fresh body starts with EXECUTE
-- granted to PUBLIC, so the revoke/grant block is re-stated at the end of this file.
-- ---------------------------------------------------------------------------
drop function if exists public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int);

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
    p_rate_limit_global_events   int     default 400000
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
-- Not optional here: the ten-argument function was *dropped* above to change its arity, so
-- unlike a `create or replace` there is no preserved ACL to lean on - a new function body starts
-- with EXECUTE granted to PUBLIC. The three `create or replace` routines above keep the ACLs
-- 017/021/023 gave them, so they need nothing here. Guarded rather than unconditional, exactly
-- like 008-024: the migration test applies this chain to a plain PostgreSQL that may have none of
-- these roles, and each step is a no-op where the role does not exist.
-- ---------------------------------------------------------------------------
revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int) from public;
do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int) to service_role';
    end if;
end $$;

