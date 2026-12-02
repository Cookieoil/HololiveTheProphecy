-- One round-trip for the whole rate-limit decision.
--
-- 010 gave the Edge Function public.check_ingest_rate_limit: one atomic, fixed-window
-- counter it consults before the (much heavier) ingest RPC. The function needs *two*
-- verdicts per request - the per-IP window and the shared global breaker - so rate_limit.ts
-- called it twice, and every non-empty batch then cost three sequential PostgREST
-- round-trips (per-IP check, global check, ingest). On a burst that is three chances to
-- queue on the connection pool, and the two checks are not atomic with respect to each
-- other.
--
-- This migration adds public.check_ingest_rate_limits, which reaches both verdicts in one
-- server-side transaction: the per-IP bucket is upserted and judged first, and only when it
-- is under its cap is the shared breaker touched. That ordering is what rate_limit.ts
-- already relied on - a request already over its own window must not advance the breaker,
-- or one abusive client could drag the whole endpoint toward the global cap - and the
-- database now enforces it instead of the caller sequencing two calls. It returns the same
-- fields 010 did, plus `scope` ("ip" | "global", null when allowed), so the caller can say
-- which window refused a request without guessing.
--
-- An empty bucket key skips that bucket: a header-less caller passes no per-IP key and is
-- bounded by the breaker alone (the behaviour rate_limit.ts already had), and a missing
-- global key simply means "no breaker configured".
--
-- 010's single-bucket function is dropped rather than left behind: nothing calls it once
-- the Edge Function moves to this one, and an unused /rest/v1/rpc entry is surface with no
-- purpose. Deploy in either order - a function still on the old name finds the RPC gone,
-- reads the error as a blip and fails *open* (rate_limit.ts), so the only cost of the
-- window between the two deploys is a few seconds without a rate limit, never a lost run.
--
-- Apply with: supabase db push   (or psql -f 017_combined_rate_limit.sql)

-- ---------------------------------------------------------------------------
-- 1. The combined check.
--
-- Same fixed-window upsert 010 used, run once per bucket. The `insert ... on conflict do
-- update ... returning` acquires the row lock for `bucket_key`, so two concurrent requests
-- cannot both read "under the limit"; the per-IP bucket is returned from early when it is
-- over, so the breaker below is never advanced for a request that was already refused.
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
    -- Opportunistic retention: drop a sliver of the buckets whose window has long expired.
    -- Cheap (indexed) and unbounded-table-proof without needing pg_cron. Once per call now,
    -- rather than once per bucket.
    if random() < 0.01 then
        delete from telemetry_rate_limits
         where window_start < v_now - make_interval(secs => v_window_s * 10);
    end if;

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
-- 2. Lock the new function down, then drop the one it replaces.
--
-- Supabase grants EXECUTE on a new function to PUBLIC by default and publishes every public
-- function under /rest/v1/rpc/. An anon-key holder reaching either the new check or the old
-- one directly could call it for arbitrary buckets, so the new one is revoked from PUBLIC
-- and the API roles and granted only to `service_role`, and the old one is dropped (which
-- takes its grants with it). Guarded rather than unconditional, exactly like
-- 008/009/010/011/014: the migration test applies this chain to a plain PostgreSQL that has
-- neither `anon` nor `authenticated` nor `service_role`, and each step is a no-op where the
-- role does not exist.
-- ---------------------------------------------------------------------------
revoke all on function public.check_ingest_rate_limits(text, text, int, int, int, int, int, int) from public;

do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.check_ingest_rate_limits(text, text, int, int, int, int, int, int) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.check_ingest_rate_limits(text, text, int, int, int, int, int, int) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.check_ingest_rate_limits(text, text, int, int, int, int, int, int) to service_role';
    end if;
end $$;

drop function if exists public.check_ingest_rate_limit(text, int, int, int, int);
