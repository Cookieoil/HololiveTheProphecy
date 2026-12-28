-- Executes migrations 001-029 against a real PostgreSQL and asserts what the views
-- answer, so "the SQL was read" becomes "the SQL was run".
--
-- Why this file exists: the hosted views and Tools/analyze_telemetry.py are two
-- implementations of the same four questions, and 006 exists precisely because the two
-- had drifted. Reading a diff cannot tell you that a CASE falls through to ELSE on a
-- NULL snapshot, or that a re-created CTE changed a denominator - only executing the
-- view against a row that exercises it can. Every parity fixture below is therefore a row
-- shape the local report already covers in Tools/analyze_telemetry_test.py, and the
-- numbers asserted here are the numbers that report produced. Section 18 is the exception
-- and says so: its rows are hostile shapes the report is never fed, so they are not
-- mirrored there and must not be.
--
-- Run it with:
--   for f in Server/supabase/migrations/*.sql; do psql -v ON_ERROR_STOP=1 -d "$DB" < "$f"; done
--   psql -v ON_ERROR_STOP=1 -d "$DB" -f Server/supabase/tests/migrations_test.sql
-- `.github/workflows/validate_game_data.yml` and Tools/preflight.ps1 both do exactly
-- that against a scratch database; ON_ERROR_STOP is what turns a failed assertion into
-- a non-zero exit code. The migrations are fed in on stdin rather than with `-f` so the
-- shell that can read the checkout is also the one that opens the file.
--
-- Everything happens inside one transaction that is rolled back, so the test leaves the
-- database exactly as the migrations made it and can be re-run without cleaning up.
-- Each scenario truncates first, so one scenario's numbers cannot be moved by the one
-- before it (`v_win_loss_presence` pools every run, deliberately).

begin;

-- The file is one transaction, and this marker is what keeps it one: a top-level `rollback` added
-- mid-file would leave every section after it in autocommit, silently committing their fixtures.
set local migrations_test.transaction = 'one-file';

-- ===========================================================================
-- 1. The migrations ran, and every view executes against the schema they made.
--
-- A view is only shape-checked where it is used: a dropped column, or a `->>` path
-- into a key that no longer exists, is a *runtime* error rather than a creation error.
-- The per-view `count(*)` below is that use, so a view that stopped resolving fails
-- here instead of the first time somebody opens the dashboard.
-- ===========================================================================
do $$
declare
    view_name text;
    tbl       text;
begin
    foreach view_name in array array[
        'v_skill_pick_rates', 'v_ultimate_rates', 'v_card_rates', 'v_chose_instead',
        'v_win_loss_presence', 'v_run_overview', 'v_situational_matchup',
        'v_enemy_strategy', 'v_target_priority', 'v_roster_coverage',
        'v_wasted_resources', 'v_cohort_pick_rates', 'v_defeat_causes',
        'v_replayable_runs', 'v_flag_cohorts',
        'v_ops_ingest_daily', 'v_ops_versions', 'v_ops_storage_footprint',
        'v_ops_rate_limit_pressure'
    ] loop
        if to_regclass('public.' || view_name) is null then
            raise exception 'the migration chain did not create the view %', view_name;
        end if;
        execute format('select count(*) from public.%I', view_name);
    end loop;

    -- 003 adds the per-run flag column every flag cohort is built from.
    if not exists (
        select 1 from information_schema.columns
        where table_schema = 'public'
          and table_name = 'telemetry_runs'
          and column_name = 'flags'
    ) then
        raise exception '003_run_flags.sql did not add telemetry_runs.flags';
    end if;

    -- 007 adds a server-side receive stamp to every telemetry table, so operational
    -- queries never lean on the client clock.
    foreach tbl in array array['telemetry_runs', 'telemetry_turns', 'telemetry_decisions'] loop
        if not exists (
            select 1 from information_schema.columns
            where table_schema = 'public'
              and table_name = tbl
              and column_name = 'received_at'
        ) then
            raise exception '007 did not add %.received_at', tbl;
        end if;
    end loop;

    -- Retention and "received lately" both scan by receive time, so the index is part of
    -- what 007 promises rather than an optional optimisation.
    if to_regclass('public.telemetry_runs_received_idx') is null then
        raise exception '007 did not create telemetry_runs_received_idx';
    end if;
end $$;

-- ===========================================================================
-- 1b. The analytics views are locked down (008).
--
-- A view without `security_invoker` runs as its owner and bypasses RLS, and Supabase
-- grants anon/authenticated SELECT on the public schema by default - so without 008 a
-- client holding the shipped anon key could read every view over PostgREST. Assert the
-- setting is present wherever the server supports it (PostgreSQL 15+).
-- ===========================================================================
do $$
declare
    view_name  text;
    relopts    text[];
    invoker_ok boolean := current_setting('server_version_num')::int >= 150000;
begin
    if invoker_ok then
        foreach view_name in array array[
            'v_skill_pick_rates', 'v_ultimate_rates', 'v_card_rates', 'v_chose_instead',
            'v_win_loss_presence', 'v_run_overview', 'v_situational_matchup',
            'v_enemy_strategy', 'v_target_priority', 'v_roster_coverage',
            'v_wasted_resources', 'v_cohort_pick_rates', 'v_defeat_causes',
            'v_replayable_runs', 'v_flag_cohorts',
            'v_ops_ingest_daily', 'v_ops_versions', 'v_ops_storage_footprint',
            'v_ops_rate_limit_pressure'
        ] loop
            select reloptions into relopts
              from pg_class
             where relname = view_name
               and relkind = 'v'
               and relnamespace = 'public'::regnamespace;
            if relopts is null or not ('security_invoker=true' = any(relopts)) then
                raise exception '008: view % must run with security_invoker so RLS applies', view_name;
            end if;
        end loop;
    end if;
end $$;

-- ===========================================================================
-- 1c. The batch ingest function exists, runs as the caller, and is not public (009).
--
-- The Edge Function calls public.ingest_telemetry_batch instead of writing seven times.
-- It must run with the *caller's* privileges (the service role already bypasses RLS), and
-- it must NOT be executable by PUBLIC - Supabase publishes every public function under
-- /rest/v1/rpc, so an anon-key holder reaching it directly would skip the Edge Function's
-- 1 MiB body cap, its 500 event cap and every rows.ts bound, and write straight to tables.
-- ===========================================================================
do $$
declare
    fn             oid := to_regprocedure('public.ingest_telemetry_batch(jsonb)');
    public_execute int;
begin
    if fn is null then
        raise exception '009 did not create public.ingest_telemetry_batch(jsonb)';
    end if;

    if (select prosecdef from pg_proc where oid = fn) then
        raise exception '009: ingest_telemetry_batch must run with the caller privileges (security invoker)';
    end if;

    -- acldefault('f', owner) is the default a function starts with (owner + PUBLIC), so a
    -- missing revoke (a NULL proacl) is caught just like an explicit PUBLIC grant.
    select count(*) into public_execute
      from pg_proc p
      cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
     where p.oid = fn
       and acl.grantee = 0
       and acl.privilege_type = 'EXECUTE';
    if public_execute > 0 then
        raise exception '009: PUBLIC must not hold EXECUTE on ingest_telemetry_batch';
    end if;
end $$;

-- ===========================================================================
-- 1d. The rate-limit store exists, is throwaway, and is locked down (010, 017).
--
-- The Edge Function consults the counter before it writes anything, so the table and the
-- function are both part of what these migrations promise. The table must be UNLOGGED (the
-- counters are operational state, not data worth a WAL write) and carry RLS; the function
-- must run as the caller and must not be executable by PUBLIC, or an anon-key holder
-- reaching /rest/v1/rpc directly could call it for arbitrary buckets.
--
-- 017 replaces 010's single-bucket function with the two-bucket one the Edge Function now
-- calls in one round-trip, so this checks the combined function and that the old name is
-- gone - nothing calls it once the Edge Function moved over.
-- ===========================================================================
do $$
declare
    persistence     text;
    rls             boolean;
    fn              oid := to_regprocedure('public.check_ingest_rate_limits(text, text, int, int, int, int, int, int)');
    public_execute  int;
begin
    if to_regclass('public.telemetry_rate_limits') is null then
        raise exception '010 did not create public.telemetry_rate_limits';
    end if;

    select relpersistence::text, relrowsecurity into persistence, rls
      from pg_class where oid = 'public.telemetry_rate_limits'::regclass;
    if persistence <> 'u' then
        raise exception '010: telemetry_rate_limits must be UNLOGGED, got %', persistence;
    end if;
    if not rls then
        raise exception '010: telemetry_rate_limits must have row level security enabled';
    end if;

    if fn is null then
        raise exception '017 did not create public.check_ingest_rate_limits(...)';
    end if;
    if (select prosecdef from pg_proc where oid = fn) then
        raise exception '017: check_ingest_rate_limits must run with the caller privileges (security invoker)';
    end if;
    select count(*) into public_execute
      from pg_proc p
      cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
     where p.oid = fn
       and acl.grantee = 0
       and acl.privilege_type = 'EXECUTE';
    if public_execute > 0 then
        raise exception '017: PUBLIC must not hold EXECUTE on check_ingest_rate_limits';
    end if;

    if to_regprocedure('public.check_ingest_rate_limit(text, int, int, int, int)') is not null then
        raise exception '017 must drop the superseded single-bucket check_ingest_rate_limit';
    end if;
end $$;

-- ===========================================================================
-- 1e. The combined counter counts, and orders the two windows (017).
--
-- Each fixture uses its own bucket keys, because the counter accumulates. The two things
-- 010 could not promise are asserted here: both windows are decided in one call, and a
-- request already over its own per-IP window never advances the shared breaker - so one
-- abusive client cannot drag the whole endpoint toward the global cap. The fixed-window
-- reset is asserted by seeding a bucket whose window has already closed.
-- ===========================================================================
do $$
declare
    decision jsonb;
begin
    -- A fresh bucket, cost 10, capped at 5 requests / 100 events per IP, with a generous
    -- breaker: allowed, no scope, and the reported budget is the breaker's (the field 010
    -- returned on the allowed path).
    decision := public.check_ingest_rate_limits('017-a', '017-g', 10, 5, 100, 1000, 10000, 60);
    if (decision ->> 'allowed')::boolean is not true then
        raise exception '017: a first request under the limit must be allowed';
    end if;
    if (decision ->> 'scope') is not null then
        raise exception '017: an allowed request must report no scope, got %', decision ->> 'scope';
    end if;
    if (decision ->> 'remaining_requests')::int <> 999 then
        raise exception '017: the allowed path must report the breaker budget, got %', decision ->> 'remaining_requests';
    end if;

    -- Over the per-IP request cap: refused with scope 'ip' and a Retry-After in the window.
    perform public.check_ingest_rate_limits('017-b', '017-g', 1, 1, 0, 0, 0, 60);
    decision := public.check_ingest_rate_limits('017-b', '017-g', 1, 1, 0, 0, 0, 60);
    if (decision ->> 'allowed')::boolean is not false or (decision ->> 'scope') <> 'ip' then
        raise exception '017: a request over the per-IP cap must be refused with scope ip, got %', decision;
    end if;
    if (decision ->> 'retry_after_seconds')::int not between 1 and 60 then
        raise exception '017: a refusal must carry a positive Retry-After (%)', decision;
    end if;

    -- The ordering guarantee: a per-IP bucket already at its cap refuses before the breaker
    -- is reached, so a fresh breaker key is never even created by that request.
    insert into public.telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('017-c-ip', now(), 999, 999)
    on conflict (bucket_key) do update set request_count = 999, event_count = 999;
    perform public.check_ingest_rate_limits('017-c-ip', '017-c-global', 1, 1, 0, 1000, 0, 60);
    if exists (select 1 from public.telemetry_rate_limits where bucket_key = '017-c-global') then
        raise exception '017: a request over its per-IP cap must not advance the global breaker';
    end if;

    -- Over the event cap on a single request, with a fresh per-IP bucket.
    decision := public.check_ingest_rate_limits('017-d', '017-g', 50, 0, 40, 0, 0, 60);
    if (decision ->> 'allowed')::boolean is not false or (decision ->> 'scope') <> 'ip' then
        raise exception '017: a batch over the per-IP event cap must be refused with scope ip, got %', decision;
    end if;

    -- Over the *global* cap: a fresh per-IP bucket, so only the shared breaker can refuse it.
    perform public.check_ingest_rate_limits('017-e1', '017-g2', 1, 0, 0, 1, 0, 60);
    decision := public.check_ingest_rate_limits('017-e2', '017-g2', 1, 0, 0, 1, 0, 60);
    if (decision ->> 'allowed')::boolean is not false or (decision ->> 'scope') <> 'global' then
        raise exception '017: a request over the global cap must be refused with scope global, got %', decision;
    end if;

    -- A limit of 0 means "not enforced" for that dimension.
    decision := public.check_ingest_rate_limits('017-f', '017-g', 1, 0, 0, 0, 0, 60);
    if (decision ->> 'allowed')::boolean is not true then
        raise exception '017: a 0 limit must mean unlimited, not blocked';
    end if;

    -- An empty per-IP key skips that bucket: the breaker alone decides, so a header-less
    -- caller is not throttled through one shared per-IP key, and no empty-key row appears.
    perform public.check_ingest_rate_limits('', '017-g3', 1, 0, 0, 1, 0, 60);
    decision := public.check_ingest_rate_limits('', '017-g3', 1, 0, 0, 1, 0, 60);
    if (decision ->> 'allowed')::boolean is not false or (decision ->> 'scope') <> 'global' then
        raise exception '017: an empty per-IP key must be bounded by the breaker alone, got %', decision;
    end if;
    if exists (select 1 from public.telemetry_rate_limits where bucket_key = '') then
        raise exception '017: an empty per-IP key must not create a bucket';
    end if;

    -- A window that has already closed resets instead of counting forever.
    insert into public.telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('017-h', now() - interval '5 minutes', 999, 999)
    on conflict (bucket_key) do update
        set window_start = now() - interval '5 minutes',
            request_count = 999,
            event_count = 999;
    decision := public.check_ingest_rate_limits('017-h', '017-g', 1, 1, 10, 0, 0, 60);
    if (decision ->> 'allowed')::boolean is not true then
        raise exception '017: a closed window must reset, not stay blocked forever';
    end if;
end $$;

-- ===========================================================================
-- 1f. The retention function exists, runs as the caller, and is not public (011).
--
-- The scheduler (pg_cron or a privileged psql) calls public.prune_telemetry_data to bound
-- the store. It must run with the *caller's* privileges, and it must NOT be executable by
-- PUBLIC - Supabase publishes every public function under /rest/v1/rpc, so an anon-key
-- holder reaching it directly could delete runs or blank their context on demand. The
-- partial index the noise sweep leans on is part of what 011 promises, not an optional
-- optimisation, so it is asserted too.
-- ===========================================================================
do $$
declare
    fn             oid := to_regprocedure('public.prune_telemetry_data(int, int, int, int, boolean)');
    public_execute int;
begin
    if fn is null then
        raise exception '011 did not create public.prune_telemetry_data(int, int, int, int, boolean)';
    end if;

    if (select prosecdef from pg_proc where oid = fn) then
        raise exception '011: prune_telemetry_data must run with the caller privileges (security invoker)';
    end if;

    -- acldefault('f', owner) is the default a function starts with (owner + PUBLIC), so a
    -- missing revoke (a NULL proacl) is caught just like an explicit PUBLIC grant.
    select count(*) into public_execute
      from pg_proc p
      cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
     where p.oid = fn
       and acl.grantee = 0
       and acl.privilege_type = 'EXECUTE';
    if public_execute > 0 then
        raise exception '011: PUBLIC must not hold EXECUTE on prune_telemetry_data';
    end if;

    if to_regclass('public.telemetry_runs_noise_idx') is null then
        raise exception '011 did not create telemetry_runs_noise_idx';
    end if;
end $$;

-- ===========================================================================
-- 1g. The player erasure exists, runs as the caller, and is not public (014).
--
-- A player who withdraws consent has to be erasable, and 001 indexes `player_anon_id` for
-- exactly this. The function must run with the *caller's* privileges, and it must NOT be
-- executable by PUBLIC - Supabase publishes every public function under /rest/v1/rpc, so an
-- anon-key holder reaching it directly could erase any player's runs on demand.
-- ===========================================================================
do $$
declare
    fn             oid := to_regprocedure('public.purge_player_data(uuid, boolean)');
    public_execute int;
begin
    if fn is null then
        raise exception '014 did not create public.purge_player_data(uuid, boolean)';
    end if;

    if (select prosecdef from pg_proc where oid = fn) then
        raise exception '014: purge_player_data must run with the caller privileges (security invoker)';
    end if;

    -- acldefault('f', owner) is the default a function starts with (owner + PUBLIC), so a
    -- missing revoke (a NULL proacl) is caught just like an explicit PUBLIC grant.
    select count(*) into public_execute
      from pg_proc p
      cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
     where p.oid = fn
       and acl.grantee = 0
       and acl.privilege_type = 'EXECUTE';
    if public_execute > 0 then
        raise exception '014: PUBLIC must not hold EXECUTE on purge_player_data';
    end if;
end $$;

-- ===========================================================================
-- 1h. The health check exists, runs as the caller, and is not public (015, 019, 020).
--
-- It reads no personal data - only counts and byte sizes - but it does report the operational
-- picture, so it is locked down like 011/014 rather than left open for an anon-key holder to
-- poll. The signature is the eleven-argument one 025 created, which added the shared breaker's
-- *event* ceiling to the ten 023 left: each of 019, 020 and 023 dropped the previous arity to
-- add arguments (PostgreSQL resolves the zero-argument call by arity, so a defaulted argument
-- would have made the call ambiguous rather than extended it), 025 does the same, and 029 moves
-- it once more for the traffic expectation. The assertion below therefore names the arity the
-- *chain* leaves, not the one this section's migration created.
-- ===========================================================================
do $$
declare
    fn             oid := to_regprocedure('public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean)');
    public_execute int;
begin
    if fn is null then
        raise exception '029 did not create public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean)';
    end if;

    if (select prosecdef from pg_proc where oid = fn) then
        raise exception '015: check_telemetry_health must run with the caller privileges (security invoker)';
    end if;

    -- acldefault('f', owner) is the default a function starts with (owner + PUBLIC), so a
    -- missing revoke (a NULL proacl) is caught just like an explicit PUBLIC grant.
    select count(*) into public_execute
      from pg_proc p
      cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
     where p.oid = fn
       and acl.grantee = 0
       and acl.privilege_type = 'EXECUTE';
    if public_execute > 0 then
        raise exception '015: PUBLIC must not hold EXECUTE on check_telemetry_health';
    end if;
end $$;

-- ===========================================================================
-- 1i. The ingest role may write the telemetry tables, and the API roles may not (018).
--
-- 009's RPC runs `security invoker`, so it writes as whatever the Edge Function connects
-- as - `service_role`. If that role holds no privilege on the tables 001 created, every
-- batch fails `42501 permission denied for table balance_versions`; the Edge Function
-- answers a generic 500 and the client (reading 5xx as transient) retries the same run
-- forever, so ingest silently stops while every other check stays green. That is the
-- failure 018 removes, and it is invisible in a migration's text - only an ACL shows it.
--
-- `service_role` need not exist on the plain PostgreSQL this test runs against (008-020
-- are all guarded that way), so the check is skipped there and says so, rather than
-- passing as though it had run.
-- ===========================================================================
do $$
declare
    tbl     text;
    missing text := '';
begin
    if not exists (select 1 from pg_roles where rolname = 'service_role') then
        raise notice '018: no service_role on this server; skipping the ingest-privilege check (expected on a plain PostgreSQL)';
        return;
    end if;

    -- The RPC inserts every section, then updates the run and turn start/end halves, so
    -- INSERT on all four tables and UPDATE on the ones a half seals are what it needs.
    foreach tbl in array array[
        'balance_versions', 'telemetry_runs', 'telemetry_turns', 'telemetry_decisions'
    ] loop
        if not has_table_privilege('service_role', 'public.' || tbl, 'INSERT') then
            missing := missing || tbl || ' INSERT; ';
        end if;
        if not has_table_privilege('service_role', 'public.' || tbl, 'UPDATE') then
            missing := missing || tbl || ' UPDATE; ';
        end if;
    end loop;

    if missing <> '' then
        raise exception '018: service_role is missing a table privilege the ingest needs: %', missing;
    end if;

    -- The grant never widens what a player can reach: RLS on all four tables (001) is the
    -- reason a leak stays impossible even where a grant exists, so it must still be on.
    foreach tbl in array array[
        'balance_versions', 'telemetry_runs', 'telemetry_turns', 'telemetry_decisions'
    ] loop
        if not (select relrowsecurity from pg_class where oid = ('public.' || tbl)::regclass) then
            raise exception '018: % must keep row level security enabled', tbl;
        end if;
    end loop;
end $$;


-- ===========================================================================
-- 2. Every balance view is production-only, and the "clean" set is exactly the one
--    Tools/analyze_telemetry.py calls --production-only plus its abandoned rule.
--
-- Seven runs, each a different way to be in or out of the set:
--
--   a1  clean, won
--   a2  clean, lost            (killed_by is set)
--   a3  a developer build      (is_debug_build)
--   a4  a tester tool touched  (was_debug_tainted)
--   a5  restarted mid-battle   (abandoned, victory = false)
--   a6  still in flight        (victory is null, no run_seed)
--   b1  clean, won, other balance patch
-- ===========================================================================
insert into balance_versions (balance_hash, game_version)
values ('bal_a', '0.1'), ('bal_b', '0.1'), ('bal_c', '0.1');

insert into telemetry_runs (
    run_id, balance_hash, game_version, is_debug_build, was_debug_tainted, abandoned,
    ally_lineup, victory, end_reason, final_wave, total_turns, total_decisions,
    run_seed, player_run_number, killed_by, started_at, flags
) values
    ('00000000-0000-4000-8000-0000000000a1', 'bal_a', '0.1', false, false, false,
     '{striker,buff,healer}', true, 'final_wave_cleared', 3, 12, 40,
     101, 1, null, now() - interval '3 hours', '{"exp": true}'),
    ('00000000-0000-4000-8000-0000000000a2', 'bal_a', '0.1', false, false, false,
     '{striker}', false, 'defeat', 2, 9, 30,
     102, 5, 'boss_enemy / boss_enemy_ult', now() - interval '2 hours', '{}'),
    ('00000000-0000-4000-8000-0000000000a3', 'bal_a', '0.1', true, false, false,
     '{striker}', true, 'final_wave_cleared', 3, 11, 33,
     103, 1, null, now() - interval '1 hour', '{"exp": true}'),
    ('00000000-0000-4000-8000-0000000000a4', 'bal_a', '0.1', false, true, false,
     '{striker}', true, 'final_wave_cleared', 3, 10, 31,
     104, 1, null, now() - interval '50 minutes', '{"exp": true}'),
    ('00000000-0000-4000-8000-0000000000a5', 'bal_a', '0.1', false, false, true,
     '{striker}', false, 'abandoned', 2, 4, 12,
     105, 1, null, now() - interval '40 minutes', '{"exp": true}'),
    ('00000000-0000-4000-8000-0000000000a6', 'bal_c', '0.1', false, false, false,
     '{striker}', null, null, null, null, null,
     null, 1, null, now() - interval '30 minutes', '{}'),
    ('00000000-0000-4000-8000-0000000000b1', 'bal_b', '0.1', false, false, false,
     '{healer}', true, 'final_wave_cleared', 3, 14, 44,
     107, 2, null, now() - interval '20 minutes', '{"exp": true}');

-- One decision per run, every one of them an applied play: `s_live` is taken by the two
-- clean `bal_a` runs while `s_other` is offered beside it in a1 and passed over, and
-- `s_debug` / `s_tainted` / `s_abandoned` only ever exist on the runs that must be
-- dropped. b1 carries its own skill so it cannot move the `s_live` denominator.
insert into telemetry_decisions (
    event_id, run_id, turn_number, decision_type, skill_id,
    offered_skills, chosen_payload
) values
    ('10000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-0000000000a1', 1,
     'play_card', 's_live', '{s_live,s_other}',
     '{"applied": true, "skill_id": "s_live"}'),
    ('10000000-0000-4000-8000-0000000000a2', '00000000-0000-4000-8000-0000000000a2', 1,
     'play_card', 's_live', '{s_live}',
     '{"applied": true, "skill_id": "s_live"}'),
    ('10000000-0000-4000-8000-0000000000a3', '00000000-0000-4000-8000-0000000000a3', 1,
     'play_card', 's_debug', '{s_debug}',
     '{"applied": true, "skill_id": "s_debug"}'),
    ('10000000-0000-4000-8000-0000000000a4', '00000000-0000-4000-8000-0000000000a4', 1,
     'play_card', 's_tainted', '{s_tainted}',
     '{"applied": true, "skill_id": "s_tainted"}'),
    ('10000000-0000-4000-8000-0000000000a5', '00000000-0000-4000-8000-0000000000a5', 1,
     'play_card', 's_abandoned', '{s_abandoned}',
     '{"applied": true, "skill_id": "s_abandoned"}'),
    ('10000000-0000-4000-8000-0000000000b1', '00000000-0000-4000-8000-0000000000b1', 1,
     'play_card', 's_b', '{s_b}',
     '{"applied": true, "skill_id": "s_b"}');

-- ---------------------------------------------------------- v_replayable_runs
-- 006 was written because this was the one view that was not production-only: it
-- listed developer builds, tester-tainted runs and battles a player restarted, so a
-- "replay this outlier" seed could reproduce a run no other number in the report had
-- seen. It is also the one view whose order is part of its contract - newest first,
-- because that is how it is read.
do $$
declare
    ids text;
    newest text;
begin
    select string_agg(run_id::text, ',' order by run_id) into ids from v_replayable_runs;
    if ids is distinct from '00000000-0000-4000-8000-0000000000a1'
                          || ',00000000-0000-4000-8000-0000000000a2'
                          || ',00000000-0000-4000-8000-0000000000b1' then
        raise exception 'v_replayable_runs should hold exactly a1, a2 and b1, got %',
            coalesce(ids, '(nothing)');
    end if;

    select run_id::text into newest from v_replayable_runs limit 1;
    if newest is distinct from '00000000-0000-4000-8000-0000000000b1' then
        raise exception 'v_replayable_runs must list the newest run first, got %', newest;
    end if;
end $$;

-- ------------------------------------------------------------ v_flag_cohorts
-- One row per flag *per balance patch*, so the flag-off side of a comparison is always
-- the same patch as the flag-on side (004) - and an abandoned run is not a loss (005).
-- Both bugs show up in one number: `exp` won every run it was on.
do $$
declare
    on_rate numeric;
    row_count bigint;
    off_runs bigint;
begin
    select count(*) into row_count from v_flag_cohorts;
    if row_count <> 2 then
        raise exception 'v_flag_cohorts must be scoped per balance_hash (2 patches carry the flag), got % row(s)', row_count;
    end if;

    select win_rate_on, runs_off into on_rate, off_runs
      from v_flag_cohorts where flag = 'exp' and balance_hash = 'bal_a';
    if on_rate is distinct from 100.0 then
        raise exception 'v_flag_cohorts: exp on bal_a won 100%% of its runs, got % (an abandoned run counted as a loss?)', on_rate;
    end if;
    if off_runs <> 1 then
        raise exception 'v_flag_cohorts: exp on bal_a should have 1 run off, got %', off_runs;
    end if;
end $$;

-- -------------------------------------------------------- v_skill_pick_rates
-- The honest denominator: `picked / offered`, where offered is the times the skill was
-- actually legal. `s_live` was offered twice and taken twice; `s_other` was offered
-- once and never taken. The three skills that only exist on an excluded run must not
-- appear at all - the production-only filter, expressed as a denominator.
do $$
declare
    offered_count bigint;
    picked_count bigint;
    other_rate numeric;
    leaked text;
begin
    select offered, picked into offered_count, picked_count
      from v_skill_pick_rates where skill_id = 's_live';
    if offered_count <> 2 or picked_count <> 2 then
        raise exception 'v_skill_pick_rates: s_live should be 2 of 2 offers, got % of %',
            picked_count, offered_count;
    end if;

    select pick_rate into other_rate from v_skill_pick_rates where skill_id = 's_other';
    if other_rate is distinct from 0.0 then
        raise exception 'v_skill_pick_rates: s_other was never taken, its pick_rate must be 0, got %', other_rate;
    end if;

    -- A developer build or a run a tester tool touched is not evidence about players.
    select string_agg(skill_id, ', ') into leaked from v_skill_pick_rates
    where skill_id in ('s_debug', 's_tainted');
    if leaked is not null then
        raise exception 'v_skill_pick_rates leaked a non-production skill: %', leaked;
    end if;

    -- ...but an abandoned run's decision *is* a decision: the player really did make it
    -- before quitting, and Tools/analyze_telemetry.py counts it in exactly the same
    -- place. Only the views that turn a run into a win or a loss drop abandoned runs.
    select offered, picked into offered_count, picked_count
      from v_skill_pick_rates where skill_id = 's_abandoned';
    if offered_count <> 1 or picked_count <> 1 then
        raise exception 'v_skill_pick_rates: a decision made before a player quit still counts, got % of %',
            picked_count, offered_count;
    end if;

    -- v_cohort_pick_rates is the deliberate exception: it exists to show how experience
    -- changes a pick rate, and an unfinished run has no experience to attribute, so it
    -- drops them - the same asymmetry the local report draws.
    if exists (select 1 from v_cohort_pick_rates where skill_id = 's_abandoned') then
        raise exception 'v_cohort_pick_rates must not count a run that was never finished';
    end if;
end $$;

-- ------------------------------------------------------------ v_chose_instead
-- The opportunity cost of passing `s_other` over: the player played `s_live` instead.
-- The skill that *was* taken gets no row here, because "chose instead" of itself is
-- not a question.
do $$
declare
    instead text;
    taken_itself bigint;
begin
    select instead_action into instead from v_chose_instead where offered_skill = 's_other';
    if instead is distinct from 'play:s_live' then
        raise exception 'v_chose_instead: passing s_other should read as play:s_live, got %',
            coalesce(instead, '(no row)');
    end if;

    select count(*) into taken_itself from v_chose_instead where offered_skill = 's_live';
    if taken_itself <> 0 then
        raise exception 'v_chose_instead must not answer for a skill that was taken (% row(s))', taken_itself;
    end if;
end $$;

-- ------------------------------------------------------------- v_run_overview
-- Finished battles and abandoned ones are counted separately, and the averages only
-- ever see finished battles - quitting must not look like losing.
do $$
declare
    finished bigint;
    abandoned bigint;
    win_rate_value numeric;
    turns numeric;
    abandon_wave numeric;
begin
    select finished_runs, abandoned_runs, win_rate, avg_turns, avg_abandon_wave
      into finished, abandoned, win_rate_value, turns, abandon_wave
      from v_run_overview where balance_hash = 'bal_a';

    if finished <> 2 or abandoned <> 1 then
        raise exception 'v_run_overview: bal_a should be 2 finished / 1 abandoned, got %/%', finished, abandoned;
    end if;
    if win_rate_value is distinct from 0.5 then
        raise exception 'v_run_overview: bal_a win_rate should be 0.5, got %', win_rate_value;
    end if;
    if turns is distinct from 10.5 then
        raise exception 'v_run_overview: avg_turns over the two finished runs should be 10.5 (the abandoned run''s 4 turns must not be pooled), got %', turns;
    end if;
    if abandon_wave is distinct from 2.0 then
        raise exception 'v_run_overview: avg_abandon_wave should be 2.0, got %', abandon_wave;
    end if;
end $$;

-- ------------------------------------------------------------ v_defeat_causes
-- The abandoned run lost as well, so a view that filtered on `not victory` alone would
-- report an abandon as a defeat cause.
do $$
declare
    causes bigint;
    killer text;
begin
    select count(*) into causes from v_defeat_causes;
    if causes <> 1 then
        raise exception 'v_defeat_causes: exactly one run was a real defeat, got % row(s)', causes;
    end if;

    select killed_by into killer from v_defeat_causes;
    if killer is distinct from 'boss_enemy / boss_enemy_ult' then
        raise exception 'v_defeat_causes: killed_by should be the enemy/skill pair, got %', coalesce(killer, '(null)');
    end if;
end $$;

-- ------------------------------------------------------------- received_at (007)
-- The receive stamp is the database's own clock. a1 was inserted with a client-supplied
-- `started_at` three hours in the past, so the two must differ - if they agree, the
-- column is not the server clock and a wrong client clock would flow straight into it.
do $$
declare
    received       timestamptz;
    client_started timestamptz;
    decision_stamp timestamptz;
    turn_stamp     timestamptz;
    reingested     timestamptz;
begin
    select received_at, started_at into received, client_started
      from telemetry_runs where run_id = '00000000-0000-4000-8000-0000000000a1';
    if received is null then
        raise exception '007: received_at must default to now() on insert';
    end if;
    if now() - received > interval '5 minutes' then
        raise exception '007: received_at must be the ingest time, got a skew of %', now() - received;
    end if;
    if received <= client_started then
        raise exception '007: received_at must be the server clock, independent of the client started_at';
    end if;

    -- The stamp is on all three tables, not only the run: a decision or a turn written
    -- without it would leave an operational query that joins them with nothing to read.
    select received_at into decision_stamp from telemetry_decisions
     where event_id = '10000000-0000-4000-8000-0000000000a1';
    if decision_stamp is null then
        raise exception '007: telemetry_decisions.received_at must default to now()';
    end if;

    insert into telemetry_turns (run_id, turn_number)
    values ('00000000-0000-4000-8000-0000000000a1', 99);
    select received_at into turn_stamp from telemetry_turns
     where run_id = '00000000-0000-4000-8000-0000000000a1' and turn_number = 99;
    if turn_stamp is null then
        raise exception '007: telemetry_turns.received_at must default to now()';
    end if;

    -- This script is one transaction, so `now()` is frozen at transaction_timestamp() and
    -- a stamp rewritten to now() would read back unchanged - the assertion would pass on a
    -- column that had in fact been overwritten. Backdate the row first, so the old value
    -- survives only if nothing touches it.
    update telemetry_runs set received_at = received - interval '10 minutes'
     where run_id = '00000000-0000-4000-8000-0000000000a1';

    -- The ingest never names the column, so the ON CONFLICT DO UPDATE a run's end half
    -- sends must leave the stamp alone instead of rewriting it.
    insert into telemetry_runs (run_id, total_decisions)
    values ('00000000-0000-4000-8000-0000000000a1', 41)
    on conflict (run_id) do update set total_decisions = excluded.total_decisions;
    select received_at into reingested
      from telemetry_runs where run_id = '00000000-0000-4000-8000-0000000000a1';
    if reingested is distinct from received - interval '10 minutes' then
        raise exception '007: an upsert of other columns must not rewrite received_at (want %, got %)',
            received - interval '10 minutes', reingested;
    end if;
end $$;

truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;

-- ===========================================================================
-- 3. The lift is the mean over *plays*, not over strata.
--
-- The same fixture Tools/analyze_telemetry_test.py calls "lopsided": `heavy` is played
-- three times on an already-winning board (baseline 100%, so delta 0) and once in an
-- even fight (baseline 50%, so delta 0.5). Weighting the two strata equally reports
-- 0.25; averaging per play reports 0.125, and 0.125 is what the view must produce -
-- a card played 99 times in an even fight and once while already winning must not read
-- as a 50/50 blend.
--
--   a, b  won        c, d, e  lost
--   even board     ally 0.6 / enemy 0.9 / threat 0.1
--   winning board  ally 0.9 / enemy 0.1 / threat 0.0
-- ===========================================================================
insert into balance_versions (balance_hash, game_version) values ('bal_lift', '0.1');

insert into telemetry_runs (run_id, balance_hash, game_version, victory, run_seed, started_at)
values
    ('00000000-0000-4000-8000-00000000003a', 'bal_lift', '0.1', true,  201, now() - interval '9 minutes'),
    ('00000000-0000-4000-8000-00000000003b', 'bal_lift', '0.1', true,  202, now() - interval '8 minutes'),
    ('00000000-0000-4000-8000-00000000003c', 'bal_lift', '0.1', false, 203, now() - interval '7 minutes'),
    ('00000000-0000-4000-8000-00000000003d', 'bal_lift', '0.1', false, 204, now() - interval '6 minutes'),
    ('00000000-0000-4000-8000-00000000003e', 'bal_lift', '0.1', false, 205, now() - interval '5 minutes');

-- Five even-fight fillers, three winning-board `heavy` plays and one even-fight
-- `heavy`: six even-fight decisions of which three were won, so the even baseline is
-- 0.5, and three winning-board decisions all won, so that baseline is 1.0.
insert into telemetry_decisions (
    event_id, run_id, decision_type, skill_id,
    ally_hp_pct_before, enemy_hp_pct_before, threat_ratio_before, chosen_payload
)
select gen_random_uuid(), run_id::uuid, 'play_card', skill, ally, enemy, threat,
       jsonb_build_object('applied', true, 'skill_id', skill,
                          'card', jsonb_build_object('key', '3'))
from (values
    ('00000000-0000-4000-8000-00000000003a', 'filler', 0.6, 0.9, 0.1),
    ('00000000-0000-4000-8000-00000000003b', 'filler', 0.6, 0.9, 0.1),
    ('00000000-0000-4000-8000-00000000003c', 'filler', 0.6, 0.9, 0.1),
    ('00000000-0000-4000-8000-00000000003d', 'filler', 0.6, 0.9, 0.1),
    ('00000000-0000-4000-8000-00000000003e', 'filler', 0.6, 0.9, 0.1),
    ('00000000-0000-4000-8000-00000000003a', 'heavy',  0.9, 0.1, 0.0),
    ('00000000-0000-4000-8000-00000000003a', 'heavy',  0.9, 0.1, 0.0),
    ('00000000-0000-4000-8000-00000000003b', 'heavy',  0.9, 0.1, 0.0),
    ('00000000-0000-4000-8000-00000000003a', 'heavy',  0.6, 0.9, 0.1)
) as plays(run_id, skill, ally, enemy, threat);

do $$
declare
    play_count bigint;
    raw_rate numeric;
    lift_value numeric;
begin
    select casts, round(raw_win_rate::numeric, 6), round(advantage_adjusted_lift::numeric, 6)
      into play_count, raw_rate, lift_value
      from v_win_loss_presence where choice = 'skill:heavy';

    if play_count <> 4 then
        raise exception 'v_win_loss_presence: skill:heavy was played 4 times, got %', play_count;
    end if;
    if raw_rate is distinct from 1.0 then
        raise exception 'v_win_loss_presence: skill:heavy raw win rate should stay 100%% - the trap the lift removes - got %', raw_rate;
    end if;
    if lift_value is distinct from 0.125 then
        raise exception 'v_win_loss_presence: skill:heavy lift should be 0.125 (mean over plays), got %; 0.25 means the strata are being weighted equally', lift_value;
    end if;

    -- The always-played filler is the control: it appears in every even fight and in
    -- neither winning one, so its lift is exactly minus the even baseline (-0.5).
    select round(advantage_adjusted_lift::numeric, 6) into lift_value
      from v_win_loss_presence where choice = 'skill:filler';
    if lift_value is distinct from -0.1 then
        raise exception 'v_win_loss_presence: skill:filler lift should be -0.1 (2 wins of 5 plays minus the 0.5 even baseline), got %', lift_value;
    end if;

    -- The same plays also carry a card key, so the card row must agree with the skill
    -- rows: 6 wins of 9 plays, and a lift of zero because the wins are exactly the
    -- ones the two baselines already predicted.
    select casts, round(raw_win_rate::numeric, 6), round(advantage_adjusted_lift::numeric, 6)
      into play_count, raw_rate, lift_value
      from v_win_loss_presence where choice = 'card:3';
    if play_count <> 9 or raw_rate is distinct from 0.666667 or lift_value is distinct from 0.0 then
        raise exception 'v_win_loss_presence: card:3 should be 9 plays / 0.666667 / 0 lift, got % / % / %',
            play_count, raw_rate, lift_value;
    end if;
end $$;

truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;

-- ===========================================================================
-- 4. A decision with no board snapshot is 'desperate', never 'winning'.
--
-- Every comparison against a NULL is NULL, so the first version of the CASE fell
-- through to ELSE and bucketed an unknown board as 'even'. That is the one reading the
-- local report refuses to make: an unknown board must never be treated as a winning
-- one, and Tools/analyze_telemetry.py buckets it 'desperate'. 006 coalesces the three
-- metrics so the two agree.
--
-- The number that exposes it is the *baseline* the snapshot-less play is measured
-- against, and the fixture makes the three strata disagree on purpose:
--
--   n1  won,  no snapshot at all  -> 'desperate' (baseline 0.5, shared with n3)
--   n2  won,  already winning     -> 'winning'   (baseline 1.0)
--   n3  lost, hurt and threatened -> 'desperate'
--
-- Under 006 the snapshot-less win lifts 0.5 (it was played in a 50/50 stratum); if it
-- were read as 'even' it would be alone in that stratum, so its baseline would be its
-- own 100% and it would lift 0.0 - a win-more card that looks like it never helped.
-- ===========================================================================
insert into balance_versions (balance_hash, game_version) values ('bal_null', '0.1');

insert into telemetry_runs (run_id, balance_hash, game_version, victory, run_seed, started_at)
values
    ('00000000-0000-4000-8000-00000000004a', 'bal_null', '0.1', true,  301, now() - interval '4 minutes'),
    ('00000000-0000-4000-8000-00000000004b', 'bal_null', '0.1', true,  302, now() - interval '3 minutes'),
    ('00000000-0000-4000-8000-00000000004c', 'bal_null', '0.1', false, 303, now() - interval '2 minutes');

insert into telemetry_decisions (
    event_id, run_id, decision_type, skill_id,
    ally_hp_pct_before, enemy_hp_pct_before, threat_ratio_before, chosen_payload
) values
    -- No snapshot at all: the turn event that would have carried the metrics never
    -- arrived, so all three columns are NULL.
    ('10000000-0000-4000-8000-00000000004a', '00000000-0000-4000-8000-00000000004a',
     'play_card', 's_null', null, null, null,
     '{"applied": true, "skill_id": "s_null"}'),
    ('10000000-0000-4000-8000-00000000004b', '00000000-0000-4000-8000-00000000004b',
     'play_card', 's_winning', 0.9, 0.1, 0.0,
     '{"applied": true, "skill_id": "s_winning"}'),
    ('10000000-0000-4000-8000-00000000004c', '00000000-0000-4000-8000-00000000004c',
     'play_card', 's_desperate', 0.2, 0.9, 0.1,
     '{"applied": true, "skill_id": "s_desperate"}');

do $$
declare
    lift numeric;
begin
    select round(advantage_adjusted_lift::numeric, 6) into lift
      from v_win_loss_presence where choice = 'skill:s_null';
    if lift is distinct from 0.5 then
        raise exception 'v_win_loss_presence: a snapshot-less win must be bucketed with the hurt half of the board (lift 0.5), got %; 0.0 means the NULL row fell through to ELSE and became its own 100%% stratum', lift;
    end if;

    select round(advantage_adjusted_lift::numeric, 6) into lift
      from v_win_loss_presence where choice = 'skill:s_desperate';
    if lift is distinct from -0.5 then
        raise exception 'v_win_loss_presence: the real desperate loss must share a stratum with the snapshot-less win (lift -0.5), got %', lift;
    end if;

    select round(advantage_adjusted_lift::numeric, 6) into lift
      from v_win_loss_presence where choice = 'skill:s_winning';
    if lift is distinct from 0.0 then
        raise exception 'v_win_loss_presence: a win on an already-winning board lifts nothing, got %', lift;
    end if;
end $$;

truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;

-- ===========================================================================
-- 5. Sub-prompts (a skill that asked which enemy to hit) survive the ingest.
--
-- `decision.sub_prompts` is where the target a skill asked for is recorded, and
-- `v_target_priority` reads it out of `offered_options`. The ingest used to drop it
-- on the floor while serialising the decision, so the view was correct and always
-- empty - a bug no local report could see, because the local report reads the spool
-- file rather than the database.
--
--   p1  clean    -- a pick_target prompt (boss, mob / took boss) and a pick_card one
--   p2  a developer build -- the same prompt, offering mob; not evidence
--   p3  clean    -- no sub_prompts at all
-- ===========================================================================
insert into balance_versions (balance_hash, game_version) values ('bal_prompt', '0.1');

insert into telemetry_runs (run_id, balance_hash, game_version, is_debug_build, victory, run_seed, started_at)
values
    ('00000000-0000-4000-8000-00000000005a', 'bal_prompt', '0.1', false, true, 401, now() - interval '3 minutes'),
    ('00000000-0000-4000-8000-00000000005b', 'bal_prompt', '0.1', true,  true, 402, now() - interval '2 minutes'),
    ('00000000-0000-4000-8000-00000000005c', 'bal_prompt', '0.1', false, true, 403, now() - interval '1 minute');

insert into telemetry_decisions (
    event_id, run_id, decision_type, skill_id, offered_options, chosen_payload
) values
    ('10000000-0000-4000-8000-00000000005a', '00000000-0000-4000-8000-00000000005a',
     'play_card', 's_pick',
     '{"sub_prompts": [
         {"prompt": "pick_target",
          "candidates": [{"unit_id": "boss"}, {"unit_id": "mob"}],
          "picked": [{"unit_id": "boss"}]},
         {"prompt": "pick_card",
          "candidates": [{"key": "3"}],
          "picked": [{"key": "3"}]}
      ]}',
     '{"applied": true, "skill_id": "s_pick"}'),
    ('10000000-0000-4000-8000-00000000005b', '00000000-0000-4000-8000-00000000005b',
     'play_card', 's_pick',
     '{"sub_prompts": [
         {"prompt": "pick_target",
          "candidates": [{"unit_id": "mob"}],
          "picked": [{"unit_id": "mob"}]}
      ]}',
     '{"applied": true, "skill_id": "s_pick"}'),
    ('10000000-0000-4000-8000-00000000005c', '00000000-0000-4000-8000-00000000005c',
     'play_card', 's_plain', '{}',
     '{"applied": true, "skill_id": "s_plain"}');

do $$
declare
    row_count bigint;
    offered_count bigint;
    picked_count bigint;
    null_candidates bigint;
begin
    select count(*) into row_count from v_target_priority;
    if row_count <> 2 then
        raise exception 'v_target_priority: the one production prompt offers 2 candidates, got % row(s) - 0 means sub_prompts never reached offered_options', row_count;
    end if;

    select count(*) into null_candidates from v_target_priority where candidate_unit_id is null;
    if null_candidates <> 0 then
        raise exception 'v_target_priority: a pick_card prompt leaked in as a NULL candidate (% row(s))', null_candidates;
    end if;

    select offered, picked into offered_count, picked_count
      from v_target_priority where candidate_unit_id = 'mob';
    if offered_count <> 1 or picked_count <> 0 then
        raise exception 'v_target_priority: mob was offered once and never picked, got % of % (a developer build must not count)', picked_count, offered_count;
    end if;

    select offered, picked into offered_count, picked_count
      from v_target_priority where candidate_unit_id = 'boss';
    if offered_count <> 1 or picked_count <> 1 then
        raise exception 'v_target_priority: boss was offered once and taken, got % of %', picked_count, offered_count;
    end if;
end $$;

-- ===========================================================================
-- 6. The batch ingest is one transaction, and each half of a record lands once (009).
--
-- The Edge Function no longer writes seven times; it hands the whole batch to
-- public.ingest_telemetry_batch, which writes the sections in order and seals each half
-- of a record with a server stamp. Two things have to be true for that to be safe, and
-- both are asserted here because neither is visible in a diff:
--
--   * a replayed half (the same run_id or turn, a second time) must NOT overwrite what
--     landed first - otherwise anyone holding the public anon key could rewrite a
--     finished run;
--   * a failure part-way through must roll the whole batch back, so a partial batch can
--     never leave a run without its seed, or a turn without its outcome.
-- ===========================================================================
do $$
declare
    stored      jsonb;
    stored2     jsonb;
    run_hash    text;
    seed_value  bigint;
    run_victory boolean;
    reason_text text;
    dice        int;
    damage      int;
    found       int;
    flags_text  jsonb;
    debug_flag  boolean;
    lineup_arr  text[];
begin
    -- One batch: a run's start and end, a turn's start and end, a balance row and a
    -- decision - written through the RPC exactly as the Edge Function would.
    stored := public.ingest_telemetry_batch(jsonb_build_object(
        'balance_versions', jsonb_build_array(jsonb_build_object(
            'balance_hash', 'bal_rpc', 'game_version', '0.1', 'config_snapshot', '{}'::jsonb)),
        'run_skeletons', '[]'::jsonb,
        'run_starts', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e1',
            'player_anon_id', '00000000-0000-4000-8000-0000000000f1',
            'balance_hash', 'bal_rpc', 'game_version', '0.1', 'is_debug_build', false,
            'ally_lineup', jsonb_build_array('striker'), 'starting_deck', null,
            'config_snapshot', null, 'flags', jsonb_build_object('exp', true),
            'run_seed', 4242, 'player_run_number', 3,
            'started_at', to_jsonb('2024-01-01T00:00:00Z'::timestamptz))),
        'run_ends', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e1',
            'was_debug_tainted', false, 'abandoned', false, 'victory', true,
            'end_reason', 'final_wave_cleared', 'final_wave', 3, 'total_turns', 5,
            'total_decisions', 12, 'killed_by', null,
            'ended_at', to_jsonb('2024-01-01T01:00:00Z'::timestamptz))),
        'turn_starts', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e1', 'turn_number', 1,
            'wave_index', 0, 'dice_sides', 6,
            'active_enemy_ids', jsonb_build_array('normal_enemy'),
            'ally_hp_pct_start', 0.8, 'enemy_hp_pct_start', 1.0,
            'incoming_intent_damage', 3, 'threat_ratio', 0.2,
            'intents_json', '[]'::jsonb, 'hand_start_json', '[]'::jsonb)),
        'turn_ends', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e1', 'turn_number', 1,
            'unused_actions', 1, 'unused_merges', 0, 'damage_dealt', 9, 'hp_lost', 2,
            'shield_blocked', 4, 'merges_made', 1, 'converts_made', 0,
            'player_skills_used', jsonb_build_array('striker_1'),
            'player_ultimates_cast', '[]'::jsonb, 'enemy_damage_json', '[]'::jsonb)),
        'decisions', jsonb_build_array(jsonb_build_object(
            'event_id', '00000000-0000-4000-8000-0000000000d1',
            'run_id', '00000000-0000-4000-8000-0000000000e1', 'turn_number', 1,
            'decision_type', 'play_card', 'skill_id', 'striker_1',
            'offered_skills', jsonb_build_array('striker_1'),
            'active_enemy_ids', jsonb_build_array('normal_enemy'),
            'chosen_payload', jsonb_build_object('applied', true, 'skill_id', 'striker_1')))
    ));

    if (stored ->> 'balance_versions')::int <> 1 or (stored ->> 'run_starts')::int <> 1
       or (stored ->> 'run_ends')::int <> 1 or (stored ->> 'turn_starts')::int <> 1
       or (stored ->> 'turn_ends')::int <> 1 or (stored ->> 'decisions')::int <> 1 then
        raise exception '009: a full batch should write one row per section, got %', stored;
    end if;

    select balance_hash, run_seed, victory, end_reason
      into run_hash, seed_value, run_victory, reason_text
      from telemetry_runs where run_id = '00000000-0000-4000-8000-0000000000e1';
    if run_hash <> 'bal_rpc' or seed_value <> 4242 or run_victory is not true
       or reason_text <> 'final_wave_cleared' then
        raise exception '009: the run row did not land (hash %, seed %, victory %, reason %)',
            run_hash, seed_value, run_victory, reason_text;
    end if;

    select dice_sides, damage_dealt into dice, damage from telemetry_turns
     where run_id = '00000000-0000-4000-8000-0000000000e1' and turn_number = 1;
    if dice <> 6 or damage <> 9 then
        raise exception '009: both halves of the turn must merge onto one row (dice %, damage %)', dice, damage;
    end if;

    -- The same batch again, with tampered values: the seals must ignore it, and the
    -- response must report zeros rather than a phantom "stored everything".
    stored2 := public.ingest_telemetry_batch(jsonb_build_object(
        'balance_versions', '[]'::jsonb, 'run_skeletons', '[]'::jsonb,
        'run_starts', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e1',
            'balance_hash', 'bal_rpc', 'run_seed', 9999, 'flags', jsonb_build_object('cheat', true))),
        'run_ends', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e1',
            'victory', false, 'end_reason', 'tampered')),
        'turn_starts', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e1', 'turn_number', 1, 'dice_sides', 20)),
        'turn_ends', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e1', 'turn_number', 1,
            'unused_actions', 99, 'damage_dealt', 1234)),
        'decisions', jsonb_build_array(jsonb_build_object(
            'event_id', '00000000-0000-4000-8000-0000000000d1',
            'run_id', '00000000-0000-4000-8000-0000000000e1', 'turn_number', 1,
            'decision_type', 'play_card'))
    ));

    if (stored2 ->> 'run_starts')::int <> 0 or (stored2 ->> 'run_ends')::int <> 0
       or (stored2 ->> 'turn_starts')::int <> 0 or (stored2 ->> 'turn_ends')::int <> 0
       or (stored2 ->> 'decisions')::int <> 0 then
        raise exception '009: a replayed half must write nothing, got %', stored2;
    end if;

    select run_seed, victory, end_reason into seed_value, run_victory, reason_text
      from telemetry_runs where run_id = '00000000-0000-4000-8000-0000000000e1';
    if seed_value <> 4242 or run_victory is not true or reason_text <> 'final_wave_cleared' then
        raise exception '009: a replay overwrote the run (seed %, victory %, reason %)',
            seed_value, run_victory, reason_text;
    end if;

    select dice_sides, damage_dealt into dice, damage from telemetry_turns
     where run_id = '00000000-0000-4000-8000-0000000000e1' and turn_number = 1;
    if dice <> 6 or damage <> 9 then
        raise exception '009: a replay overwrote the turn (dice %, damage %)', dice, damage;
    end if;

    -- A run whose end half arrives first, then its (richer) start half: the start must
    -- heal the row without touching the result the end half already wrote.
    perform public.ingest_telemetry_batch(jsonb_build_object(
        'balance_versions', '[]'::jsonb, 'run_skeletons', '[]'::jsonb, 'run_starts', '[]'::jsonb,
        'turn_starts', '[]'::jsonb, 'turn_ends', '[]'::jsonb, 'decisions', '[]'::jsonb,
        'run_ends', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e2', 'victory', false, 'end_reason', 'defeat'))
    ));
    perform public.ingest_telemetry_batch(jsonb_build_object(
        'balance_versions', '[]'::jsonb, 'run_skeletons', '[]'::jsonb, 'run_ends', '[]'::jsonb,
        'turn_starts', '[]'::jsonb, 'turn_ends', '[]'::jsonb, 'decisions', '[]'::jsonb,
        'run_starts', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e2', 'balance_hash', 'bal_rpc', 'run_seed', 77))
    ));
    select run_seed, victory, balance_hash into seed_value, run_victory, run_hash
      from telemetry_runs where run_id = '00000000-0000-4000-8000-0000000000e2';
    if seed_value <> 77 or run_hash <> 'bal_rpc' or run_victory is not false then
        raise exception '009: a late start half must heal without blanking the end (seed %, hash %, victory %)',
            seed_value, run_hash, run_victory;
    end if;

    -- A start half whose every column is NULL still counts as "the start landed", which is
    -- the whole reason the seal is a server column and not one of the payload columns: a
    -- client field that can itself be NULL is no marker at all.
    perform public.ingest_telemetry_batch(jsonb_build_object(
        'balance_versions', '[]'::jsonb, 'run_skeletons', '[]'::jsonb, 'run_ends', '[]'::jsonb,
        'turn_starts', '[]'::jsonb, 'turn_ends', '[]'::jsonb, 'decisions', '[]'::jsonb,
        'run_starts', jsonb_build_array(jsonb_build_object('run_id', '00000000-0000-4000-8000-0000000000e3'))
    ));
    perform public.ingest_telemetry_batch(jsonb_build_object(
        'balance_versions', '[]'::jsonb, 'run_skeletons', '[]'::jsonb, 'run_ends', '[]'::jsonb,
        'turn_starts', '[]'::jsonb, 'turn_ends', '[]'::jsonb, 'decisions', '[]'::jsonb,
        'run_starts', jsonb_build_array(jsonb_build_object(
            'run_id', '00000000-0000-4000-8000-0000000000e3', 'run_seed', 55))
    ));
    select coalesce(run_seed, -1), flags, is_debug_build, ally_lineup
      into seed_value, flags_text, debug_flag, lineup_arr
      from telemetry_runs where run_id = '00000000-0000-4000-8000-0000000000e3';
    if seed_value <> -1 then
        raise exception '009: a null-only start half must still seal the start (seed %)', seed_value;
    end if;
    -- Naming a `not null default ...` column with a NULL bypasses the default and trips
    -- 23502, so the function coalesces each one: the row must carry the table defaults.
    if flags_text <> '{}'::jsonb or debug_flag is not false or lineup_arr <> '{}'::text[] then
        raise exception '009: an omitted column must take its table default (flags %, debug %, lineup %)',
            flags_text, debug_flag, lineup_arr;
    end if;

    -- A batch of decisions alone, with no run start, must create the parent skeleton in the
    -- same call and not fail its foreign key.
    perform public.ingest_telemetry_batch(jsonb_build_object(
        'balance_versions', '[]'::jsonb, 'run_starts', '[]'::jsonb, 'run_ends', '[]'::jsonb,
        'turn_starts', '[]'::jsonb, 'turn_ends', '[]'::jsonb,
        'run_skeletons', jsonb_build_array(jsonb_build_object('run_id', '00000000-0000-4000-8000-0000000000e4')),
        'decisions', jsonb_build_array(jsonb_build_object(
            'event_id', '00000000-0000-4000-8000-0000000000d4',
            'run_id', '00000000-0000-4000-8000-0000000000e4', 'decision_type', 'end_turn'))
    ));
    select count(*) into found from telemetry_decisions
     where event_id = '00000000-0000-4000-8000-0000000000d4';
    if found <> 1 then
        raise exception '009: a decisions-only batch must create its run skeleton, then store the decision';
    end if;
end $$;


-- A batch that fails part-way leaves nothing behind: the balance row and the run are
-- written before the statement that fails, and both must be gone afterwards.
do $$
declare
    raised   boolean := false;
    leftover int;
begin
    begin
        perform public.ingest_telemetry_batch(jsonb_build_object(
            'balance_versions', jsonb_build_array(
                jsonb_build_object('balance_hash', 'bal_rollback', 'game_version', '0.1')),
            'run_skeletons', '[]'::jsonb,
            'run_starts', jsonb_build_array(jsonb_build_object(
                'run_id', '00000000-0000-4000-8000-0000000000e9', 'balance_hash', 'bal_rollback')),
            'run_ends', '[]'::jsonb, 'turn_starts', '[]'::jsonb, 'decisions', '[]'::jsonb,
            -- No run with this id was created in this call, so the foreign key rejects it.
            'turn_ends', jsonb_build_array(jsonb_build_object(
                'run_id', '00000000-0000-4000-8000-0000000000e8', 'turn_number', 1, 'damage_dealt', 1))
        ));
    exception when foreign_key_violation then
        raised := true;
    end;

    if not raised then
        raise exception '009: a turn whose run is missing must fail its foreign key';
    end if;

    select count(*) into leftover from telemetry_runs
     where run_id in ('00000000-0000-4000-8000-0000000000e8', '00000000-0000-4000-8000-0000000000e9');
    if leftover <> 0 then
        raise exception '009: a failed batch must roll back the run it wrote first (% row(s) left)', leftover;
    end if;

    select count(*) into leftover from balance_versions where balance_hash = 'bal_rollback';
    if leftover <> 0 then
        raise exception '009: a failed batch must roll back the balance row it wrote first';
    end if;
end $$;

-- ===========================================================================
-- 7. The retention sweep bounds the store (011).
--
-- The whole point of the function is what it *removes*, and a diff cannot show that a
-- predicate matches the rows it should. The fixture is one row per reason to keep or drop:
--
--   recent  clean, arrived now                     -> survives every tier
--   old     clean, 40 days ago                     -> survives, raw context compacted
--   debug   a developer build, 40 days ago         -> noise, dropped at 14 days
--   tainted a tester tool touched it, 40 days ago  -> noise, dropped at 14 days
--   orphan  a parent with neither half sealed      -> noise, dropped at 14 days
--   ancient clean, 400 days ago                    -> aged out at 180 days
--
-- The dry run runs first: it must report the same counts and change nothing, because that
-- is the call a scheduler makes before it commits.
-- ===========================================================================
truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;

insert into balance_versions (balance_hash, game_version, first_seen_at)
values ('bal_keep', '0.1', now() - interval '400 days'),
       ('bal_orphan', '0.1', now() - interval '400 days');

insert into telemetry_runs (
    run_id, balance_hash, game_version, is_debug_build, was_debug_tainted, abandoned,
    victory, run_seed, started_at, received_at, start_received_at, end_received_at
) values
    ('00000000-0000-4000-8000-000000000071', 'bal_keep', '0.1', false, false, false,
     true, 701, now() - interval '1 hour', now(), now(), now()),
    ('00000000-0000-4000-8000-000000000072', null, '0.1', false, false, false,
     true, 702, now() - interval '40 days', now() - interval '40 days',
     now() - interval '40 days', now() - interval '40 days'),
    ('00000000-0000-4000-8000-000000000073', null, '0.1', true, false, false,
     true, 703, now() - interval '40 days', now() - interval '40 days',
     now() - interval '40 days', now() - interval '40 days'),
    ('00000000-0000-4000-8000-000000000074', null, '0.1', false, true, false,
     true, 704, now() - interval '40 days', now() - interval '40 days',
     now() - interval '40 days', now() - interval '40 days'),
    ('00000000-0000-4000-8000-000000000075', null, '0.1', false, false, false,
     null, null, null, now() - interval '40 days', null, null),
    ('00000000-0000-4000-8000-000000000076', null, '0.1', false, false, false,
     true, 706, now() - interval '400 days', now() - interval '400 days',
     now() - interval '400 days', now() - interval '400 days');

insert into telemetry_decisions (
    event_id, run_id, decision_type, skill_id, offered_options, immediate_outcome
) values
    ('10000000-0000-4000-8000-000000000071', '00000000-0000-4000-8000-000000000071',
     'play_card', 's_recent', '{"sub_prompts": []}', '{"damage": 3}'),
    ('10000000-0000-4000-8000-000000000072', '00000000-0000-4000-8000-000000000072',
     'play_card', 's_old', '{"sub_prompts": []}', '{"damage": 4}'),
    ('10000000-0000-4000-8000-000000000076', '00000000-0000-4000-8000-000000000076',
     'play_card', 's_ancient', '{"sub_prompts": []}', '{"damage": 5}');

insert into telemetry_turns (run_id, turn_number, intents_json, hand_start_json) values
    ('00000000-0000-4000-8000-000000000071', 1, '[]', '[]'),
    ('00000000-0000-4000-8000-000000000072', 1, '[]', '[]'),
    ('00000000-0000-4000-8000-000000000076', 1, '[]', '[]');

insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
values ('011-bucket', now() - interval '2 days', 5, 50);

do $$
declare
    report   jsonb;
    kept     int;
    verbose_decisions int;
    buckets  int;
    balances int;
begin
    -- The dry run: the counts a scheduler would log, with nothing actually changed.
    report := public.prune_telemetry_data(14, 30, 180, 1000, true);
    if (report ->> 'noise_runs')::int <> 3 then
        raise exception '011 dry run: 3 runs are debris (debug, tainted, orphan), got %', report ->> 'noise_runs';
    end if;
    if (report ->> 'compacted_decisions')::int <> 2
       or (report ->> 'compacted_turns')::int <> 2 then
        raise exception '011 dry run: the two old runs'' context should be compacted, got %', report;
    end if;
    if (report ->> 'expired_runs')::int <> 1 then
        raise exception '011 dry run: 1 run is past 180 days, got %', report ->> 'expired_runs';
    end if;
    if (report ->> 'orphan_balance_versions')::int <> 1
       or (report ->> 'rate_limit_buckets')::int <> 1 then
        raise exception '011 dry run: housekeeping counts wrong, got %', report;
    end if;

    select count(*) into kept from telemetry_runs;
    if kept <> 6 then
        raise exception '011: a dry run must not delete anything, got % runs left', kept;
    end if;
    select count(*) into verbose_decisions from telemetry_decisions where offered_options is not null;
    if verbose_decisions <> 3 then
        raise exception '011: a dry run must not compact anything, got % verbose decisions', verbose_decisions;
    end if;
    select count(*) into buckets from telemetry_rate_limits where bucket_key = '011-bucket';
    if buckets <> 1 then
        raise exception '011: a dry run must not delete rate-limit buckets';
    end if;
    select count(*) into balances from balance_versions where balance_hash = 'bal_orphan';
    if balances <> 1 then
        raise exception '011: a dry run must not delete balance fingerprints';
    end if;
end $$;

-- The real run: the same windows, now committed.
do $$
declare
    report jsonb;
    kept   int;
begin
    report := public.prune_telemetry_data(14, 30, 180, 1000, false);
    if (report ->> 'noise_runs')::int <> 3
       or (report ->> 'expired_runs')::int <> 1
       or (report ->> 'orphan_balance_versions')::int <> 1
       or (report ->> 'rate_limit_buckets')::int <> 1 then
        raise exception '011: the committed run reported the wrong counts, got %', report;
    end if;

    -- Only the recent and the old clean run survive; the debris and the ancient one are gone.
    select count(*) into kept from telemetry_runs;
    if kept <> 2 then
        raise exception '011: only the recent and the old clean run survive, got %', kept;
    end if;
    if not exists (select 1 from telemetry_runs where run_id = '00000000-0000-4000-8000-000000000071')
       or not exists (select 1 from telemetry_runs where run_id = '00000000-0000-4000-8000-000000000072') then
        raise exception '011: a clean run was dropped by the wrong tier';
    end if;
    if exists (select 1 from telemetry_runs where run_id in (
            '00000000-0000-4000-8000-000000000073',
            '00000000-0000-4000-8000-000000000074',
            '00000000-0000-4000-8000-000000000075',
            '00000000-0000-4000-8000-000000000076')) then
        raise exception '011: the noise or the aged-out run was not pruned';
    end if;

    -- The old run keeps its promoted scalar columns but loses the verbose JSONB; the
    -- recent run keeps everything.
    if (select offered_options from telemetry_decisions
         where event_id = '10000000-0000-4000-8000-000000000072') is not null then
        raise exception '011: an old run''s verbose context should be compacted away';
    end if;
    if (select immediate_outcome from telemetry_decisions
         where event_id = '10000000-0000-4000-8000-000000000072') is not null then
        raise exception '011: an old run''s outcome should be compacted away';
    end if;
    if (select skill_id from telemetry_decisions
         where event_id = '10000000-0000-4000-8000-000000000072') is distinct from 's_old' then
        raise exception '011: compaction must keep the promoted scalar columns';
    end if;
    if (select offered_options from telemetry_decisions
         where event_id = '10000000-0000-4000-8000-000000000071') is null then
        raise exception '011: a recent run''s context must not be touched';
    end if;

    -- The aged-out run took its turns and decisions with it (cascade).
    if exists (select 1 from telemetry_decisions
                where event_id = '10000000-0000-4000-8000-000000000076') then
        raise exception '011: an aged-out run must cascade to its decisions';
    end if;
    if exists (select 1 from telemetry_turns
                where run_id = '00000000-0000-4000-8000-000000000076') then
        raise exception '011: an aged-out run must cascade to its turns';
    end if;

    if exists (select 1 from balance_versions where balance_hash = 'bal_orphan') then
        raise exception '011: an unreferenced balance fingerprint should be dropped';
    end if;
    if not exists (select 1 from balance_versions where balance_hash = 'bal_keep') then
        raise exception '011: a referenced balance fingerprint must be kept';
    end if;
    if exists (select 1 from telemetry_rate_limits where bucket_key = '011-bucket') then
        raise exception '011: an expired rate-limit bucket should be dropped';
    end if;
end $$;

-- ===========================================================================
-- 8. The retention sweep is scheduled, not merely documented (013).
--
-- A prune nobody runs does not bound the store, and the runbook used to tell a maintainer
-- to create the job by hand - a step that leaves no trace in the repository, so "is
-- retention actually running?" had no answer a reviewer could check. 013 makes the job part
-- of the chain, and this section asserts the job really exists. 016 supersedes 013's daily
-- interval with an hourly one, so what is asserted here is the schedule in force after the whole
-- chain has been applied - the schedule the store is actually swept on.
--
-- pg_cron is a Supabase-managed extension, so a plain PostgreSQL (this test) has neither the
-- extension nor the `cron` schema, and 013 is a deliberate no-op there. The assertion is
-- therefore conditional, exactly like the `security_invoker` check in 1b: it holds the
-- migration to its promise wherever the promise can be kept, and says out loud where it
-- cannot rather than passing as though it had checked.
-- ===========================================================================
do $$
declare
    scheduled text;
begin
    if not exists (select 1 from pg_extension where extname = 'pg_cron') then
        raise notice 'pg_cron is not installed: 013 has nothing to schedule here (expected on a plain PostgreSQL)';
        return;
    end if;

    select schedule into scheduled from cron.job where jobname = 'telemetry-retention';
    if scheduled is null then
        raise exception '013 did not schedule the telemetry-retention job';
    end if;
    if scheduled <> '0 * * * *' then
        raise exception '013/016: telemetry-retention must run hourly, got %', scheduled;
    end if;
end $$;

-- ===========================================================================
-- 9. One player's data can be erased on request, and only that player's (014).
--
-- The erase looks like one statement and is really three: turns and decisions reach their run
-- through `on delete cascade`, so a purge that forgot them would leave a player's decisions
-- behind while reporting success - and a decision row is the most identifying thing in the
-- store (the full offered set, the board before it, the outcome). This section executes the
-- purge and asserts what actually left.
--
--   f1  two runs, each with a turn and a decision  -> erased
--   f2  one run, with a turn and a decision        -> must survive untouched
--
-- `bal_purge` is shared by both players, so it must survive: a balance fingerprint is a hash of
-- the shipped JSON files and names nobody.
-- ===========================================================================
truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;

insert into balance_versions (balance_hash, game_version) values ('bal_purge', '0.1');

insert into telemetry_runs (run_id, player_anon_id, balance_hash, game_version, victory, run_seed)
values
    ('00000000-0000-4000-8000-000000000081', '00000000-0000-4000-8000-0000000000f1',
     'bal_purge', '0.1', true,  801),
    ('00000000-0000-4000-8000-000000000082', '00000000-0000-4000-8000-0000000000f1',
     'bal_purge', '0.1', false, 802),
    ('00000000-0000-4000-8000-000000000083', '00000000-0000-4000-8000-0000000000f2',
     'bal_purge', '0.1', true,  803);

insert into telemetry_turns (run_id, turn_number) values
    ('00000000-0000-4000-8000-000000000081', 1),
    ('00000000-0000-4000-8000-000000000082', 1),
    ('00000000-0000-4000-8000-000000000083', 1);

insert into telemetry_decisions (event_id, run_id, decision_type, skill_id) values
    ('10000000-0000-4000-8000-000000000081', '00000000-0000-4000-8000-000000000081',
     'play_card', 's_erase'),
    ('10000000-0000-4000-8000-000000000082', '00000000-0000-4000-8000-000000000082',
     'play_card', 's_erase'),
    ('10000000-0000-4000-8000-000000000083', '00000000-0000-4000-8000-000000000083',
     'play_card', 's_keep');

-- A dry run reports what would go and changes nothing - the call an operator makes first,
-- because an erasure cannot be undone.
do $$
declare
    report jsonb;
    kept   int;
begin
    report := public.purge_player_data('00000000-0000-4000-8000-0000000000f1', true);

    if (report ->> 'runs')::int <> 2
       or (report ->> 'turns')::int <> 2
       or (report ->> 'decisions')::int <> 2 then
        raise exception '014 dry run: f1 has 2 runs / 2 turns / 2 decisions, got %', report;
    end if;
    if (report ->> 'dry_run')::boolean is not true then
        raise exception '014 dry run: the report must say it was a dry run, got %', report;
    end if;

    select count(*) into kept from telemetry_runs;
    if kept <> 3 then
        raise exception '014: a dry run must not delete anything, got % runs left', kept;
    end if;
    select count(*) into kept from telemetry_decisions;
    if kept <> 3 then
        raise exception '014: a dry run must not delete decisions, got % left', kept;
    end if;
end $$;

-- A null is a caller bug: it must fail loudly rather than silently erase nothing (or, worse,
-- everything), and it must touch nothing on the way out.
do $$
declare
    refused boolean := false;
    kept    int;
begin
    begin
        perform public.purge_player_data(null, false);
    exception
        when others then
            refused := true;
    end;

    if not refused then
        raise exception '014: a null player id must be refused, not treated as "erase nothing"';
    end if;

    select count(*) into kept from telemetry_runs;
    if kept <> 3 then
        raise exception '014: a refused purge must not have deleted anything, got % runs', kept;
    end if;
end $$;

-- An unknown player is a normal answer, not an error: the request is already satisfied.
do $$
declare
    report jsonb;
begin
    report := public.purge_player_data('00000000-0000-4000-8000-0000000000ff', false);
    if (report ->> 'runs')::int <> 0
       or (report ->> 'turns')::int <> 0
       or (report ->> 'decisions')::int <> 0 then
        raise exception '014: an unknown player must report zeroes, got %', report;
    end if;
end $$;

-- The real erasure.
do $$
declare
    report jsonb;
    kept   int;
begin
    report := public.purge_player_data('00000000-0000-4000-8000-0000000000f1', false);
    if (report ->> 'runs')::int <> 2
       or (report ->> 'turns')::int <> 2
       or (report ->> 'decisions')::int <> 2 then
        raise exception '014: the erasure should report 2 runs / 2 turns / 2 decisions, got %', report;
    end if;

    if exists (select 1 from telemetry_runs where player_anon_id = '00000000-0000-4000-8000-0000000000f1') then
        raise exception '014: the erased player still has a run row';
    end if;

    -- The cascade: the assertion a diff cannot make. One decision left behind is the erasure
    -- failing quietly, because a decision row is the most identifying thing in the store.
    if exists (select 1 from telemetry_turns where run_id in (
            '00000000-0000-4000-8000-000000000081',
            '00000000-0000-4000-8000-000000000082')) then
        raise exception '014: an erased run must take its turns with it (cascade)';
    end if;
    if exists (select 1 from telemetry_decisions where event_id in (
            '10000000-0000-4000-8000-000000000081',
            '10000000-0000-4000-8000-000000000082')) then
        raise exception '014: an erased run must take its decisions with it (cascade)';
    end if;

    -- The other player is untouched, down to their turn and decision.
    if not exists (select 1 from telemetry_runs
                    where run_id = '00000000-0000-4000-8000-000000000083') then
        raise exception '014: erasing one player must not touch another''s run';
    end if;
    if not exists (select 1 from telemetry_turns
                    where run_id = '00000000-0000-4000-8000-000000000083') then
        raise exception '014: erasing one player must not touch another''s turn';
    end if;
    if not exists (select 1 from telemetry_decisions
                    where event_id = '10000000-0000-4000-8000-000000000083') then
        raise exception '014: erasing one player must not touch another''s decision';
    end if;

    -- A balance fingerprint is a hash of the shipped JSON, shared by every player on the patch,
    -- so it names nobody and must outlive the erasure.
    if not exists (select 1 from balance_versions where balance_hash = 'bal_purge') then
        raise exception '014: a balance fingerprint is not personal data and must be kept';
    end if;

    -- Only f2 survives the erasure.
    select count(*) into kept from telemetry_runs;
    if kept <> 1 then
        raise exception '014: only the other player''s run should survive, got %', kept;
    end if;
end $$;

-- Erasing twice is a no-op, not an error: a retried request is not a failure.
do $$
declare
    report jsonb;
begin
    report := public.purge_player_data('00000000-0000-4000-8000-0000000000f1', false);
    if (report ->> 'runs')::int <> 0 then
        raise exception '014: a second erasure must be a no-op, got %', report;
    end if;
end $$;

-- ===========================================================================
-- 10. The health checks answer "is anything wrong?", and answer it correctly (015).
--
-- 012's views and the runbook's playbooks both assume a human decides when to look, which is
-- the one part of monitoring a runbook cannot do - and every failure this store has is silent.
-- 015 turns the views' numbers into verdicts, so the point of this section is to prove the
-- thresholds are live rather than decoration: each check is made to fire on a crafted window,
-- and then silenced by widening its own threshold.
-- ===========================================================================
truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;

-- A store that has never had traffic must not page anyone: both windows are empty, so a fresh
-- deploy is quiet rather than critical.
do $$
declare
    sev text;
begin
    select severity into sev from public.check_telemetry_health() where check_name = 'ingest_stalled';
    if sev <> 'ok' then
        raise exception '015: an empty store must not report a stalled ingest, got %', sev;
    end if;
end $$;

-- Two runs thirty hours ago and nothing since: the signature of a pipeline that broke, not of a
-- game nobody played.
insert into telemetry_runs (run_id, game_version, victory, run_seed, started_at, received_at)
values
    ('00000000-0000-4000-8000-000000000091', '0.1', true, 901,
     now() - interval '30 hours', now() - interval '30 hours'),
    ('00000000-0000-4000-8000-000000000092', '0.1', true, 902,
     now() - interval '29 hours', now() - interval '29 hours');

do $$
declare
    sev        text;
    v_observed text;
begin
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'ingest_stalled';
    if sev <> 'critical' then
        raise exception '015: 0 runs now after 2 in the previous window is a stalled ingest, got %', sev;
    end if;
    if v_observed not like '%0 run(s)%' then
        raise exception '015: the stalled check should report the empty window, got %', v_observed;
    end if;
end $$;

-- An outage that lasts longer than one window must stay critical. 015 compared the window with
-- the one before it, so after `p_window_hours` both were empty and the check flipped back to
-- `ok` - the longer the outage ran, the quieter it got, which is the one direction a health
-- check must never move (023).
delete from telemetry_runs;
insert into telemetry_runs (run_id, game_version, victory, run_seed, started_at, received_at)
values ('00000000-0000-4000-8000-0000000000b1', '0.1', true, 1001,
        now() - interval '50 hours', now() - interval '50 hours');

do $$
declare
    sev text;
begin
    select severity into sev from public.check_telemetry_health() where check_name = 'ingest_stalled';
    if sev <> 'critical' then
        raise exception '023: a 50-hour outage must stay critical, got %', sev;
    end if;
end $$;

-- The 50-hour outage above is still the fixture: 029 lets the *expectation* of traffic be turned
-- off, which is a different question from whether the pipeline works - a project still in
-- development has no players, so an empty window there measures the calendar. Off, the same
-- store that is critical by default reports `ok`, says the window is paused, and still names the
-- last arrival so the pause is visible rather than silent. The default is asserted first,
-- because that is the posture a launched game needs and the one nothing has to remember to set.
do $$
declare
    sev        text;
    v_observed text;
    v_advice   text;
begin
    select severity into sev from public.check_telemetry_health() where check_name = 'ingest_stalled';
    if sev <> 'critical' then
        raise exception '029: the default must still expect traffic, got %', sev;
    end if;

    select severity into sev
      from public.check_telemetry_health(p_expect_traffic => true)
     where check_name = 'ingest_stalled';
    if sev <> 'critical' then
        raise exception '029: an explicit true must judge exactly as the default does, got %', sev;
    end if;

    select severity, observed, advice into sev, v_observed, v_advice
      from public.check_telemetry_health(p_expect_traffic => false)
     where check_name = 'ingest_stalled';
    if sev <> 'ok' then
        raise exception '029: a quiet pre-launch store must not report a stalled ingest, got %', sev;
    end if;
    if v_observed not like '%no traffic expected%' then
        raise exception '029: the paused window must say it is paused, got %', v_observed;
    end if;
    if v_observed not like '%arrived %' then
        raise exception '029: the paused window must still report the last arrival, got %', v_observed;
    end if;
    if v_advice not like '%probe%' then
        raise exception '029: the paused window must name what covers the pipeline instead, got %', v_advice;
    end if;

    -- A store that never received a run is quiet either way: the expectation only decides whether
    -- an *empty* window after traffic is an outage or the calendar.
    delete from telemetry_runs;
    select severity into sev
      from public.check_telemetry_health(p_expect_traffic => false)
     where check_name = 'ingest_stalled';
    if sev <> 'ok' then
        raise exception '029: an empty store must stay quiet with the expectation off, got %', sev;
    end if;
end $$;
delete from telemetry_runs;

-- A run that arrives now ends the stall - and, started three days ago, trips the clock check.
insert into telemetry_runs (run_id, game_version, victory, run_seed, started_at, received_at)
values ('00000000-0000-4000-8000-000000000093', '0.1', true, 903,
        now() - interval '3 days', now());
do $$
declare
    sev text;
begin
    select severity into sev from public.check_telemetry_health() where check_name = 'ingest_stalled';
    if sev <> 'ok' then
        raise exception '015: one run in the window is not a stalled ingest, got %', sev;
    end if;

    select severity into sev from public.check_telemetry_health() where check_name = 'clock_skew';
    if sev <> 'warning' then
        raise exception '015: a run three days off the server clock is a skew warning, got %', sev;
    end if;

    -- The threshold is a parameter, not a constant: widening it past the skew must silence it.
    select severity into sev
      from public.check_telemetry_health(p_clock_skew_secs => 86400 * 30)
     where check_name = 'clock_skew';
    if sev <> 'ok' then
        raise exception '015: widening the skew threshold must silence the check, got %', sev;
    end if;
end $$;

-- Three more runs in the window, two of them developer builds: half the window is debris, the
-- signature of a build pipeline that shipped the wrong binary.
insert into telemetry_runs (run_id, game_version, victory, run_seed, is_debug_build, received_at)
values
    ('00000000-0000-4000-8000-000000000094', '0.1', true, 904, true,  now()),
    ('00000000-0000-4000-8000-000000000095', '0.1', true, 905, true,  now()),
    ('00000000-0000-4000-8000-000000000096', '0.1', true, 906, false, now());

do $$
declare
    sev text;
begin
    -- Four runs in the window, two of them debug: 50%, over the 25% default.
    select severity into sev from public.check_telemetry_health() where check_name = 'debug_share';
    if sev <> 'warning' then
        raise exception '015: half the window being developer builds is a warning, got %', sev;
    end if;

    select severity into sev
      from public.check_telemetry_health(p_debug_share_pct => 90) where check_name = 'debug_share';
    if sev <> 'ok' then
        raise exception '015: raising the debug share threshold must silence the check, got %', sev;
    end if;
end $$;

-- The byte threshold is a parameter too, so a threshold of 0 proves the check reads real sizes
-- rather than reporting a constant.
do $$
declare
    sev text;
begin
    select severity into sev from public.check_telemetry_health() where check_name = 'storage_growth';
    if sev <> 'ok' then
        raise exception '015: a freshly migrated store must not trip the storage check, got %', sev;
    end if;

    select severity into sev
      from public.check_telemetry_health(p_storage_bytes => 0) where check_name = 'storage_growth';
    if sev <> 'warning' then
        raise exception '015: a threshold of 0 bytes must trip the storage check, got %', sev;
    end if;
end $$;

-- retention_scheduled is the one check that cannot fire here: a plain PostgreSQL has no pg_cron,
-- and the check says so rather than pretending retention is scheduled. Where pg_cron *is*
-- installed, 013 creates the job and this is quiet for the same reason - which is the whole point
-- of the check, because that is the deploy step a migration cannot force.
do $$
declare
    sev        text;
    v_observed text;
begin
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_scheduled';
    if sev <> 'ok' then
        raise exception '015: retention_scheduled must be quiet here, got % (%)', sev, v_observed;
    end if;
    if v_observed is null or v_observed = '' then
        raise exception '015: a quiet check must still say what it saw';
    end if;
end $$;

-- The shape of the report is part of the contract: eight named checks, a severity a caller can
-- branch on, and a threshold + advice on every row - an alert that fires without saying what to
-- do about it is half an alert.
do $$
declare
    names text;
    bad   text;
begin
    select string_agg(check_name, ',' order by check_name) into names
      from public.check_telemetry_health();
    if names is distinct from 'clock_skew,debug_share,ingest_stalled,rate_limit_pressure,retention_backlog,retention_ran,retention_scheduled,storage_growth' then
        raise exception '015/016/019/020: the report should carry the eight named checks, got %', coalesce(names, '(nothing)');
    end if;

    select string_agg(distinct severity, ',') into bad
      from public.check_telemetry_health() where severity not in ('ok', 'warning', 'critical');
    if bad is not null then
        raise exception '015: an unknown severity was reported: %', bad;
    end if;

    select string_agg(check_name, ',') into bad
      from public.check_telemetry_health()
     where observed is null or threshold is null or advice is null;
    if bad is not null then
        raise exception '015: a check reported no observed/threshold/advice: %', bad;
    end if;
end $$;

-- ===========================================================================
-- 11. The retention sweep keeps up, and the health check notices when it does not (016).
--
-- Two failures 011-015 could not see: a prune whose per-call bound is smaller than the daily
-- arrival rate (the store grows while every check stays green), and a scheduled job that is
-- *failing* rather than missing. 016 reschedules the job hourly, adds the partial indexes the
-- compaction scans need, and adds the `retention_ran` check.
-- ===========================================================================
do $$
declare
    def text;
begin
    -- The compaction scans select the rows that still carry their verbose JSONB, so the indexes
    -- are part of what 016 promises rather than an optional optimisation.
    foreach def in array array['telemetry_decisions_verbose_idx', 'telemetry_turns_verbose_idx'] loop
        if to_regclass('public.' || def) is null then
            raise exception '016 did not create %', def;
        end if;
        -- A *partial* index: a plain one over every row would not be the bounded scan the schema
        -- documents, and it would not shrink as the compaction proceeds.
        if not exists (
            select 1 from pg_index i
              join pg_class c on c.oid = i.indexrelid
             where c.relname = def and i.indpred is not null
        ) then
            raise exception '016: % must be a partial index (it has no predicate)', def;
        end if;
    end loop;
end $$;

-- The new check reports on every call, whether or not it can see a run: a check that only speaks
-- when it is angry cannot be told apart from one that stopped running. On a plain PostgreSQL
-- there is no `cron.job_run_details`, so this asserts the quiet, honest branch.
do $$
declare
    sev        text;
    v_observed text;
begin
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_ran';
    if sev is null then
        raise exception '016: check_telemetry_health must report a retention_ran check';
    end if;
    if sev <> 'ok' then
        raise exception '016: retention_ran must be quiet where no run is recorded, got %', sev;
    end if;
    if v_observed is null or v_observed = '' then
        raise exception '016: a quiet check must still say what it saw';
    end if;
end $$;

-- The health function still runs as the caller and is still not executable by PUBLIC after the
-- `create or replace` that added the check. Replacing a function keeps its ACL, so this is the
-- assertion that would catch a future signature change quietly handing out a fresh default.
-- 019 *did* change the signature (a storage critical tier needs a fifth argument, and arity is
-- how PostgreSQL resolves the call), so the block below moved with it - and 019 re-states the
-- revoke/grant for exactly that reason. 020 moved it again (a retention backlog and a
-- rate-limit pressure check need three more), 023 for its breaker/event verdicts and staleness
-- bounds, 025 for the breaker's event ceiling and 029 for the traffic expectation - each with
-- the same re-statement.
do $$
declare
    fn             oid := to_regprocedure('public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean)');
    public_execute int;
begin
    if fn is null then
        raise exception '029 left no public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean)';
    end if;
    if (select prosecdef from pg_proc where oid = fn) then
        raise exception '016: check_telemetry_health must still run with the caller privileges';
    end if;
    select count(*) into public_execute
      from pg_proc p
      cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
     where p.oid = fn
       and acl.grantee = 0
       and acl.privilege_type = 'EXECUTE';
    if public_execute > 0 then
        raise exception '016: PUBLIC must not hold EXECUTE on check_telemetry_health';
    end if;
end $$;

-- The branch of `retention_ran` that fires *critical*, and the four that must not.
--
-- The block above only reaches the quiet branch, because `cron.job_run_details` does not exist
-- here: `pg_cron` is absent locally and in CI alike (CI installs `postgresql-contrib`, which does
-- not ship it), so 013/016 schedule nothing and the join that decides `retention_ran` - the one
-- line that notices a failing prune - would go unexecuted everywhere this suite runs. The two
-- relations are therefore stubbed below. `retention_ran` reads them only through
-- `to_regclass('cron.job_run_details')` and a schema-qualified join, so a stub carrying the
-- columns it names is exactly what the real extension presents to it.
--
-- What the stub cannot do is fake a *schedule*: `retention_scheduled` keys on `pg_extension`, not
-- on `cron.job`, and that is asserted below rather than assumed. The stub is also dropped again at
-- the end, which is what proves the `to_regclass` guard is live rather than decoration.
--
-- The steps run in strictly increasing time and are appended one at a time, so each step's "most
-- recent run" is unambiguous:
--
--   A  scheduled, never run            -> quiet, and still says what it saw
--   B  a failure superseded by success -> quiet (only the *latest* run decides)
--   C  the latest run failed           -> critical, with advice pointing at the run details
--   D  the latest run is still running -> quiet (an in-flight sweep is not a failure)
--   E  a different job failed, later   -> quiet (the join on jobname is what separates them)
--   F  the stub is dropped             -> back to the honest no-run-details branch
do $$
declare
    sev        text;
    v_observed text;
    v_advice   text;
begin
    -- A real `pg_cron` (a Supabase stack, say) already has both relations and the migrations
    -- scheduled a real job against them, so this scenario has nothing to add and must not collide
    -- with them. Skip rather than fail: the point is coverage, not a second opinion.
    if to_regclass('cron.job_run_details') is not null then
        raise notice 'cron.job_run_details already exists: the 016 run-outcome scenario is skipped (pg_cron is installed, so 013/016 scheduled a real job)';
        return;
    end if;

    create schema cron;
    create table cron.job (
        jobid    bigint primary key,
        jobname  text,
        schedule text
    );
    create table cron.job_run_details (
        jobid          bigint,
        status         text,
        start_time     timestamptz,
        return_message text
    );
    insert into cron.job (jobid, jobname, schedule) values (1, 'telemetry-retention', '0 * * * *');

    -- A. Scheduled but not yet due. There is nothing to judge, so this must be quiet - and it must
    --    still report something, because a check that only speaks when it is angry cannot be told
    --    apart from one that stopped running.
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_ran';
    if sev <> 'ok' or v_observed not like '%has not run yet%' then
        raise exception '016: a job that has not run yet must be quiet and say so, got % / %',
            sev, v_observed;
    end if;

    -- The stub must not be able to fake a schedule: retention_scheduled reads pg_extension, so it
    -- still reports the honest "pg_cron is not installed" while cron.job exists.
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_scheduled';
    if sev <> 'ok' or v_observed not like '%pg_cron is not installed%' then
        raise exception '016: a stubbed cron.job must not fake a schedule, got % / %', sev, v_observed;
    end if;

    -- B. A failure a later success superseded. This is the regression guard for the ordering: a
    --    rewrite as `exists (select 1 ... where status = 'failed')` would latch critical on one bad
    --    night and never clear, so the *latest* run is what decides.
    insert into cron.job_run_details (jobid, status, start_time, return_message) values
        (1, 'failed',    now() - interval '2 hours', 'permission denied for table telemetry_decisions'),
        (1, 'succeeded', now() - interval '1 hour',  null);

    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_ran';
    if sev <> 'ok' or v_observed not like '%succeeded%' then
        raise exception '016: a failure a later success superseded is not a live failure, got % / %',
            sev, v_observed;
    end if;

    -- C. The latest run failed: the store is growing while the schedule looks perfect. This is the
    --    check's whole reason to exist, and the advice has to say where the message is.
    insert into cron.job_run_details (jobid, status, start_time, return_message)
    values (1, 'failed', now() - interval '10 minutes', 'deadlock detected');

    select severity, advice into sev, v_advice
      from public.check_telemetry_health() where check_name = 'retention_ran';
    if sev <> 'critical' then
        raise exception '016: a failing prune must be critical, got %', sev;
    end if;
    if v_advice not like '%cron.job_run_details%' then
        raise exception '016: the failure advice must say where to look, got %', v_advice;
    end if;

    -- D. A run still in progress. pg_cron records 'running' while the job executes, so a health
    --    check polled at the wrong minute would otherwise page on every scheduled sweep.
    insert into cron.job_run_details (jobid, status, start_time, return_message)
    values (1, 'running', now() - interval '1 minute', null);

    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_ran';
    if sev <> 'ok' or v_observed not like '%run is running%' then
        raise exception '016: a sweep that is still running is not a failure, got % / %',
            sev, v_observed;
    end if;

    -- E. Somebody else's job failed, more recently than retention's own last run. The join on
    --    `jobname` is the only thing keeping the two apart, and a check that blamed retention for
    --    another job's error would send an operator to the wrong playbook.
    insert into cron.job (jobid, jobname, schedule) values (2, 'some-other-job', '* * * * *');
    insert into cron.job_run_details (jobid, status, start_time, return_message)
    values (2, 'failed', now(), 'x');

    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_ran';
    if sev <> 'ok' or v_observed not like '%run is running%' then
        raise exception '016: another job''s failure must not be attributed to retention, got % / %',
            sev, v_observed;
    end if;

    -- F. With the stub gone the check is back on the branch a plain PostgreSQL takes: it says there
    --    is no run to read rather than erroring on a missing relation.
    drop schema cron cascade;

    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_ran';
    if sev <> 'ok' or v_observed not like '%no cron.job_run_details%' then
        raise exception '016: without cron.job_run_details the check must say so, got % / %',
            sev, v_observed;
    end if;
end $$;

-- ===========================================================================
-- 12. The API roles are actually held out, and the ingest role is actually let in (008-022).
--
-- Every migration from 008 onward states its privilege boundary behind
-- `if exists (select 1 from pg_roles where rolname = ...)`. That guard is what lets one chain
-- apply to both a hosted Supabase project and a plain PostgreSQL - and it is also why 018 had
-- to be written at all: on a project where `service_role` held nothing on the 001 tables,
-- `ingest_telemetry_batch` (security invoker) failed every batch with
-- `42501 permission denied for table balance_versions`, while this file stayed green because
-- there was no `service_role` here to grant to or to check.
--
-- `Server/supabase/tests/supabase_roles.sql` creates the three roles *before* the migration
-- chain runs, so these assertions execute in CI and in Tools/preflight.ps1. Where the roles
-- genuinely do not exist (a bare local PostgreSQL where somebody applied the chain by hand)
-- the block says so instead of passing quietly: an assertion that is skipped and reads as
-- green is exactly the failure this section exists to prevent.
-- ===========================================================================
do $$
declare
    tbl            text;
    priv           text;
    view_name      text;
    sig            text;
    fn             oid;
    public_execute int;
begin
    if not exists (select 1 from pg_roles where rolname = 'anon')
        or not exists (select 1 from pg_roles where rolname = 'authenticated')
        or not exists (select 1 from pg_roles where rolname = 'service_role') then
        raise notice 'SKIPPED section 12: this server is missing anon / authenticated / service_role, so the privilege boundary was not asserted. Apply Server/supabase/tests/supabase_roles.sql before the migrations to check it.';
        return;
    end if;

    -- a. Nothing on the ingest path is reachable with the shipped anon key, in either API role.
    --    A grant here would be a public read of every player's decisions over PostgREST.
    foreach tbl in array array[
        'balance_versions', 'telemetry_runs', 'telemetry_turns', 'telemetry_decisions',
        'telemetry_rate_limits'
    ] loop
        foreach priv in array array[
            'SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER'
        ] loop
            if has_table_privilege('anon', 'public.' || tbl, priv) then
                raise exception 'the anon key must not hold % on public.%', priv, tbl;
            end if;
            if has_table_privilege('authenticated', 'public.' || tbl, priv) then
                raise exception 'authenticated must not hold % on public.%', priv, tbl;
            end if;
        end loop;
    end loop;

    -- b. No analytics or ops view is readable with the anon key. 008/012 revoke SELECT from the
    --    API roles *and* run each view security_invoker, so the RLS on the base tables applies
    --    through it - the pair matters, and 008 exists because a view otherwise runs as its
    --    owner and bypasses RLS entirely.
    foreach view_name in array array[
        'v_skill_pick_rates', 'v_ultimate_rates', 'v_card_rates', 'v_chose_instead',
        'v_win_loss_presence', 'v_run_overview', 'v_situational_matchup',
        'v_enemy_strategy', 'v_target_priority', 'v_roster_coverage',
        'v_wasted_resources', 'v_cohort_pick_rates', 'v_defeat_causes',
        'v_replayable_runs', 'v_flag_cohorts',
        'v_ops_ingest_daily', 'v_ops_versions', 'v_ops_storage_footprint',
        'v_ops_rate_limit_pressure'
    ] loop
        if has_table_privilege('anon', 'public.' || view_name, 'SELECT') then
            raise exception 'the anon key must not be able to select public.%', view_name;
        end if;
        if has_table_privilege('authenticated', 'public.' || view_name, 'SELECT') then
            raise exception 'authenticated must not be able to select public.%', view_name;
        end if;
        -- A service-role dashboard reads them, and 018 grants that explicitly rather than
        -- leaning on a platform default it does not set.
        if not has_table_privilege('service_role', 'public.' || view_name, 'SELECT') then
            raise exception '018: service_role must hold SELECT on public.% (a dashboard reads it)', view_name;
        end if;
    end loop;


    -- c. Every write, counter and operations entry point: executable by service_role (the role
    --    the Edge Function connects as), and by nobody else. 018's missing grant is the one whose
    --    absence only ever showed up as a 42501 on the first real batch, so it is asserted here
    --    rather than trusted.
    foreach sig in array array[
        'public.ingest_telemetry_batch(jsonb)',
        'public.check_ingest_rate_limits(text, text, int, int, int, int, int, int)',
        'public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean)',
        'public.prune_telemetry_data(int, int, int, int, boolean)',
        'public.purge_player_data(uuid, boolean)'
    ] loop
        fn := to_regprocedure(sig);
        if fn is null then
            raise exception 'the migration chain left no %', sig;
        end if;

        if not has_function_privilege('service_role', sig, 'EXECUTE') then
            raise exception 'service_role must hold EXECUTE on %', sig;
        end if;
        if has_function_privilege('anon', sig, 'EXECUTE') then
            raise exception 'the anon key must not hold EXECUTE on %', sig;
        end if;
        if has_function_privilege('authenticated', sig, 'EXECUTE') then
            raise exception 'authenticated must not hold EXECUTE on %', sig;
        end if;

        -- An entry point that ran as its owner would bypass RLS *and* make the table grants
        -- above moot, so the security mode is part of the boundary rather than a detail.
        if (select prosecdef from pg_proc where oid = fn) then
            raise exception '% must run with the caller privileges, not the owner''s', sig;
        end if;

        -- Supabase grants EXECUTE to PUBLIC on a new function by default, and PostgREST
        -- publishes it under /rest/v1/rpc - so an explicit revoke is the only thing between an
        -- anon-key holder and a direct call that skips every bound in the Edge Function.
        select count(*) into public_execute
          from pg_proc p
          cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
         where p.oid = fn
           and acl.grantee = 0
           and acl.privilege_type = 'EXECUTE';
        if public_execute > 0 then
            raise exception 'PUBLIC must not hold EXECUTE on %', sig;
        end if;
    end loop;
end $$;

-- 019's storage tier: one row either way, and the verdict follows the threshold it is judged
-- against. The fixtures above are already gone by this point, so the only bytes here are the
-- schema's own relations - which is still more than the 1-byte thresholds used below.
do $$
declare
    sev        text;
    v_observed text;
begin
    select severity, observed into sev, v_observed
      from public.check_telemetry_health(p_storage_bytes => 1, p_storage_critical_bytes => 0)
     where check_name = 'storage_growth';
    if sev is null then
        raise exception '019: check_telemetry_health must report a storage_growth check';
    end if;
    if sev <> 'warning' then
        raise exception '019: a critical threshold of 0 must disable that tier and leave the warning, got %', sev;
    end if;
    if v_observed = '' then
        raise exception '019: a storage verdict must still say what it saw';
    end if;

    select severity into sev
      from public.check_telemetry_health(p_storage_bytes => 1, p_storage_critical_bytes => 1)
     where check_name = 'storage_growth';
    if sev <> 'critical' then
        raise exception '019: past the critical line storage_growth must say critical, got %', sev;
    end if;
end $$;

-- ===========================================================================
-- 13. Retention that is falling behind, and clients being throttled (020).
--
-- Both failures read as healthy to every check above. `retention_ran` proves each hourly sweep
-- finished, not that it kept up - a sweep that clears 1000 rows an hour while 1500 arrive
-- succeeds every hour and still grows the store. And a throttled client is a *dip* in ingest
-- volume, which `ingest_stalled` cannot see because it looks for zero. Each check is made to
-- fire on a crafted fixture and then silenced by widening its own threshold, the same way §10
-- proves 015's thresholds are live rather than decoration.
-- ===========================================================================
truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;
-- The counter table is UNLOGGED, is not part of the truncate above, and §1e left buckets sitting
-- at their caps in it - so it is cleared here, or the pressure check would be judged against
-- another section's fixtures.
truncate telemetry_rate_limits;

-- A store with nothing in it has no backlog and no buckets: both checks must be quiet, and both
-- must still say what they saw (a check that only speaks when it is angry cannot be told apart
-- from one that stopped running).
do $$
declare
    sev        text;
    v_observed text;
begin
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'retention_backlog';
    if sev <> 'ok' then
        raise exception '020: an empty store must not report a retention backlog, got %', sev;
    end if;
    if v_observed is null or v_observed = '' then
        raise exception '020: a quiet retention_backlog must still say what it saw';
    end if;

    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';
    if sev <> 'ok' then
        raise exception '020: an empty counter must not report rate-limit pressure, got %', sev;
    end if;
    if v_observed is null or v_observed = '' then
        raise exception '020: a quiet rate_limit_pressure must still say what it saw';
    end if;
end $$;

-- A run past the raw-context window (011's default of 60 days) that still carries its verbose
-- JSONB, plus a turn that does too: exactly the backlog 011's tier 2 exists to chew through.
insert into telemetry_runs (run_id, game_version, victory, run_seed, started_at, received_at)
values ('00000000-0000-4000-8000-0000000000c1', '0.1', true, 1101,
        now() - interval '70 days', now() - interval '70 days');

insert into telemetry_decisions (
    event_id, run_id, turn_number, decision_type, skill_id,
    offered_skills, chosen_payload, offered_options, immediate_outcome
) values
    ('10000000-0000-4000-8000-0000000000c1', '00000000-0000-4000-8000-0000000000c1', 1,
     'play_card', 's_old', '{s_old}', '{"applied": true}',
     '["s_old", "s_other"]', '{"applied": true}');

insert into telemetry_turns (run_id, turn_number, intents_json)
values ('00000000-0000-4000-8000-0000000000c1', 1, '[{"enemy_id": "normal_enemy"}]');

do $$
declare
    sev        text;
    v_observed text;
begin
    -- Two eligible rows against the 25000-row default: not a backlog, so quiet.
    select severity into sev
      from public.check_telemetry_health() where check_name = 'retention_backlog';
    if sev <> 'ok' then
        raise exception '020: two rows is not a retention backlog, got %', sev;
    end if;

    -- The same two rows against a 0-row limit fire, which is what proves the check reads real
    -- rows rather than reporting a constant.
    select severity, observed into sev, v_observed
      from public.check_telemetry_health(p_retention_backlog_rows => 0)
     where check_name = 'retention_backlog';
    if sev <> 'warning' then
        raise exception '020: a backlog over a 0-row limit must warn, got %', sev;
    end if;
    if v_observed not like '%verbose context%' then
        raise exception '020: the backlog verdict must say what it counted, got %', v_observed;
    end if;

    -- A run *inside* the raw-context window is not backlog: 011 only compacts runs past the
    -- window, so counting it would report work the sweep is not supposed to have done.
    select severity into sev
      from public.check_telemetry_health(p_raw_context_days => 365, p_retention_backlog_rows => 0)
     where check_name = 'retention_backlog';
    if sev <> 'ok' then
        raise exception '020: a run inside the raw-context window is not backlog, got %', sev;
    end if;

    -- A window of 0 turns that tier off in 011, so there is no backlog to keep up with.
    select severity into sev
      from public.check_telemetry_health(p_raw_context_days => 0, p_retention_backlog_rows => 0)
     where check_name = 'retention_backlog';
    if sev <> 'ok' then
        raise exception '020: a disabled raw-context tier has no backlog, got %', sev;
    end if;

    -- The decisions and the turns are one number against one bound, so the count never passes the
    -- threshold by more than one however many tables it spans: this fixture has one eligible row
    -- in each, and a 0-row limit must report 1 (decisions) and stop - not 2, and above all not a
    -- count that contradicts the "(counting stopped at 1)" the advice line states.
    select observed into v_observed
      from public.check_telemetry_health(p_retention_backlog_rows => 0)
     where check_name = 'retention_backlog';
    if v_observed not like 'at least 1 row(s)%counting stopped at 1%' then
        raise exception '020: the backlog count must stop at the threshold plus one across both tables, got %', v_observed;
    end if;
end $$;

-- One client at the function's own per-IP cap (rate_limit.ts's DEFAULT_MAX_REQUESTS, 30). The
-- counter increments *before* it decides, so 30 requests means a refusal happened in this
-- window - which is the signal, not the volume on its own.
insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
values ('ip:020-pressure', now(), 30, 300),
       ('global', now(), 5, 300);

do $$
declare
    sev        text;
    v_observed text;
begin
    select severity into sev
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';
    if sev <> 'warning' then
        raise exception '020: a client at the per-IP cap must warn, got %', sev;
    end if;

    -- The verdict names the cap it judged and the breaker's own count, so an operator can tell
    -- one throttled address from the whole endpoint being throttled.
    select observed into v_observed
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';
    if v_observed not like '%30-request cap%' then
        raise exception '020: the pressure verdict must name the cap it judged, got %', v_observed;
    end if;

    -- The breaker's count is a reading, not a second verdict: the shared bucket sits at 5 here,
    -- well under the per-IP cap of 30, and has to be reported as 5. A `where request_count >= cap`
    -- on the scan would answer 0 instead - the ordinary state of a healthy endpoint - which is
    -- exactly the number an operator reads to rule the breaker *out*.
    if v_observed not like '%shared breaker saw 5%' then
        raise exception '020: the shared breaker must be reported at its real count, got %', v_observed;
    end if;

    -- The threshold is a parameter, because it has to track RATE_LIMIT_MAX_REQUESTS - a
    -- `supabase secrets set` value no migration can read. Raising it past the bucket silences
    -- the check, which is what proves the number is read rather than assumed.
    select severity into sev
      from public.check_telemetry_health(p_rate_limit_bucket_requests => 100)
     where check_name = 'rate_limit_pressure';
    if sev <> 'ok' then
        raise exception '020: raising the cap above the bucket must silence the check, got %', sev;
    end if;
end $$;

-- A client refused for oversized batches: the counter increments once per request, so its request
-- count can sit at 1 while its event count is at the cap - the throttling 020 could not see (023).
delete from telemetry_rate_limits where bucket_key = 'ip:020-pressure';
insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
values ('ip:020-events', now(), 1, 6000);

do $$
declare
    sev        text;
    v_observed text;
begin
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';
    if sev <> 'warning' then
        raise exception '023: a bucket at the event cap must warn, got %', sev;
    end if;
    if v_observed not like '%6000-event cap%' then
        raise exception '023: the event-cap verdict must name the cap it judged, got %', v_observed;
    end if;

    -- Widening the event cap silences it, the same way the request cap does.
    select severity into sev
      from public.check_telemetry_health(p_rate_limit_bucket_events => 100000)
     where check_name = 'rate_limit_pressure';
    if sev <> 'ok' then
        raise exception '023: raising the event cap above the bucket must silence the check, got %', sev;
    end if;

    delete from telemetry_rate_limits where bucket_key = 'ip:020-events';
end $$;

-- The shared breaker is not a per-IP bucket: `global` is every caller's budget, so counting it
-- as one throttled address would send the operator to the per-address advice for what is really
-- the whole endpoint being throttled. It is judged on its own cap, with its own advice, instead -
-- 020 only reported it, so the worst case of all read as `ok` (023).
delete from telemetry_rate_limits where bucket_key = 'ip:020-pressure';
insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
values ('global', now(), 99999, 99999)
on conflict (bucket_key) do update set request_count = 99999, event_count = 99999;

do $$
declare
    sev        text;
    v_observed text;
begin
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';
    if sev <> 'warning' then
        raise exception '023: a shared breaker at its cap must warn, got %', sev;
    end if;
    if v_observed not like '%shared breaker saw 99999%' then
        raise exception '020: the breaker count must still be reported, got %', v_observed;
    end if;
end $$;

-- A sharded breaker (022) is still one logical breaker: `global:1` is the same shared budget
-- as `global`, not a per-IP bucket. With 012's view it would have been counted as a throttled
-- client (its cap is far above the per-IP one) and the breaker reading below would have missed
-- it entirely; here the two shards collapse into one summed `global` row.
insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
values ('global:1', now(), 99999, 99999)
on conflict (bucket_key) do update set request_count = 99999, event_count = 99999;

do $$
declare
    sev        text;
    v_observed text;
    v_globals  int;
begin
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';
    if sev <> 'warning' then
        raise exception '023: a sharded breaker at its cap must warn, got %', sev;
    end if;
    -- Summed across both shards (99999 + 99999), not the busiest single one.
    if v_observed not like '%shared breaker saw 199998%' then
        raise exception '022: the sharded breaker must be summed into one reading, got %', v_observed;
    end if;

    -- The view collapses every `global`/`global:*` key into one row, so the pressure count
    -- above has nothing shard-shaped left to misread.
    select count(*) into v_globals
      from public.v_ops_rate_limit_pressure where bucket_key = 'global';
    if v_globals <> 1 then
        raise exception '022: the sharded breaker must collapse to one view row, got %', v_globals;
    end if;
end $$;

truncate telemetry_rate_limits;

-- ===========================================================================
-- 14. Bucket cleanup is the sweep's job, not a request's (021).
--
-- 010 and 017 both sampled `random() < 0.01` inside `check_ingest_rate_limits` and deleted
-- expired buckets from there, so roughly one ingest request in a hundred paid for the whole
-- backlog - the one statement in that path whose cost is not O(1), and a lottery rather than a
-- throttle. 021 removes it, and this section is what keeps it removed.
--
-- The source is asserted directly, not by sampling: 200 calls against a 1% branch would pass
-- about one run in seven even with the delete re-added, which is a test that reports green for
-- a regression. The behavioural half below then proves the same thing from the outside, and
-- the sweep's own half proves cleanup still happens - with the shorter window 021 gives it.
-- ===========================================================================
do $$
declare
    v_src text;
    i     int;
begin
    select prosrc into v_src
      from pg_proc
     where oid = to_regprocedure('public.check_ingest_rate_limits(text, text, int, int, int, int, int, int)');

    if v_src ~* 'delete[[:space:]]+from[[:space:]]+telemetry_rate_limits' then
        raise exception '021: check_ingest_rate_limits must not delete rate-limit buckets - that is prune_telemetry_data''s job';
    end if;

    insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('021-expired', now() - interval '2 days', 1, 1);

    for i in 1..50 loop
        perform public.check_ingest_rate_limits('021-ip', '021-global', 1, 0, 0, 0, 0, 60);
    end loop;

    if not exists (select 1 from telemetry_rate_limits where bucket_key = '021-expired') then
        raise exception '021: a request deleted an expired bucket, so the cleanup is still on the hot path';
    end if;

    -- The counter still answers: the check is a subtraction, not a disable.
    if (public.check_ingest_rate_limits('021-ip', '021-global', 1, 0, 1, 0, 0, 60) ->> 'allowed')::boolean then
        raise exception '021: the per-IP window must still refuse past its cap';
    end if;
end $$;

do $$
declare
    report jsonb;
begin
    -- A bucket six hours old: past 021's two-hour window, but inside the day 011 used - so this
    -- is the row that proves the sweep's window actually tightened rather than merely moved.
    insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('021-stale', now() - interval '6 hours', 1, 1);

    report := public.prune_telemetry_data(14, 30, 180, 1000, true);
    if (report ->> 'rate_limit_buckets')::int <> 2 then
        raise exception '021 dry run: both expired buckets should be eligible, got %',
            report ->> 'rate_limit_buckets';
    end if;

    report := public.prune_telemetry_data(14, 30, 180, 1000, false);
    if (report ->> 'rate_limit_buckets')::int <> 2 then
        raise exception '021: the committed sweep should report the buckets it cleared, got %',
            report ->> 'rate_limit_buckets';
    end if;

    if exists (select 1 from telemetry_rate_limits
                where bucket_key in ('021-expired', '021-stale')) then
        raise exception '021: the sweep must clear a bucket older than two hours';
    end if;

    -- A bucket still inside its window is untouched: cleanup is age-based, not a truncate.
    if not exists (select 1 from telemetry_rate_limits where bucket_key = '021-ip') then
        raise exception '021: the sweep must not touch a bucket that is still inside its window';
    end if;
end $$;

truncate telemetry_rate_limits;

-- ===========================================================================
-- 15. The analytics reader can read, and holds nothing else (024).
--
-- 008 says a dashboard connects "with the service role (which bypasses RLS) or a dedicated
-- role", and no dedicated role existed, so every reader shared `service_role` - a role that
-- bypasses RLS and holds INSERT/UPDATE on the ingest tables. 024 creates the read-only one.
--
-- An invoker view resolves its rows with the caller's privileges, so this role *must* have
-- SELECT on the tables behind every view, not only on the view itself. Both halves are asserted
-- here rather than described in the migration's prose, because the failure that matters is a
-- later grant quietly widening the role - and the behavioural half below executes *every* `v_*`
-- view from the role's own seat, which is the only thing that catches a missing base-table
-- grant: a privilege check on the view alone reads green while the query fails with 42501.
-- ===========================================================================
do $$
declare
    tbl        text;
    write_priv text;
    view_name  text;
    sig        text;
    fn         oid;
    missing    text := '';
    cfg        text[];
begin
    if not exists (select 1 from pg_roles where rolname = 'analytics_reader') then
        raise exception '024: analytics_reader was not created';
    end if;

    -- The pristine-chain state: 024 creates the role `nologin` and re-running never sets LOGIN,
    -- so a role that can log in here was opened deliberately on this cluster (OPS_RUNBOOK),
    -- which this scratch-database gate cannot tell apart from a credential that shipped.
    if (select rolcanlogin from pg_roles where rolname = 'analytics_reader') then
        raise exception '024: analytics_reader can log in on this cluster; the chain creates it nologin - a cluster where an operator enabled LOGIN fails this gate, so run `alter role analytics_reader nologin` first';
    end if;

    -- Ownership and bypass flags as well as login: a later `alter role ... bypassrls` (or
    -- superuser) would make the RLS this boundary rests on moot, and a CREATEROLE reader could
    -- grant itself more, so the attributes are part of the contract.
    if exists (
        select 1 from pg_roles
         where rolname = 'analytics_reader'
           and (rolsuper or rolcreaterole or rolcreatedb or rolreplication or rolbypassrls)
    ) then
        raise exception '024: analytics_reader holds a role attribute it must not (super / createrole / createdb / replication / bypassrls)';
    end if;

    -- NOINHERIT is the attribute that keeps the check above meaningful in the other direction:
    -- PostgreSQL makes a new membership INHERIT unless the member role says otherwise, so
    -- without it `grant pg_read_all_data to analytics_reader` would widen the role even if a
    -- later hand edit removed this assertion from the test.
    if (select rolinherit from pg_roles where rolname = 'analytics_reader') then
        raise exception '024: analytics_reader must be noinherit, or a membership granted later is inherited with no explicit set role';
    end if;

    -- A membership is the widening the `pg_roles` columns above cannot see: `grant
    -- pg_read_all_data to analytics_reader` (or service_role) leaves every rol* flag false and
    -- inherits the grantee's reads - auth.users and every other schema an analytics reader has
    -- no business in. 024 grants no membership; the role is meant to stay a leaf.
    if exists (select 1 from pg_auth_members where member = 'analytics_reader'::regrole) then
        raise exception '024: analytics_reader must hold no role membership (it would inherit every privilege of the granted role)';
    end if;

    -- Bounded, so a retrying client cannot take every connection slot the ingest role needs. The
    -- number is the cap 024 states; a dashboard whose pool is larger changes both together.
    if (select rolconnlimit from pg_roles where rolname = 'analytics_reader') <> 20 then
        raise exception '024: analytics_reader must be capped at 20 connections, got %',
            (select rolconnlimit from pg_roles where rolname = 'analytics_reader');
    end if;

    select rolconfig into cfg from pg_roles where rolname = 'analytics_reader';
    if cfg is null or not (cfg && array['default_transaction_read_only=on']) then
        raise exception '024: analytics_reader must default to a read-only transaction, got %', cfg;
    end if;

    -- `alter role ... set` keeps the literal text 024 writes, so the exact spelling is assertable
    -- and a different one means the role was re-set outside this migration.
    if cfg is null or not (cfg && array['statement_timeout=120s']) then
        raise exception '024: analytics_reader must cap one statement at 120 s, got %', cfg;
    end if;
    if cfg is null or not (cfg && array['idle_in_transaction_session_timeout=60s']) then
        raise exception '024: analytics_reader must time out an idle transaction at 60 s, got %', cfg;
    end if;
    if cfg is null or not (cfg && array['search_path=public, pg_temp']) then
        raise exception '024: analytics_reader must pin search_path to public, pg_temp, got %', cfg;
    end if;

    if not has_schema_privilege('analytics_reader', 'public', 'USAGE') then
        raise exception '024: analytics_reader needs USAGE on schema public, or a grant on a view cannot be used';
    end if;

    -- USAGE and not CREATE: a reader that may create a table or function in public can shadow or
    -- extend the very surface it was scoped to. FALSE on PostgreSQL 15+, where the public schema
    -- grants CREATE to nobody, so a TRUE here means the cluster was restored from an older one -
    -- `revoke create on schema public from public` restores the boundary.
    if has_schema_privilege('analytics_reader', 'public', 'CREATE') then
        raise exception '024: analytics_reader must not be able to create objects in schema public';
    end if;

    -- The five relations the views read, by name: SELECT, RLS on, and the policy's content.
    -- Write denial is the sweep below's job, which is also what covers a sixth table nobody adds
    -- to this list.
    foreach tbl in array array[
        'balance_versions', 'telemetry_runs', 'telemetry_turns', 'telemetry_decisions',
        'telemetry_rate_limits'
    ] loop
        if not has_table_privilege('analytics_reader', 'public.' || tbl, 'SELECT') then
            missing := missing || tbl || ' SELECT; ';
        end if;

        -- RLS stays on and the named policy is what lets a row through: a grant without it
        -- answers every query with zero rows, the failure a reader cannot diagnose.
        if not (select relrowsecurity from pg_class where oid = ('public.' || tbl)::regclass) then
            raise exception '024: % must keep row level security enabled', tbl;
        end if;
        -- The policy's *content*, not just its name: a same-named policy with `using (false)`,
        -- a different command or another role's name would leave a query answering zero rows
        -- while every name-based check here read green.
        if not exists (
            select 1 from pg_policies
             where schemaname = 'public'
               and tablename = tbl
               and policyname = 'analytics_reader_select'
               and permissive = 'PERMISSIVE'
               and cmd = 'SELECT'
               and qual = 'true'
               and roles = array['analytics_reader']::name[]
        ) then
            raise exception '024: % must carry a permissive SELECT policy for analytics_reader with using (true), or the role reads nothing through a view', tbl;
        end if;
    end loop;

    -- Every relation a write can land on - tables, partitioned tables, views, materialized views
    -- and foreign tables - not only the five listed above: a later migration that creates one and
    -- forgets its `revoke ... from public` (or grants it) would widen the reader silently, exactly
    -- as a table nobody listed hid the rate-limit counter from the first version of this section.
    -- A view belongs in the list on its own merit: an updatable one takes INSERT/UPDATE/DELETE
    -- *through* the view, so a write grant there is the same hole as one on a table.
    for tbl in
        select c.relname
          from pg_class c
          join pg_namespace n on n.oid = c.relnamespace
         where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm', 'f')
    loop
        foreach write_priv in array array['INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER'] loop
            if has_table_privilege('analytics_reader', 'public.' || tbl, write_priv) then
                missing := missing || tbl || ' ' || write_priv || ' (must not hold); ';
            end if;
        end loop;
    end loop;

    -- SELECT is the privilege the role exists for, so the write sweep above cannot be the whole
    -- answer: everything outside the allowlist 024 grants - the five tables and the v_* views -
    -- must be unreadable, or a later table (or a view someone forgot to prefix `v_`) hands the
    -- reader data no view ever exposed. `pg_views` above only sees the `v_*` half.
    for tbl in
        select c.relname
          from pg_class c
          join pg_namespace n on n.oid = c.relnamespace
         where n.nspname = 'public'
           and c.relkind in ('r', 'p', 'v', 'm', 'f')
           and c.relname not in (
               'balance_versions', 'telemetry_runs', 'telemetry_turns',
               'telemetry_decisions', 'telemetry_rate_limits'
           )
           and c.relname not like 'v\_%'
    loop
        if has_table_privilege('analytics_reader', 'public.' || tbl, 'SELECT') then
            missing := missing || tbl || ' SELECT (must not hold); ';
        end if;
    end loop;

    -- Every v_% view, not only the list 024 names: a view added by a later migration without a
    -- grant fails here instead of becoming a dashboard query that quietly returns nothing.
    for view_name in
        select viewname from pg_views where schemaname = 'public' and viewname like 'v\_%'
    loop
        if not has_table_privilege('analytics_reader', 'public.' || view_name, 'SELECT') then
            missing := missing || view_name || ' SELECT; ';
        end if;
    end loop;

    -- The five entry points this chain ships, by name - so a rename or a drop fails here too. That
    -- `analytics_reader` holds EXECUTE on none of them is the sweep below's assertion; keeping the
    -- two apart leaves one owner per invariant, and the sweep is what covers a sixth routine.
    foreach sig in array array[
        'public.ingest_telemetry_batch(jsonb)',
        'public.check_ingest_rate_limits(text, text, int, int, int, int, int, int)',
        'public.check_telemetry_health(int, int, numeric, bigint, bigint, int, bigint, int, int, int, int, boolean)',
        'public.prune_telemetry_data(int, int, int, int, boolean)',
        'public.purge_player_data(uuid, boolean)'
    ] loop
        if to_regprocedure(sig) is null then
            missing := missing || sig || ' (the chain left no such function); ';
        end if;
    end loop;

    -- Every routine in public this chain defines, not only the five above: the same forward-looking
    -- reason as the table sweep. Extension members are skipped because PostgreSQL leaves them
    -- executable by PUBLIC (pgcrypto's `digest`, `gen_random_uuid`, ...) and this role calls none.
    for fn in
        select p.oid
          from pg_proc p
          join pg_namespace n on n.oid = p.pronamespace
         where n.nspname = 'public'
           and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
    loop
        if has_function_privilege('analytics_reader', fn, 'EXECUTE') then
            missing := missing || fn::regprocedure::text || ' EXECUTE (must not hold); ';
        end if;
    end loop;

    if missing <> '' then
        raise exception '024: analytics_reader privilege boundary is wrong: %', missing;
    end if;
end $$;

-- The behavioural half: read from the role's own seat, then fail to write from it. An ACL read
-- alone would pass for a role whose policy resolves to no row at all.
--
-- `set role` does not apply 024's `alter role ... set` defaults - those land at login - so the
-- write below is refused by the missing grant (42501), not by the read-only default. That grant
-- is the boundary that matters, and the reason this half exists rather than a GUC check.
--
-- The session joins the role first: PostgreSQL grants a CREATEROLE creator ADMIN, SET FALSE by
-- default, so on hosted Supabase - whose `postgres` is not a superuser - a bare `set role` is
-- 42501. The membership is transactional and this whole file rolls back, so it never survives.
grant analytics_reader to current_user;
--
-- One row in every table a view reads, so a policy that resolves to nothing fails the direct
-- count below instead of hiding behind an empty table - including a RESTRICTIVE policy a later
-- migration adds next to 024's permissive one, which the pg_policies check above cannot see.
insert into balance_versions (balance_hash, game_version) values ('024-proof', '0.0');

insert into telemetry_runs (run_id, total_decisions)
values ('00000000-0000-4000-8000-000000000024', 1);

insert into telemetry_turns (run_id, turn_number)
values ('00000000-0000-4000-8000-000000000024', 1);

insert into telemetry_decisions (event_id, run_id, decision_type)
values ('00000000-0000-4000-8000-0000000000d4', '00000000-0000-4000-8000-000000000024', 'end_turn');

-- The counter behind the second view a reader opens: one bucket inside the hour, so a positive
-- count proves the window filter keeps it too.
insert into telemetry_rate_limits (bucket_key) values ('024-proof');

set role analytics_reader;

do $$
declare
    tbl       text;
    view_name text;
    seen      bigint;
    broken    text := '';
begin
    -- The five base tables first: each must answer a positive count from the role's own seat,
    -- which is the policy passing a row through rather than the ACL and the policy name agreeing.
    foreach tbl in array array[
        'balance_versions', 'telemetry_runs', 'telemetry_turns', 'telemetry_decisions',
        'telemetry_rate_limits'
    ] loop
        execute format('select count(*) from public.%I', tbl) into seen;
        if seen < 1 then
            broken := broken || tbl || ' (0 rows: the policy let nothing through); ';
        end if;
    end loop;

    -- Every view executed, not inspected: a privilege check on the view reads green while the
    -- query behind it fails on a table the role was never granted, and the counter that
    -- `v_ops_rate_limit_pressure` reads is the one relation a list of "the four" would miss.
    for view_name in
        select viewname from pg_views
         where schemaname = 'public' and viewname like 'v\_%'
         order by viewname
    loop
        begin
            execute format('select count(*) from public.%I', view_name) into seen;
            -- v_ops_versions reads the seeded run and v_ops_rate_limit_pressure the seeded
            -- bucket, so a positive count here also proves those two bodies resolve for this
            -- role. The rest legitimately answer zero for one bare run; executing them is the
            -- assertion there.
            if view_name in ('v_ops_versions', 'v_ops_rate_limit_pressure') and seen < 1 then
                broken := broken || view_name || ' (0 rows: the policy let nothing through); ';
            end if;
        exception when others then
            broken := broken || view_name || ' (' || sqlstate || ': ' || sqlerrm || '); ';
        end;
    end loop;

    if broken <> '' then
        raise exception '024: analytics_reader cannot read this surface: %', broken;
    end if;
end $$;

do $$
begin
    begin
        insert into public.telemetry_runs (run_id) values (gen_random_uuid());
        raise exception '024: analytics_reader must not be able to write the raw tables';
    exception when insufficient_privilege then
        raise notice '024: a write as analytics_reader is refused (insufficient_privilege)';
    end;
end $$;

reset role;

truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions, telemetry_rate_limits;

-- ===========================================================================
-- 16. A flood is what these layers exist for (025).
--
-- Every assertion below feeds the layer the *load* it was written against, which is why none of
-- them belongs above: a handful of buckets and an ordinary hour fit inside every bound, and an
-- `int4` overflow, a masked verdict or an unbounded sweep only shows at the numbers a flood
-- produces. Each fixture is inserted here and cleared again, so the truncate above stays true.
-- ===========================================================================
do $$
declare
    sev        text;
    v_observed text;
    v_advice   text;
begin
    -- A real flood trips a per-IP cap *and* the shared breaker at the same time - and 023's
    -- if/elsif order answered that compound state with the per-address advice every time, hiding
    -- the one finding that says every player is being refused. The breaker is judged first now.
    insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('ip:025-throttled', now(), 30, 300),
           ('global', now(), 2000, 2000);

    select severity, observed, advice into sev, v_observed, v_advice
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';

    if sev <> 'warning' then
        raise exception '025: a tripped breaker must warn, got %', sev;
    end if;
    if v_observed not like '%2000-request cap%' then
        raise exception '025: the shared breaker must be judged before the per-IP caps, got %', v_observed;
    end if;
    if v_advice not like '%whole endpoint is throttling everyone%' then
        raise exception '025: a tripped breaker must carry the endpoint-wide advice, got %', v_advice;
    end if;

    -- A cap of 0 means "not enforced" in rate_limit.ts. Take the breaker out of the picture first,
    -- because it is judged before the per-IP branch and would answer for any fixture that keeps it
    -- tripped - the ordering test above is blind to the per-IP side for exactly that reason.
    delete from telemetry_rate_limits where bucket_key = 'global';

    -- Positive control: the lone bucket really is at its cap, so the quiet verdict below is the
    -- guard answering rather than an empty fixture.
    select severity, observed into sev, v_observed
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';
    if sev <> 'warning' or v_observed not like '%30-request cap%' then
        raise exception '025: a lone bucket at the request cap must warn, got % / %', sev, v_observed;
    end if;

    -- And with the per-IP cap switched off it must go quiet. This is the assertion that fails if
    -- `v_ip_cap > 0` is dropped from the counting filter: a zero cap would then count every bucket
    -- as past it and invent a finding out of a disabled limit.
    select severity, observed into sev, v_observed
      from public.check_telemetry_health(p_rate_limit_bucket_requests => 0)
     where check_name = 'rate_limit_pressure';
    if sev <> 'ok' then
        raise exception '025: a disabled per-IP cap must silence the per-IP verdict, got % / %',
            sev, v_observed;
    end if;

    delete from telemetry_rate_limits where bucket_key = 'ip:025-throttled';
end $$;

do $$
declare
    v_observed text;
    v_advice   text;
begin
    -- 800 full batches: nowhere near the 2000-request ceiling, and 400 000 events - the point at
    -- which RATE_LIMIT_GLOBAL_MAX_EVENTS refuses the whole endpoint. 023 read this number and
    -- never judged it, so the endpoint could be throttling everybody while this check said ok.
    insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('global', now(), 800, 400000);

    select observed, advice into v_observed, v_advice
      from public.check_telemetry_health() where check_name = 'rate_limit_pressure';
    if v_observed not like '%400000-event cap%' then
        raise exception '025: the breaker''s event ceiling must be judged, got %', v_observed;
    end if;
    if v_advice not like '%batches are too large%' then
        raise exception '025: the event-ceiling verdict needs its own advice, got %', v_advice;
    end if;

    -- The ceiling is a parameter like every other one, so raising it past the bucket silences the
    -- check rather than leaving a threshold the operator cannot retune.
    select observed into v_observed
      from public.check_telemetry_health(p_rate_limit_global_events => 500000)
     where check_name = 'rate_limit_pressure';
    if v_observed not like '%none at the 30-request cap%' then
        raise exception '025: raising the global event cap must silence the check, got %', v_observed;
    end if;

    delete from telemetry_rate_limits where bucket_key = 'global';
end $$;

do $$
declare
    report jsonb;
    v_left bigint;
begin
    -- `p_batch_limit => 1` floors each statement at 1000 rows and 025 caps a call at ten of them,
    -- so 10 000 rows are the most one call can clear - and a 10 500-row backlog therefore proves
    -- the cap from the outside, which is the thing 023's run-until-empty loop could not do.
    insert into telemetry_rate_limits (bucket_key, window_start)
    select 'ip:025-bulk-' || g::text, now() - interval '3 hours'
      from generate_series(1, 10500) g;

    report := public.prune_telemetry_data(0, 0, 0, 1, false);

    if (report ->> 'rate_limit_buckets')::int <> 10000 then
        raise exception '025: one call must clear at most ten statements of 1000 rows, got %',
            report ->> 'rate_limit_buckets';
    end if;

    select count(*) into v_left from telemetry_rate_limits where bucket_key like 'ip:025-bulk-%';
    if v_left <> 500 then
        raise exception '025: the rest of the backlog must wait for the next hourly run, got %', v_left;
    end if;

    delete from telemetry_rate_limits where bucket_key like 'ip:025-bulk-%';
end $$;

do $$
declare
    v_total int;
begin
    -- One bucket whose two counts sum past 2147483647. 023 clamped each *sum* to the int ceiling,
    -- but `request_count + event_count` was evaluated in `int4` inside that clamp, so this row
    -- raised 22003 and took the view - and the health call that reads it - down during the
    -- incident it exists to describe.
    insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('ip:025-overflow', now(), 2000000000, 2000000000);

    select total_activity into v_total
      from public.v_ops_rate_limit_pressure where bucket_key = 'ip:025-overflow';
    if v_total <> 2147483647 then
        raise exception '025: total_activity must clamp at the int ceiling, got %', v_total;
    end if;

    -- The per-column sums still carry their real values (each is under the ceiling; it was only
    -- their *sum* that was not), and the group is still one row per logical key: the fix widened
    -- the addition, not the shape a dashboard reads.
    if (select count(*) from public.v_ops_rate_limit_pressure
         where bucket_key = 'ip:025-overflow' and request_count = 2000000000
           and event_count = 2000000000) <> 1 then
        raise exception '025: the ops view must keep one unmodified row per bucket';
    end if;

    delete from telemetry_rate_limits where bucket_key = 'ip:025-overflow';
end $$;

do $$
declare
    decision   jsonb;
    v_requests int;
    v_events   int;
begin
    -- A bucket already pinned at the int ceiling, hit once more. The un-saturated increment
    -- raised 22003, which `rate_limit.ts` reads as a transient database blip and fails *open* -
    -- so the flood that overflowed the counter was the one the limiter stopped counting.
    insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('ip:025-saturated', now(), 2147483647, 2147483647);

    decision := public.check_ingest_rate_limits('ip:025-saturated', '', 500, 30, 6000, 0, 0, 60);

    if (decision ->> 'allowed')::boolean then
        raise exception '025: a saturated per-IP bucket must stay refused, not overflow into allow';
    end if;
    if decision ->> 'scope' <> 'ip' then
        raise exception '025: a saturated per-IP bucket must answer scope ip, got %', decision ->> 'scope';
    end if;
    if (decision ->> 'remaining_requests')::int <> 0 then
        raise exception '025: a saturated per-IP bucket must report no remaining budget, got %',
            decision ->> 'remaining_requests';
    end if;

    select request_count, event_count into v_requests, v_events
      from telemetry_rate_limits where bucket_key = 'ip:025-saturated';
    if v_requests <> 2147483647 or v_events <> 2147483647 then
        raise exception '025: the counter must saturate at the int ceiling, got % / %', v_requests, v_events;
    end if;

    delete from telemetry_rate_limits where bucket_key = 'ip:025-saturated';
end $$;

do $$
declare
    decision jsonb;
begin
    -- The same saturation on the shared breaker, where the ceiling is reached by every caller at
    -- once rather than by one address: its budget must read zero, not wrap negative.
    insert into telemetry_rate_limits (bucket_key, window_start, request_count, event_count)
    values ('global', now(), 2147483647, 2147483647);

    decision := public.check_ingest_rate_limits('', 'global', 500, 0, 0, 2000, 400000, 60);

    if (decision ->> 'allowed')::boolean then
        raise exception '025: a saturated shared breaker must stay refused';
    end if;
    if decision ->> 'scope' <> 'global' then
        raise exception '025: a saturated shared breaker must answer scope global, got %', decision ->> 'scope';
    end if;
    if (decision ->> 'remaining_requests')::int <> 0 or (decision ->> 'remaining_events')::int <> 0 then
        raise exception '025: a saturated breaker must report no remaining budget, got %',
            decision::text;
    end if;

    delete from telemetry_rate_limits where bucket_key = 'global';
end $$;

-- ===========================================================================
-- 17. A run with no result yet is neither a win nor a loss (026).
--
-- The ingest seals each half of a run separately (009), so a crash - or a batch still in
-- the client's outbox - leaves a row with `abandoned = false` and `victory = null` while
-- its decisions are already stored. Both win views used to score that NULL as a loss
-- (`case when victory then 1.0 else 0.0 end` answers 0.0), so the win rate sagged by the
-- crash rate and `v_win_loss_presence.matches` stopped equalling `in_wins + in_losses`.
--
--   u1  won,  ended
--   u2  lost, ended
--   u3  no result: only the start half ever arrived
--
-- Every decision is played on a board with no snapshot, so all three land in one stratum
-- ('desperate', per 006) - which is what makes the baseline the number that moves: 0.5
-- with the unfinished run excluded, 1/3 with it counted as a loss.
-- ===========================================================================
truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;

insert into balance_versions (balance_hash, game_version) values ('bal_unfinished', '0.1');

insert into telemetry_runs (
    run_id, balance_hash, game_version, abandoned, victory, run_seed, started_at
) values
    ('00000000-0000-4000-8000-0000000000e6', 'bal_unfinished', '0.1', false, true,  1201,
     now() - interval '3 minutes'),
    ('00000000-0000-4000-8000-0000000000e7', 'bal_unfinished', '0.1', false, false, 1202,
     now() - interval '2 minutes'),
    ('00000000-0000-4000-8000-0000000000e8', 'bal_unfinished', '0.1', false, null,  1203,
     now() - interval '1 minute');

insert into telemetry_decisions (event_id, run_id, decision_type, skill_id, chosen_payload)
values
    ('10000000-0000-4000-8000-0000000000e6', '00000000-0000-4000-8000-0000000000e6',
     'play_card', 'u_won', '{"applied": true, "skill_id": "u_won"}'),
    ('10000000-0000-4000-8000-0000000000e7', '00000000-0000-4000-8000-0000000000e7',
     'play_card', 'u_lost', '{"applied": true, "skill_id": "u_lost"}'),
    ('10000000-0000-4000-8000-0000000000e8', '00000000-0000-4000-8000-0000000000e8',
     'play_card', 'u_unfinished', '{"applied": true, "skill_id": "u_unfinished"}');

do $$
declare
    finished        bigint;
    abandoned       bigint;
    win_rate_value  numeric;
    unfinished_rows bigint;
    lift            numeric;
    broken          bigint;
begin
    select finished_runs, abandoned_runs, win_rate into finished, abandoned, win_rate_value
      from v_run_overview where balance_hash = 'bal_unfinished';

    if finished <> 2 or abandoned <> 0 then
        raise exception '026: bal_unfinished should be 2 finished / 0 abandoned, got %/% - 3 finished means the run with no result is still counted',
            finished, abandoned;
    end if;
    if win_rate_value is distinct from 0.5 then
        raise exception '026: v_run_overview win_rate should be 0.5 (1 win of 2 finished runs), got % - 0.333333 means the unfinished run is still scored as a loss',
            win_rate_value;
    end if;

    -- The unfinished run's own decision is not evidence at all, so it has no row.
    select count(*) into unfinished_rows
      from v_win_loss_presence where choice = 'skill:u_unfinished';
    if unfinished_rows <> 0 then
        raise exception '026: a skill played only in a run with no result must not appear in v_win_loss_presence';
    end if;

    -- One win and one loss in one stratum: the win lifts 0.5, the loss -0.5. Counting the
    -- unfinished run as a loss would set the baseline at 1/3 and lift the win 0.666667.
    select round(advantage_adjusted_lift::numeric, 6) into lift
      from v_win_loss_presence where choice = 'skill:u_won';
    if lift is distinct from 0.5 then
        raise exception '026: skill:u_won lift should be 0.5 against a 0.5 baseline, got %; 0.666667 means an unfinished run joined the stratum',
            lift;
    end if;

    -- The inconsistency that made the bug visible: a NULL victory counted in the mean but
    -- not in `in_losses`, so a row could report more matches than wins and losses together.
    select count(*) into broken
      from v_win_loss_presence where matches <> in_wins + in_losses;
    if broken <> 0 then
        raise exception '026: v_win_loss_presence has % row(s) where matches <> in_wins + in_losses', broken;
    end if;
end $$;

-- ===========================================================================
-- 18. A malformed payload cannot take a view down (027).
--
-- `rows.ts` bounds the *size* of a JSONB field, not the type of every field inside it, and
-- the anon key ships in the client - so a row like `{"applied": "oops"}` is something anyone
-- can write. Read-side, that used to be fatal rather than wrong: `::boolean` raised 22P02
-- when the view was queried, and `jsonb_array_elements` raised 22023 on a scalar, so every
-- dashboard over the view answered an error until the row aged out of the 180-day window.
-- The quieter half matters too: `::boolean` accepts `yes`/`no`/`1`/`0`, so a client that
-- sent `"applied": "yes"` or `"applied": 1` was counted as an applied play.
--
-- One clean, finished run carrying every poison shape at once, plus a second run whose
-- `flags` value is not an object (the cohort view is the one place `jsonb_object_keys` is
-- called on a column, and only the ingest function guards that shape):
--   f1  won, production, finished, a two-ally lineup, one readable flag, one applied play
--       and one `"applied": "yes"` play that names the other ally
--   f2  won, production, finished, `flags` is the JSON string "not an object"
-- ===========================================================================
truncate telemetry_decisions, telemetry_turns, telemetry_runs, balance_versions;

insert into balance_versions (balance_hash, game_version) values ('bal_malformed', '0.1');

insert into telemetry_runs (
    run_id, balance_hash, game_version, abandoned, victory, run_seed, ally_lineup, flags,
    started_at
) values
    ('00000000-0000-4000-8000-0000000000f1', 'bal_malformed', '0.1', false, true, 1301,
     '{ally_a,ally_b}', '{"canary_x": true}', now() - interval '2 minutes'),
    ('00000000-0000-4000-8000-0000000000f2', 'bal_malformed', '0.1', false, true, 1302,
     '{}', '"not an object"', now() - interval '1 minute');

-- Seven enemy-damage shapes: a scalar where an array is expected, an object where an array
-- is expected, one array whose counters are a string and a float beside a real int, one real
-- array with a string element beside a real object, one whose counters are negative - the
-- two a `take_damage`-derived counter cannot be, and the one a roll modifier can - one whose
-- counters are JSON *strings* the digits regex would otherwise accept, and one carrying an
-- element that names no enemy at all.
insert into telemetry_turns (
    run_id, turn_number, active_enemy_ids, player_skills_used, enemy_damage_json
) values
    ('00000000-0000-4000-8000-0000000000f1', 1, '{mob}', '{s_live}', '"not an array"'::jsonb),
    ('00000000-0000-4000-8000-0000000000f1', 2, '{mob}', '{s_live}',
     '[{"enemy_unit_id": "mob", "enemy_skill_id": "bite",
        "hp_lost": "lots", "damage": 7, "enemy_roll": 1.5}]'::jsonb),
    ('00000000-0000-4000-8000-0000000000f1', 3, '{mob}', '{s_live}', '{"hp_lost": 5}'::jsonb),
    ('00000000-0000-4000-8000-0000000000f1', 4, '{mob}', '{s_live}',
     '["garbage", {"enemy_unit_id": "mob", "enemy_skill_id": "bite",
                    "hp_lost": 3, "damage": 2, "enemy_roll": 1}]'::jsonb),
    ('00000000-0000-4000-8000-0000000000f1', 5, '{mob}', '{s_live}',
     '[{"enemy_unit_id": "mob9", "enemy_skill_id": "claw",
        "hp_lost": -5, "damage": -7, "enemy_roll": -3}]'::jsonb),
    ('00000000-0000-4000-8000-0000000000f1', 6, '{mob}', '{s_live}',
     '[{"enemy_unit_id": "mob5", "enemy_skill_id": "claw",
        "hp_lost": "5", "damage": "6", "enemy_roll": "2"}]'::jsonb),
    ('00000000-0000-4000-8000-0000000000f1', 7, '{mob}', '{s_live}', '[{}]'::jsonb);

-- Every shape a payload can break a view on: `applied` as a value `::boolean` rejects
-- (`"oops"`), as values it *accepts* (`"yes"`, `1` - silently counted as applied), as the
-- *string* `"true"` a text comparison accepts and a jsonb comparison does not, an
-- unreadable `unused_actions` on an applied and on a rejected end_turn (one non-numeric, one
-- a JSON *string*), a rejected Ultimate and a rejected merge, `offered_options` as a scalar,
-- as a non-array prompt, as an object where `picked` should be a list, as an array with a
-- string element, as a repeated `picked` entry beside a candidate that is an object with no
-- `unit_id`, `chosen_payload` itself as a scalar, a `card` value that is a string instead of
-- a card, and two plays that name an ally - `applied` true for one, `"yes"` for the other -
-- so `v_roster_coverage`'s lateral runs over a lineup instead of short-circuiting on `'{}'`.
insert into telemetry_decisions (
    event_id, run_id, turn_number, decision_type, skill_id,
    offered_skills, offered_card_keys, ready_ultimate_skills,
    offered_options, chosen_payload
) values
    ('20000000-0000-4000-8000-0000000000f1', '00000000-0000-4000-8000-0000000000f1', 1,
     'play_card', 'p_applied', '{p_applied}', '{}', '{}', null,
     '{"applied": "yes", "skill_id": "p_applied"}'),
    ('20000000-0000-4000-8000-0000000000f2', '00000000-0000-4000-8000-0000000000f1', 1,
     'play_card', 'p_numeric', '{p_numeric}', '{}', '{}', null,
     '{"applied": 1, "skill_id": "p_numeric"}'),
    ('20000000-0000-4000-8000-0000000000f3', '00000000-0000-4000-8000-0000000000f1', 1,
     'end_turn', null, '{p_end}', '{}', '{}', null,
     '{"applied": true, "unused_actions": "oops"}'),
    ('20000000-0000-4000-8000-0000000000f4', '00000000-0000-4000-8000-0000000000f1', 1,
     'cast_ultimate', 'u_rejected', '{}', '{}', '{u_rejected}', null,
     '{"applied": false, "ultimate_skill_id": "u_rejected"}'),
    ('20000000-0000-4000-8000-0000000000f5', '00000000-0000-4000-8000-0000000000f1', 1,
     'cast_ultimate', 'u_cast', '{}', '{}', '{u_cast}', null,
     '{"applied": true, "ultimate_skill_id": "u_cast"}'),
    ('20000000-0000-4000-8000-0000000000f6', '00000000-0000-4000-8000-0000000000f1', 1,
     'merge_cards', null, '{}', '{3,4}', '{}', null,
     '{"applied": "nope", "card_a": {"key": "3"}, "card_b": {"key": "4"}}'),
    ('20000000-0000-4000-8000-0000000000f7', '00000000-0000-4000-8000-0000000000f1', 1,
     'merge_cards', null, '{}', '{3,4}', '{}', null,
     '{"applied": true, "card_a": {"key": "3"}, "card_b": {"key": "4"}}'),
    ('20000000-0000-4000-8000-0000000000f8', '00000000-0000-4000-8000-0000000000f1', 1,
     'pick_target', null, '{}', '{}', '{}',
     '{"sub_prompts": [{"prompt": "pick_target", "candidates": "scalar", "picked": 42}]}',
     '{"applied": true}'),
    ('20000000-0000-4000-8000-0000000000f9', '00000000-0000-4000-8000-0000000000f1', 1,
     'pick_target', null, '{}', '{}', '{}',
     '{"sub_prompts": [{"prompt": "pick_target", "candidates": [{"unit_id": "mob"}],
                        "picked": {"unit_id": "mob"}}]}',
     '{"applied": true}'),
    ('20000000-0000-4000-8000-0000000000fa', '00000000-0000-4000-8000-0000000000f1', 1,
     'play_card', 'p_scalar', '{p_scalar}', '{}', '{}', '"oops"'::jsonb,
     '{"applied": true, "skill_id": "p_scalar"}'),
    ('20000000-0000-4000-8000-0000000000fb', '00000000-0000-4000-8000-0000000000f1', 1,
     'play_card', 'p_oops', '{p_oops}', '{}', '{}', null,
     '{"applied": "oops", "skill_id": "p_oops"}'),
    ('20000000-0000-4000-8000-0000000000fc', '00000000-0000-4000-8000-0000000000f1', 1,
     'play_card', 'p_str_true', '{p_str_true}', '{}', '{}', null,
     '{"applied": "true", "skill_id": "p_str_true"}'),
    ('20000000-0000-4000-8000-0000000000fd', '00000000-0000-4000-8000-0000000000f1', 1,
     'end_turn', null, '{p_end2}', '{}', '{}', null,
     '{"applied": false, "unused_actions": 2}'),
    ('20000000-0000-4000-8000-0000000000fe', '00000000-0000-4000-8000-0000000000f1', 1,
     'pick_target', null, '{}', '{}', '{}',
     '{"sub_prompts": [{"prompt": "pick_target",
                        "candidates": ["garbage", {"unit_id": "mob2"}],
                        "picked": [{"unit_id": "mob2"}]}]}',
     '{"applied": true}'),
    ('20000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-0000000000f1', 1,
     'play_card', 'p_payload', '{p_payload}', '{}', '{}', null,
     '"not an object"'::jsonb),
    ('20000000-0000-4000-8000-0000000000a2', '00000000-0000-4000-8000-0000000000f1', 1,
     'play_card', null, '{}', '{7}', '{}', null,
     '{"applied": true, "card": "not an object"}'),
    ('20000000-0000-4000-8000-0000000000a3', '00000000-0000-4000-8000-0000000000f1', 1,
     'pick_target', null, '{}', '{}', '{}',
     '{"sub_prompts": [{"prompt": "pick_target",
                        "candidates": [{"unit_id": "mob3"}, {}],
                        "picked": [{"unit_id": "mob3"}, {"unit_id": "mob3"},
                                   {"unit_id": "mob3"}]}]}',
     '{"applied": true}'),
    ('20000000-0000-4000-8000-0000000000a4', '00000000-0000-4000-8000-0000000000f1', 6,
     'play_card', 's_helper', '{s_helper}', '{}', '{}', null,
     '{"applied": true, "skill_id": "s_helper", "caster_id": "ally_a"}'),
    ('20000000-0000-4000-8000-0000000000a5', '00000000-0000-4000-8000-0000000000f1', 7,
     'play_card', 's_helper', '{s_helper}', '{}', '{}', null,
     '{"applied": "yes", "skill_id": "s_helper", "caster_id": "ally_b"}'),
    ('20000000-0000-4000-8000-0000000000a6', '00000000-0000-4000-8000-0000000000f1', 1,
     'end_turn', null, '{p_end3}', '{}', '{}', null,
     '{"applied": true, "unused_actions": "2"}');

do $$
declare
    view_name  text;
    rows_seen  bigint;
    n_offered  bigint;
    n_picked   bigint;
    n_cast     bigint;
    n_merged   bigint;
    sum_hits   numeric;
    sum_hp     numeric;
    sum_damage numeric;
    max_roll   numeric;
begin
    -- 1. Every one of the ten still answers: the poison row is a value, not an error.
    foreach view_name in array array[
        'v_skill_pick_rates', 'v_ultimate_rates', 'v_card_rates', 'v_chose_instead',
        'v_win_loss_presence', 'v_situational_matchup', 'v_target_priority',
        'v_roster_coverage', 'v_cohort_pick_rates', 'v_flag_cohorts'
    ] loop
        execute format('select count(*) from public.%I', view_name) into rows_seen;
    end loop;

    -- 2. `applied` is the JSON boolean or it is nothing. `"oops"` raised 22P02 when the view
    --    was read before 027, `"yes"` / `1` used to read as applied (`::boolean` accepts
    --    both), and the *string* `"true"` reads as applied under a `->>` text comparison -
    --    so this one assertion covers the hard failure and all three silent ones.
    select count(*) into rows_seen from v_skill_pick_rates p
     where p.skill_id in ('p_applied', 'p_numeric', 'p_oops', 'p_str_true') and p.picked > 0;
    if rows_seen <> 0 then
        raise exception '027: a non-boolean `applied` must not count as a play (% row(s) did)', rows_seen;
    end if;

    select p.offered, p.picked into n_offered, n_picked
      from v_skill_pick_rates p where p.skill_id = 'p_scalar';
    if n_offered is distinct from 1 or n_picked is distinct from 1 then
        raise exception '027: a real applied play must still count (offered % / picked %)',
            n_offered, n_picked;
    end if;

    -- 2c. A `chosen_payload` that is not an object at all. `->` answers NULL for a scalar, so
    --     this stays a value rather than an error - and it must not read as an applied play,
    --     which is the one shape the `skill_id` guard beside it cannot cover.
    select p.offered, p.picked into n_offered, n_picked
      from v_skill_pick_rates p where p.skill_id = 'p_payload';
    if n_offered is distinct from 1 or n_picked is distinct from 0 then
        raise exception '027: a scalar chosen_payload must not count as a play (offered % / picked %)',
            n_offered, n_picked;
    end if;

    -- 3. A rejected Ultimate is not a cast, an applied one is - the predicate the local
    --    report has always applied and 002 did not. (`"cast"` needs quoting: a bare `cast` in
    --    a select list is the type-conversion keyword, which is why the view's own alias works.)
    select u."cast" into n_cast from v_ultimate_rates u where u.ultimate_id = 'u_rejected';
    if n_cast is distinct from 0 then
        raise exception '027: a rejected cast_ultimate must not count as a cast, got %', n_cast;
    end if;

    select u."cast" into n_cast from v_ultimate_rates u where u.ultimate_id = 'u_cast';
    if n_cast is distinct from 1 then
        raise exception '027: an applied cast_ultimate must count once, got %', n_cast;
    end if;

    -- 4. The same for a merge: card 3 appears in two merge decisions and only the applied one
    --    may count.
    select c.merged into n_merged from v_card_rates c where c.card_key = '3';
    if n_merged is distinct from 1 then
        raise exception '027: only the applied merge may count, card 3 shows % merge(s)', n_merged;
    end if;

    -- 4b. A `card` value that is a string has no key to match, so the decision is not a play
    --     of any card - the `-> 'card' ->> 'key'` chain answers NULL instead of raising.
    select c.in_hand, c.played into n_offered, n_picked
      from v_card_rates c where c.card_key = '7';
    if n_offered is distinct from 1 or n_picked is distinct from 0 then
        raise exception '027: a scalar `card` must not count as a play (in_hand % / played %)',
            n_offered, n_picked;
    end if;

    -- 5. An `unused_actions` that is not an integer reads as 0, so the turn is a plain end_turn.
    select count(*) into rows_seen from v_chose_instead c
     where c.offered_skill = 'p_end' and c.instead_action = 'end_turn';
    if rows_seen <> 1 then
        raise exception '027: an unreadable unused_actions must read as 0, got % row(s)', rows_seen;
    end if;

    select count(*) into rows_seen from v_chose_instead c
     where c.offered_skill = 'p_end' and c.instead_action = 'end_turn_with_actions';
    if rows_seen <> 0 then
        raise exception '027: "oops" must not read as unspent actions, got % row(s)', rows_seen;
    end if;

    -- 5b. A rejected end_turn is not an end_turn *with actions*: the local report only reads
    --     `unused_actions` after `applied` is true, and the view has to agree.
    select count(*) into rows_seen from v_chose_instead c
     where c.offered_skill = 'p_end2' and c.instead_action = 'end_turn';
    if rows_seen <> 1 then
        raise exception '027: a rejected end_turn must read as end_turn, got % row(s)', rows_seen;
    end if;

    select count(*) into rows_seen from v_chose_instead c
     where c.offered_skill = 'p_end2' and c.instead_action = 'end_turn_with_actions';
    if rows_seen <> 0 then
        raise exception '027: a rejected end_turn must not read as unspent actions, got % row(s)', rows_seen;
    end if;

    -- 5c. `"unused_actions": "2"` is a string, not a number: `->>` hands the regex `2`, which
    --     matches - so without the jsonb type test it reads as two unspent actions.
    select count(*) into rows_seen from v_chose_instead c
     where c.offered_skill = 'p_end3' and c.instead_action = 'end_turn';
    if rows_seen <> 1 then
        raise exception '027: a string unused_actions must read as 0, got % row(s) as a plain end_turn', rows_seen;
    end if;

    select count(*) into rows_seen from v_chose_instead c
     where c.offered_skill = 'p_end3' and c.instead_action = 'end_turn_with_actions';
    if rows_seen <> 0 then
        raise exception '027: "2" must not read as unspent actions, got % row(s)', rows_seen;
    end if;

    -- 6. A scalar and an object `enemy_damage_json` each contribute no row, and inside the
    --    real arrays the string and the float are 0 while the ints survive - a string
    --    *element* contributes no row either, rather than one with a NULL enemy. Each narrow
    --    check comes before the totals, so a regression names its own shape instead of only
    --    moving a sum.
    select count(*) into rows_seen from v_situational_matchup s
     where s.enemy_unit_id is null;
    if rows_seen <> 0 then
        raise exception '027: an element with no enemy_unit_id must not become a hit, got % row(s)', rows_seen;
    end if;

    -- 6a. A JSON *string* counter (`"hp_lost": "5"`) is not a number, even though `->>` hands
    --     the regex `5` and it matches - and the row itself is still a hit, so the guard
    --     rejects the value without discarding an enemy the client did report.
    select s.hits, s.hp_lost, s.damage, s.avg_enemy_roll into rows_seen, sum_hp, sum_damage, max_roll
      from v_situational_matchup s where s.enemy_unit_id = 'mob5';
    if rows_seen is distinct from 1 or sum_hp is distinct from 0
       or sum_damage is distinct from 0 or max_roll is distinct from 0 then
        raise exception '027: a JSON string is not a number (mob5 got % hit(s) / % hp / % damage / % roll)',
            rows_seen, sum_hp, sum_damage, max_roll;
    end if;

    -- 6b. A negative counter is not a hit that gave HP back: `hp_lost` and `damage` read 0,
    --     because `Core/Unit.gd` refuses a non-positive `amount` and emitted damage is the
    --     incoming hit. `enemy_roll` keeps its sign - `Core/EnemyIntent.gd` runs it through a
    --     modifier pipeline, so a negative is a real value, not a malformed one.
    select s.hits, s.hp_lost, s.damage, s.avg_enemy_roll
      into rows_seen, sum_hp, sum_damage, max_roll
      from v_situational_matchup s where s.enemy_unit_id = 'mob9';
    if rows_seen is distinct from 1 or sum_hp is distinct from 0
       or sum_damage is distinct from 0 or max_roll is distinct from -3 then
        raise exception '027: a negative counter reads 0 for hp/damage and keeps its sign for a roll, got % hit(s) / % hp / % damage / % roll',
            rows_seen, sum_hp, sum_damage, max_roll;
    end if;

    -- 6c. The totals, which catch any shape the checks above did not name.
    select coalesce(sum(s.hits), 0), coalesce(sum(s.hp_lost), 0),
           coalesce(sum(s.damage), 0), coalesce(max(s.avg_enemy_roll), 0)
      into sum_hits, sum_hp, sum_damage, max_roll
      from v_situational_matchup s;
    if sum_hits <> 4 or sum_hp <> 3 or sum_damage <> 9 or max_roll <> 0.5 then
        raise exception '027: v_situational_matchup should read 4 hits / 3 hp / 9 damage / 0.5 roll, got % / % / % / %',
            sum_hits, sum_hp, sum_damage, max_roll;
    end if;

    -- 7. A scalar `candidates` contributes nothing, an object `picked` is no pick, a string
    --    element beside a real candidate is not a candidate with no unit id, and a candidate
    --    that is an object with no `unit_id` is not a row either - no target row can
    --    represent it, and `NULL = NULL` would match nothing in `picked` anyway.
    select count(*) into rows_seen from v_target_priority;
    if rows_seen <> 3 then
        raise exception '027: v_target_priority should read the three real candidates only, got % row(s)', rows_seen;
    end if;

    select count(*) into rows_seen from v_target_priority where candidate_unit_id is null;
    if rows_seen <> 0 then
        raise exception '027: a non-object or nameless element must not become a NULL candidate, got % row(s)', rows_seen;
    end if;

    select t.offered, t.picked into n_offered, n_picked
      from v_target_priority t where t.candidate_unit_id = 'mob';
    if n_offered is distinct from 1 or n_picked is distinct from 0 then
        raise exception '027: an object where `picked` should be a list is no pick (offered % / picked %)',
            n_offered, n_picked;
    end if;

    select t.offered, t.picked into n_offered, n_picked
      from v_target_priority t where t.candidate_unit_id = 'mob2';
    if n_offered is distinct from 1 or n_picked is distinct from 1 then
        raise exception '027: the real candidate beside a string element must still count (offered % / picked %)',
            n_offered, n_picked;
    end if;

    -- 7b. A `picked` list that names the same candidate three times is one pick, not three:
    --     a join on that list would emit a row per repeat and multiply both counters by it.
    select t.offered, t.picked into n_offered, n_picked
      from v_target_priority t where t.candidate_unit_id = 'mob3';
    if n_offered is distinct from 1 or n_picked is distinct from 1 then
        raise exception '027: a repeated `picked` entry must not multiply its candidate (offered % / picked %)',
            n_offered, n_picked;
    end if;

    -- 8. The win view keeps the applied decisions and drops the rejected Ultimate, which is
    --    the predicate 027 tightened rather than loosened.
    select count(*) into rows_seen from v_win_loss_presence w where w.choice = 'ultimate:u_rejected';
    if rows_seen <> 0 then
        raise exception '027: a rejected Ultimate must not appear in v_win_loss_presence';
    end if;

    select count(*) into rows_seen from v_win_loss_presence w where w.choice = 'ultimate:u_cast';
    if rows_seen <> 1 then
        raise exception '027: the applied Ultimate must be in v_win_loss_presence, got % row(s)', rows_seen;
    end if;

    -- 9. `v_flag_cohorts` answers a `flags` value that is not an object, and the run carrying
    --    it stays on the "off" side of the readable flag's comparison - which is what 003
    --    already means by a run with no flags - instead of taking the view down with 22023.
    select count(*) into rows_seen from v_flag_cohorts f where f.flag = 'canary_x';
    if rows_seen <> 1 then
        raise exception '027: the readable flag must still have one cohort row, got %', rows_seen;
    end if;

    select f.runs_on, f.runs_off into n_offered, n_picked
      from v_flag_cohorts f where f.flag = 'canary_x';
    if n_offered is distinct from 1 or n_picked is distinct from 1 then
        raise exception '027: a run with an unreadable flags value is the control group (on % / off %)',
            n_offered, n_picked;
    end if;

    -- 10. `v_roster_coverage` reads the same `applied`, inside a lateral that only runs for a
    --     run with a lineup - so the fixture carries one. ally_a was used by the applied play;
    --     ally_b was named only by `"applied": "yes"`, which `::boolean` accepted and a jsonb
    --     comparison does not, so it is not a use.
    select r.runs_in_lineup, r.runs_used into n_offered, n_picked
      from v_roster_coverage r where r.ally_id = 'ally_a';
    if n_offered is distinct from 1 or n_picked is distinct from 1 then
        raise exception '027: v_roster_coverage must count an applied play as a use (lineup % / used %)',
            n_offered, n_picked;
    end if;

    select r.runs_in_lineup, r.runs_used into n_offered, n_picked
      from v_roster_coverage r where r.ally_id = 'ally_b';
    if n_offered is distinct from 1 or n_picked is distinct from 0 then
        raise exception '027: "applied": "yes" must not count as a use (lineup % / used %)',
            n_offered, n_picked;
    end if;
end $$;

-- The marker `begin;` set is gone if a top-level `rollback` above split the file, so this fires
-- instead of letting the sections after that rollback autocommit their fixtures.
do $$
begin
    if current_setting('migrations_test.transaction', true) is distinct from 'one-file' then
        raise exception 'migrations_test.sql is no longer one transaction: a top-level rollback split the file, so the sections after it ran in autocommit';
    end if;
end $$;

-- The test reverts its own fixtures: the database is left exactly as 001-029 made it.
rollback;

