-- Rate limiting for the telemetry ingest endpoint.
--
-- The anon key ships inside the game client (Managers/TelemetryUploader.gd sends it in
-- both `apikey` and `Authorization: Bearer`), so the ingest endpoint is reachable by
-- anyone who extracts it. 009 already bounds the *size* and the *mutability* of a single
-- request - the 1 MiB body cap, the 500 event cap, rows.ts's uuid/size validation and the
-- write-once seals - but nothing bounds a *volume* of requests. A single script holding
-- the key can flood `synthetic` runs, poison the balance views and burn database quota;
-- the size caps make that bounded, not impossible (see Server/README.md, "Abuse limits").
--
-- This migration gives the Edge Function a cheap, atomic, database-backed counter it can
-- check before it touches the (much heavier) ingest RPC. Two seams share it:
--
--   * the bulk of a flood is stopped *before* Supabase at the edge gateway
--     (Server/gateway/), which is the only layer that sees a trustworthy client IP;
--   * this counter is the defense-in-depth layer *inside* the function: it caps per-IP
--     request and event volume, plus a global circuit breaker, even when the gateway is
--     absent or bypassed by hitting the *.supabase.co URL directly.
--
-- Privacy: the game never collects an IP address (Server/README.md, "Privacy"). The
-- caller passes a *salted hash* as `p_bucket_key`; the raw address is never sent to this
-- table, never stored and never logged.
--
-- Apply with: supabase db push   (or psql -f 010_ingest_rate_limits.sql)

-- ---------------------------------------------------------------------------
-- 1. The counter table.
--
-- UNLOGGED on purpose: a rate-limit bucket is throwaway operational state, so it is not
-- worth a WAL write per request, and losing it on a crash only means a window resets. It
-- is never part of a backup or replica. `bucket_key` is the primary key, so the atomic
-- upsert below serialises on one row per key and the counts are exact under concurrency -
-- which a read-then-write check could not promise.
-- ---------------------------------------------------------------------------
create unlogged table if not exists public.telemetry_rate_limits (
    bucket_key    text primary key,
    window_start  timestamptz not null default now(),
    request_count int not null default 0,
    event_count   int not null default 0
);


-- ---------------------------------------------------------------------------
-- 2. The atomic check.
--
-- One statement both reads and advances the window: the `insert ... on conflict do
-- update ... returning` acquires the row lock for `p_bucket_key`, so two concurrent
-- requests cannot both see "under the limit" and both proceed. When the stored window has
-- expired it resets the counters instead of incrementing them, which is what makes this a
-- fixed window rather than a runaway counter.
--
-- A limit of 0 means "not enforced" for that dimension, so a deployment can cap requests
-- without capping events (or neither). A missing bucket key also fails open: with no
-- client identity to bucket on there is nothing to protect, and refusing every such
-- request would take the whole endpoint down over a header the platform usually sets.
--
-- Returns the decision plus what a client needs to back off honestly (`Retry-After`).
-- ---------------------------------------------------------------------------
create or replace function public.check_ingest_rate_limit(
    p_bucket_key     text,
    p_event_cost     int,
    p_max_requests   int,
    p_max_events     int,
    p_window_seconds int
)
returns jsonb
language plpgsql
-- Runs with the caller's privileges: the Edge Function connects as the service role (which
-- bypasses RLS), so no definer escalation is needed, and INVOKER keeps this function out of
-- every privilege-escalation path the way 008 and 009 keep the views and the RPC in line.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_now      timestamptz := now();
    v_window_s int := greatest(coalesce(p_window_seconds, 60), 1);
    v_max_req  int := greatest(coalesce(p_max_requests, 0), 0);
    v_max_evt  int := greatest(coalesce(p_max_events, 0), 0);
    v_cost     int := greatest(coalesce(p_event_cost, 0), 0);
    v_requests int;
    v_events   int;
    v_window   timestamptz;
    v_allowed  boolean;
    v_retry    int := 0;
begin
    if p_bucket_key is null or p_bucket_key = '' then
        -- Nothing to bucket on: fail open rather than block ingest over a missing header.
        return jsonb_build_object(
            'allowed', true, 'remaining_requests', v_max_req,
            'remaining_events', v_max_evt, 'retry_after_seconds', 0
        );
    end if;

    -- Opportunistic retention: drop a sliver of the buckets whose window has long
    -- expired. Cheap (indexed) and unbounded-table-proof without needing pg_cron.
    if random() < 0.01 then
        delete from telemetry_rate_limits
         where window_start < v_now - make_interval(secs => v_window_s * 10);
    end if;

    insert into telemetry_rate_limits as rl (bucket_key, window_start, request_count, event_count)
    values (p_bucket_key, v_now, 1, v_cost)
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

    v_allowed := (v_max_req = 0 or v_requests <= v_max_req)
             and (v_max_evt = 0 or v_events <= v_max_evt);

    if not v_allowed then
        v_retry := greatest(
            1, ceil(extract(epoch from (v_window + make_interval(secs => v_window_s) - v_now)))::int
        );
    end if;

    return jsonb_build_object(
        'allowed', v_allowed,
        'remaining_requests', greatest(v_max_req - v_requests, 0),
        'remaining_events', greatest(v_max_evt - v_events, 0),
        'retry_after_seconds', v_retry
    );
end;
$$;

-- Every call prunes buckets whose window has long expired by window_start, and the
-- retention sweep in `check_ingest_rate_limit` scans by it too, so it is indexed.
create index if not exists telemetry_rate_limits_window_idx
    on public.telemetry_rate_limits (window_start);

-- ---------------------------------------------------------------------------
-- 3. Lock the table and the function down.
--
-- Supabase grants EXECUTE on a new function to PUBLIC by default and publishes every
-- public function under /rest/v1/rpc/, and it may grant table access to the API roles. An
-- anon-key holder reaching either directly could read or poison the counters, or call the
-- check for arbitrary buckets. So the table is RLS-enabled with no policy and its
-- privileges are revoked from PUBLIC and the API roles; access is granted only to
-- `service_role`, the role the Edge Function connects as.
--
-- Guarded rather than unconditional, exactly like 008 and 009: the migration test applies
-- this chain to a plain PostgreSQL that has neither `anon` nor `authenticated` nor
-- `service_role`, and each step is a no-op where the role does not exist.
-- ---------------------------------------------------------------------------
alter table public.telemetry_rate_limits enable row level security;

revoke all on table public.telemetry_rate_limits from public;
revoke all on function public.check_ingest_rate_limit(text, int, int, int, int) from public;

do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on table public.telemetry_rate_limits from anon';
        execute 'revoke all on function public.check_ingest_rate_limit(text, int, int, int, int) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on table public.telemetry_rate_limits from authenticated';
        execute 'revoke all on function public.check_ingest_rate_limit(text, int, int, int, int) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant all on table public.telemetry_rate_limits to service_role';
        execute 'grant execute on function public.check_ingest_rate_limit(text, int, int, int, int) to service_role';
    end if;
end $$;

