-- Erasing one player's telemetry on request.
--
-- The only identifier the pipeline collects is a random local uuid (`player_anon_id`, written
-- from `user://telemetry/player_id.txt`), and 001 indexes it for exactly this job. Nothing ever
-- acted on it: a player who withdrew consent, or asked for their data to be removed, had no path
-- that erased it. The retention sweep (011) is the wrong tool - it bounds the store by *age*, so
-- it answers "how old is this?", never "whose is this?".
--
-- This is a function rather than a delete statement in the runbook, for three reasons:
--
--   1. A destructive capability should be a named privilege. Supabase publishes every public
--      function under /rest/v1/rpc, so EXECUTE is revoked from PUBLIC and the API roles and
--      granted only to `service_role` - exactly as 008/009/010/011 do. A `delete` typed into a
--      console cannot be revoked from anyone, and leaves no boundary to review.
--   2. The cascade is an invisible promise. `telemetry_turns` and `telemetry_decisions` reach
--      their run through `on delete cascade`, so the delete looks like one statement and is
--      really three. The migration test executes it and asserts the turns and decisions actually
--      went - the class of bug reading a diff cannot catch, which is why that file exists.
--   3. An erasure is irreversible and legally meaningful, so it gets the same safety valve the
--      retention sweep has: `p_dry_run` reports what would go, and changes nothing.
--
-- What is deliberately NOT erased, and why a privacy reviewer should agree:
--
--   * `balance_versions` is a SHA-256 of the five shipped JSON files - identical for every
--     player on that balance patch, so it names nobody and removing it would corrupt other
--     players' cohort scoping. 011's housekeeping drops one that no surviving run references.
--   * `telemetry_rate_limits` holds only a salted hash of a client address, and the game never
--     collects an address at all - there is no link from a bucket back to a player.
--   * A run whose `player_anon_id` is null (the ingest nulls a non-uuid) is unattributable and
--     can never be matched here; it ages out through 011 instead.
--
-- Apply with: supabase db push   (or psql -f 014_purge_player_data.sql)


-- ---------------------------------------------------------------------------
-- The purge. Returns what it removed (or would remove under `p_dry_run`), so the operator can
-- log one line and answer the request.
-- ---------------------------------------------------------------------------
create or replace function public.purge_player_data(
    p_player_anon_id uuid,
    p_dry_run        boolean default false
)
returns jsonb
language plpgsql
-- Runs with the caller's privileges, like 009/010/011: the operator (the service role, or a
-- privileged psql) already bypasses RLS, so no definer escalation is needed and INVOKER keeps
-- this function out of every privilege-escalation path.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_runs      int := 0;
    v_turns     int := 0;
    v_decisions int := 0;
begin
    -- A null is a caller bug, not "erase everybody". `= null` matches no row in SQL, so without
    -- this the delete below would be a silent no-op and the caller would report a request as
    -- honoured that had changed nothing. Refuse it loudly instead.
    if p_player_anon_id is null then
        raise exception 'purge_player_data needs a player id: a null would erase nothing, silently';
    end if;

    -- Counted before the delete, because a cascade is not reported by GET DIAGNOSTICS. These are
    -- exactly the rows the run's foreign keys take with it, so the report stays honest.
    select count(*) into v_runs
      from telemetry_runs
     where player_anon_id = p_player_anon_id;

    select count(*) into v_turns
      from telemetry_turns t
      join telemetry_runs r on r.run_id = t.run_id
     where r.player_anon_id = p_player_anon_id;

    select count(*) into v_decisions
      from telemetry_decisions d
      join telemetry_runs r on r.run_id = d.run_id
     where r.player_anon_id = p_player_anon_id;

    if not p_dry_run then
        -- One statement: the foreign keys take the turns and decisions with it.
        delete from telemetry_runs where player_anon_id = p_player_anon_id;
        get diagnostics v_runs = row_count;
    end if;

    return jsonb_build_object(
        'dry_run',   p_dry_run,
        'runs',      v_runs,
        'turns',     v_turns,
        'decisions', v_decisions
    );
end;
$$;

-- ---------------------------------------------------------------------------
-- Lock the function down.
--
-- Supabase grants EXECUTE on a new function to PUBLIC by default and publishes every public
-- function under /rest/v1/rpc/. An anon-key holder reaching this one directly could erase any
-- player's runs on demand, so EXECUTE is revoked from PUBLIC and the API roles and granted only
-- to `service_role`.
--
-- Guarded rather than unconditional, exactly like 008/009/010/011: the migration test applies
-- this chain to a plain PostgreSQL that has neither `anon` nor `authenticated` nor
-- `service_role`, and each step is a no-op where the role does not exist.
-- ---------------------------------------------------------------------------
revoke all on function public.purge_player_data(uuid, boolean) from public;

do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.purge_player_data(uuid, boolean) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.purge_player_data(uuid, boolean) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.purge_player_data(uuid, boolean) to service_role';
    end if;
end $$;
