-- One logical breaker, spread across N physical keys.
--
-- `rate_limit.ts` can now shard the global circuit breaker with
-- `RATE_LIMIT_GLOBAL_SHARDS` (default 1): shard 0 writes the literal key `global`, and the
-- rest write `global:1` … `global:N-1`. That is exactly the shape
-- `check_telemetry_health` (020) was written *before* the keys existed — its
-- `rate_limit_pressure` check assumes one shared bucket called `global` and everything else
-- is a per-IP bucket. Left alone, a sharded deployment breaks the check in two silent ways:
--
--   * `global:1` … `global:N-1` do not equal `global`, so they are counted as per-IP
--     buckets. A shard's cap is `ceil(RATE_LIMIT_GLOBAL_MAX_REQUESTS / N)`, far above the
--     per-IP `p_rate_limit_bucket_requests` (30), so ordinary healthy traffic would trip a
--     false `rate_limit_pressure` warning every hour.
--   * The shared-breaker reading (`max(request_count) where bucket_key = 'global'`) sees
--     only shard 0, under-reporting the breaker by roughly `1/N`.
--
-- The fix lives in the view, not the function: `v_ops_rate_limit_pressure` collapses every
-- `global` / `global:*` row into one logical `global` bucket with its counts *summed*. Then
-- 020's query is correct without being touched — the `bucket_key <> 'global'` filter excludes
-- the whole breaker, and `max(... where bucket_key = 'global')` reads the aggregate, which is
-- a better number than the busiest single shard. At `RATE_LIMIT_GLOBAL_SHARDS=1` the view is
-- byte-for-byte the same rows 012 produced (one `global`, no suffixed keys), so nothing
-- changes for a deployment that never raises the shard count.
--
-- The columns and their order/types are unchanged (sums are cast back to `int`, matching the
-- `int` columns in 010), so `create or replace view` applies in place. The `security_invoker`
-- option and the API-role revokes are re-stated rather than assumed, the way 012 and 018
-- guard them: this migration must leave the view exactly as locked down as it found it, on a
-- plain PostgreSQL where the Supabase roles may not exist.
--
-- Apply with: `supabase db push` (or `psql -f 022_sharded_global_breaker_in_ops_view.sql`).

create or replace view public.v_ops_rate_limit_pressure as
select
    case
        when bucket_key = 'global' or bucket_key like 'global:%' then 'global'
        else bucket_key
    end                              as bucket_key,
    min(window_start)                as window_start,
    sum(request_count)::int          as request_count,
    sum(event_count)::int            as event_count,
    sum(request_count + event_count)::int as total_activity
from telemetry_rate_limits
where window_start > now() - interval '1 hour'
group by 1
order by event_count desc, request_count desc;

-- ---------------------------------------------------------------------------
-- Re-state the lock-down from 012 (and the service_role grant from 018) on the
-- redefined view.
--
-- A view runs with its owner's privileges unless `security_invoker` is set, and the owner
-- bypasses RLS, so without that flag an exposed view leaks rows the caller could not read
-- directly. `security_invoker` needs PostgreSQL 15+, and the API roles need not exist on a
-- plain PostgreSQL, so each step is guarded exactly like 008/012/018.
-- ---------------------------------------------------------------------------
do $$
declare
    invoker_ok boolean := current_setting('server_version_num')::int >= 150000;
begin
    if invoker_ok then
        execute 'alter view public.v_ops_rate_limit_pressure set (security_invoker = true)';
    end if;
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
