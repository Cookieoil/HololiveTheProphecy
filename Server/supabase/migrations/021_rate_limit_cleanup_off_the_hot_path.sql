-- Take rate-limit bucket cleanup off the ingest request path.
--
-- 010 gave the endpoint an atomic fixed-window counter, and carried a `random() < 0.01` branch
-- inside it that deletes buckets whose window had long expired. The intent was
-- "unbounded-table-proof without needing pg_cron" - and 013/016 then installed exactly the cron
-- job it was standing in for. What was left is a *sampled DELETE inside the caller's
-- transaction*, i.e. on the ingest request path, for about one request in a hundred:
--
--   * it is the only statement in that path whose cost is not O(1). It has to find, lock and
--     delete every expired row, and how many there are depends on how many distinct client keys
--     arrived since the last sweep - a number the caller does not control;
--   * the sample is not a throttle but a lottery. A request that draws it pays for the entire
--     backlog, and a flood (which is exactly when a large backlog exists) is also when the most
--     draws happen, so the tail lands at the worst possible moment;
--   * it buys nothing. 016 runs `prune_telemetry_data()` hourly and 011's step 4 already drops
--     expired buckets, so the table is swept on a schedule whether or not a request helps.
--
-- So this migration is mostly a subtraction: `check_ingest_rate_limits` keeps 017's signature,
-- its ordering (per-IP bucket first, breaker only once that bucket is under its cap) and its
-- answer, and loses the branch - every call is now the two fixed-window upserts it was designed
-- to be.
--
-- The maintenance side is tightened to compensate. 011 deleted buckets older than a *day*,
-- which was acceptable only because requests were helping out; with the hourly sweep now the
-- only sweeper, step 4 drops anything older than two hours instead. That is comfortably past
-- any window the function accepts (`RATE_LIMIT_WINDOW_SECONDS` is 60 by default and no
-- deployment configures one near an hour), so a bucket removed there is always expired, while
-- the table holds a couple of hours of keys rather than a day of them - which is what keeps the
-- unbatched delete on the maintenance path small.
--
-- Both functions keep their signatures, and `create or replace` preserves a function's
-- privileges, so 017's and 011's revoke-from-PUBLIC / grant-to-service_role blocks still stand.
-- Do not change either argument list here without re-stating its block.
--
-- Apply with: supabase db push   (or psql -f 021_rate_limit_cleanup_off_the_hot_path.sql)

-- ---------------------------------------------------------------------------
-- 1. The combined check, without the opportunistic prune.
--
-- Same fixed-window upsert 010/017 used, run once per bucket. The `insert ... on conflict do
-- update ... returning` acquires the row lock for `bucket_key`, so two concurrent requests
-- cannot both read "under the limit"; the per-IP bucket returns early when it is over, so the
-- breaker is never advanced for a request that was already refused. Nothing else happens: the
-- expired-bucket sweep this function used to sample is `prune_telemetry_data`'s job (016), and
-- running it here made the one request that drew it pay for everyone's backlog.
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
                else rl.request_count + 1
            end,
            event_count   = case
                when rl.window_start + make_interval(secs => v_window_s) <= v_now then v_cost
                else rl.event_count + v_cost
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
                else rl.request_count + 1
            end,
            event_count   = case
                when rl.window_start + make_interval(secs => v_window_s) <= v_now then v_cost
                else rl.event_count + v_cost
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
-- 2. The sweep, which is now the only thing that clears expired buckets.
--
-- 011's body, unchanged except for step 4: the bucket window drops from a day to two hours and
-- the committed path reports what it actually cleared (as every other tier already does)
-- rather than counting first and then deleting. Everything else - the three tiers, the
-- `p_batch_limit` bound, `p_dry_run`'s "report the whole backlog" contract and the return keys
-- a scheduler logs - is exactly 011's.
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
-- every privilege-escalation path the way 008/009/010/011 keep the views and the RPCs in line.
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
            -- Report what this call cleared, not the whole backlog.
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
    --    counter accepts, so a bucket dropped here has always expired. A dry run reports the
    --    eligible backlog; a committed call reports what it cleared, like every tier above.
    if p_dry_run then
        select count(*) into v_buckets
          from telemetry_rate_limits
         where window_start < v_now - interval '2 hours';
    else
        delete from telemetry_rate_limits
         where window_start < v_now - interval '2 hours';
        get diagnostics v_buckets = row_count;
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
