-- Operational health views.
--
-- 002-006 answer the *balance* questions (pick rates, lift, cohort win rates) and are
-- production-only on purpose. These four answer the *operational* questions a maintainer
-- asks instead - is the endpoint healthy, which build is talking to it, what is filling the
-- disk, is anyone being throttled - and deliberately see every run, debug or not, because
-- the debris is the signal. They read only `received_at` (007), the server clock a client
-- cannot fake, and they are locked down exactly like the analytics views in 008: the
-- security_invoker loop below makes each one run with the caller's privileges and revokes
-- SELECT from the API roles, so a client holding the shipped anon key cannot read them.
--
-- Connect Metabase / Grafana / Supabase Studio with the service role (or a dedicated role)
-- to read them, and see Server/OPS_RUNBOOK.md for how to act on what they show.

-- 1. One row per day of ingest: volume, how much of it is debris, and how much is a run
--    that never finished. A day with a tainted-run spike, or with runs whose client clock
--    is more than a day off the server's, is visible here in one line.
create or replace view v_ops_ingest_daily as
with daily_runs as (
    select
        date_trunc('day', received_at)                                        as received_day,
        count(*)                                                              as runs,
        count(*) filter (where not is_debug_build and not was_debug_tainted)  as clean_runs,
        count(*) filter (where is_debug_build)                                as debug_builds,
        count(*) filter (where was_debug_tainted)                             as debug_tainted,
        count(*) filter (where abandoned)                                     as abandoned_runs,
        count(*) filter (where start_received_at is null and end_received_at is null)
                                                                             as orphan_runs,
        count(*) filter (where start_received_at is not null and end_received_at is null)
                                                                             as unfinished_runs,
        count(*) filter (
            where started_at is not null
              and abs(extract(epoch from (received_at - started_at))) > 86400
        )                                                                     as clock_skewed_runs
      from telemetry_runs
     group by 1
),
daily_decisions as (
    select date_trunc('day', r.received_at) as received_day, count(*) as decisions
      from telemetry_decisions d
      join telemetry_runs r on r.run_id = d.run_id
     group by 1
)
select
    dr.received_day,
    dr.runs,
    dr.clean_runs,
    dr.debug_builds,
    dr.debug_tainted,
    dr.abandoned_runs,
    dr.orphan_runs,
    dr.unfinished_runs,
    dr.clock_skewed_runs,
    coalesce(dd.decisions, 0) as decisions
from daily_runs dr
left join daily_decisions dd on dd.received_day = dr.received_day
order by dr.received_day desc;

-- 2. One row per (game_version, balance_hash): a build nobody ships any more, or a hash
--    that only ever arrives from one tainted client, shows up as its own row instead of
--    hiding inside the totals.
create or replace view v_ops_versions as
select
    r.game_version,
    r.balance_hash,
    count(*)                                                             as runs,
    count(*) filter (where not r.is_debug_build and not r.was_debug_tainted) as clean_runs,
    count(*) filter (where r.is_debug_build or r.was_debug_tainted)      as debug_runs,
    min(r.received_at)                                                   as first_seen_at,
    max(r.received_at)                                                   as last_seen_at
from telemetry_runs r
group by 1, 2
order by 7 desc nulls last, 1, 2;

-- 3. What each telemetry relation costs: live rows (an estimate), the table, its indexes
--    and its TOAST. This is the number a quota alert and the retention sweep are judged
--    against, so it reads the same relations 011 prunes.
create or replace view v_ops_storage_footprint as
select
    c.relname                                  as table_name,
    c.reltuples::bigint                        as estimated_rows,
    pg_relation_size(c.oid)                    as table_bytes,
    pg_indexes_size(c.oid)                     as index_bytes,
    pg_table_size(c.oid) - pg_relation_size(c.oid) as toast_bytes,
    pg_total_relation_size(c.oid)              as total_bytes
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind = 'r'
  and c.relname in (
      'telemetry_runs', 'telemetry_turns', 'telemetry_decisions',
      'balance_versions', 'telemetry_rate_limits'
  )
order by pg_total_relation_size(c.oid) desc;

-- 4. The rate-limit buckets still inside their window: the client is identified only by a
--    salted hash (010), so nothing here names a player. A bucket near the cap is a client
--    about to be throttled; many buckets at once is a flood.
create or replace view v_ops_rate_limit_pressure as
select
    bucket_key,
    window_start,
    request_count,
    event_count,
    request_count + event_count as total_activity
from telemetry_rate_limits
where window_start > now() - interval '1 hour'
order by event_count desc, request_count desc;

-- ---------------------------------------------------------------------------
-- Lock the four views down, exactly like the analytics views in 008.
--
-- A PostgreSQL view runs with its *owner's* privileges unless `security_invoker` is set,
-- and the owner bypasses RLS - so without this a caller who may select a view sees every
-- row the owner sees. And Supabase grants `anon` / `authenticated` SELECT on the exposed
-- `public` schema by default and publishes every view there, so a client holding the
-- shipped anon key could read the operational picture (or drive a full-table scan in a
-- loop). `security_invoker` needs PostgreSQL 15+, and the API roles need not exist on a
-- plain PostgreSQL, so each step is guarded the way 008 guards them.
-- ---------------------------------------------------------------------------
do $$
declare
    view_name  text;
    has_anon   boolean := exists (select 1 from pg_roles where rolname = 'anon');
    has_auth   boolean := exists (select 1 from pg_roles where rolname = 'authenticated');
    invoker_ok boolean := current_setting('server_version_num')::int >= 150000;
begin
    foreach view_name in array array[
        'v_ops_ingest_daily', 'v_ops_versions', 'v_ops_storage_footprint',
        'v_ops_rate_limit_pressure'
    ] loop
        if invoker_ok then
            execute format('alter view public.%I set (security_invoker = true)', view_name);
        end if;
        if has_anon then
            execute format('revoke all on public.%I from anon', view_name);
        end if;
        if has_auth then
            execute format('revoke all on public.%I from authenticated', view_name);
        end if;
    end loop;
end $$;
