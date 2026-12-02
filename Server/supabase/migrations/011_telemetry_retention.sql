-- Retention for the telemetry store.
--
-- 007 added `received_at` and `telemetry_runs_received_idx` for exactly this job and left
-- the sweep itself unbuilt: nothing ever deleted a row, so `telemetry_decisions` (one row
-- per player choice, carrying the full offered set and the outcome in JSONB) grew without
-- bound and would eventually exhaust the database quota. This migration supplies the
-- missing half - a batched, dry-runnable prune - and nothing else.
--
-- Three tiers, cheapest first, each keyed on the server clock (`received_at`), never the
-- client's own `t` a player can set to anything:
--
--   1. noise  - developer builds, tester-tainted runs and orphan skeletons (a parent with
--               neither half sealed) are operational debris, not balance data, so they go
--               after `p_debug_retention_days` (default 14).
--   2. raw    - the verbose JSONB context (offered alternatives, outcome, intents, hand,
--               per-enemy damage rows) is the bulk of the bytes but only the *recent*
--               rows need it; older runs keep every promoted scalar column, so the
--               balance views keep answering while the TOAST shrinks. `chosen_payload`
--               is deliberately kept, because v_win_loss_presence reads it.
--   3. age    - a run past `p_run_retention_days` (default 180) is deleted outright, in
--               batches, cascading to its turns and decisions.
--
-- The run, decision and turn tiers are bounded by `p_batch_limit` - deletes and compaction
-- alike - so one call cannot take a long lock or blow up the WAL; the balance-fingerprint
-- and rate-limit cleanups act on tiny tables and are not. `p_dry_run` reports what each tier
-- would touch without touching it - the call a scheduler makes first, and the call the
-- migration test makes to prove the counters are real. A retention window of 0 turns that
-- tier off.
--
-- Apply with: supabase db push   (or psql -f 011_telemetry_retention.sql)

-- The noise sweep is the hottest retention query and touches a small slice of the table,
-- so it gets its own partial index: the planner can use it because the delete's predicate
-- implies this one.
create index if not exists telemetry_runs_noise_idx
    on telemetry_runs (received_at)
 where is_debug_build or was_debug_tainted
    or (start_received_at is null and end_received_at is null);


-- ---------------------------------------------------------------------------
-- The prune. Returns the counts each tier touched (or would touch under `p_dry_run`), so a
-- scheduler can log one line and an alert can key on it. A committed call reports the rows
-- it actually acted on - bounded by `p_batch_limit` - while a dry run reports how many rows
-- are eligible in total, the backlog the next calls have to chew through.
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
-- every privilege-escalation path the way 008/009/010 keep the views and the RPCs in line.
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

    -- 4. Expired rate-limit buckets are throwaway (010 marks the table UNLOGGED), and the
    --    counter's own opportunistic prune only drops a 1% sliver per call.
    select count(*) into v_buckets
      from telemetry_rate_limits
     where window_start < v_now - interval '1 day';

    if not p_dry_run then
        delete from telemetry_rate_limits
         where window_start < v_now - interval '1 day';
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
-- Lock the function down.
--
-- Supabase grants EXECUTE on a new function to PUBLIC by default and publishes every
-- public function under /rest/v1/rpc/. An anon-key holder reaching this one directly could
-- delete runs (or blank their context) on demand, so EXECUTE is revoked from PUBLIC and the
-- API roles and granted only to `service_role`.
--
-- Guarded rather than unconditional, exactly like 008/009/010: the migration test applies
-- this chain to a plain PostgreSQL that has neither `anon` nor `authenticated` nor
-- `service_role`, and each step is a no-op where the role does not exist.
-- ---------------------------------------------------------------------------
revoke all on function public.prune_telemetry_data(int, int, int, int, boolean) from public;

do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.prune_telemetry_data(int, int, int, int, boolean) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.prune_telemetry_data(int, int, int, int, boolean) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.prune_telemetry_data(int, int, int, int, boolean) to service_role';
    end if;
end $$;
