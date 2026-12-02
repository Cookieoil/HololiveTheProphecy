-- Write-once batch ingest, as one server-side transaction.
--
-- Until now the Edge Function (Server/supabase/functions/telemetry-ingest/handler.ts)
-- wrote a batch with up to seven sequential PostgREST `upsert()` calls, and four of them
-- (`telemetry_runs` start/end, `telemetry_turns` start/end) used an unconditional
-- `ON CONFLICT DO UPDATE`. Two consequences fell out of that:
--
--   1. A client holds only the public anon key, and the endpoint is reachable by anyone
--      who has it. A replay, or a hostile POST reusing a known `run_id`, could therefore
--      *overwrite* an already-recorded run - `victory`, `abandoned`, `was_debug_tainted`,
--      `balance_hash`, `flags`, `run_seed`, turn stats - silently and after the fact.
--   2. The seven writes were seven transactions. If the fifth failed, the first four had
--      already committed and the batch was left half-applied, even though the client
--      (Managers/TelemetryUploader.gd) treats a batch as one all-or-nothing unit and
--      retries it whole.
--
-- This migration replaces that path with one function. Each half of a record may land *at
-- most once* (`start_received_at` / `end_received_at`, below), the whole batch is one
-- transaction so it commits or rolls back as a unit, and the seven round-trips collapse
-- to one RPC call.
--
-- Apply with: supabase db push   (or psql -f 009_ingest_telemetry_batch.sql)

-- ---------------------------------------------------------------------------
-- 1. Server-side half seals, so a half can be written once and only once.
--
-- The split-batch model is deliberate: a run's events are POSTed in batches of at most
-- MAX_EVENTS, so one batch can carry only the `run_started` half of a run while a later
-- one carries only its `run_ended` half, and a batch that carries only turns or decisions
-- leans on an insert-only `{ run_id }` skeleton. `rows.ts` already keeps the two halves'
-- columns disjoint, so a healing start half cannot blank an end half. What was missing was
-- a way to say "this half has already been written", so a *second* start or end half is
-- ignored instead of overwriting the first.
--
-- A client field cannot serve as that marker: almost every column a half writes may be
-- legitimately NULL (a `t` the date parser could not read, a `metrics` object that never
-- arrived), while skeleton rows carry table defaults (is_debug_build = false, flags = {}).
-- A server-set stamp is unambiguous: a skeleton leaves it NULL, the first real write of
-- that half sets it to now(), and once set it never changes - so the guard is airtight no
-- matter which client fields are missing.
--
-- These are operational stamps in the spirit of 007's `received_at`: the ingest is the
-- only writer, and no upsert ever rewrites one. `received_at` itself is deliberately left
-- untouched by the function, so 007's invariant ("an upsert of other columns must not
-- rewrite received_at") still holds.
alter table telemetry_runs
    add column if not exists start_received_at timestamptz,
    add column if not exists end_received_at   timestamptz;

alter table telemetry_turns
    add column if not exists start_received_at timestamptz,
    add column if not exists end_received_at   timestamptz;

-- Backfill: a row that already carries a half is sealed as of when it arrived, so the
-- write-once rule applies to rows written before this migration too. Best-effort by
-- design - a half whose every column happened to be NULL at write time cannot be
-- distinguished from a skeleton, so only the halves that are visibly present are sealed.
update telemetry_runs
   set start_received_at = coalesce(received_at, now())
 where start_received_at is null
   and (started_at is not null or balance_hash is not null or run_seed is not null
        or player_anon_id is not null or player_run_number is not null);

update telemetry_runs
   set end_received_at = coalesce(received_at, now())
 where end_received_at is null
   and victory is not null;

update telemetry_turns
   set start_received_at = coalesce(received_at, now())
 where start_received_at is null
   and (dice_sides is not null or wave_index is not null
        or ally_hp_pct_start is not null or enemy_hp_pct_start is not null
        or intents_json is not null or hand_start_json is not null);

update telemetry_turns
   set end_received_at = coalesce(received_at, now())
 where end_received_at is null
   and (unused_actions is not null or unused_merges is not null
        or damage_dealt is not null or hp_lost is not null
        or merges_made is not null or converts_made is not null);
-- ---------------------------------------------------------------------------
-- 2. The single write path.
--
-- `p_payload` is the seven row groups `collectBatch` (rows.ts) produces, keyed by name:
--
--   { "balance_versions": [...], "run_skeletons": [...], "run_starts": [...],
--     "run_ends": [...], "turn_starts": [...], "turn_ends": [...], "decisions": [...] }
--
-- All validation, bounding and uuid/timestamp coercion already happened in rows.ts before
-- the rows were built, so this function is deliberately dumb about *values*: it maps each
-- JSON row onto its typed columns and writes it. What it owns is the *order* and the
-- write-once rule:
--
--   balance_versions  - insert-only, the parents `telemetry_runs.balance_hash` needs.
--   run skeletons     - insert-only `{ run_id }`, so a turn/decision always has a parent.
--   run starts/ends   - update their own columns, but only while the half is unsealed.
--   turn starts/ends  - same, on the (run_id, turn_number) cell.
--   decisions         - insert-only.
--
-- Writing balance and the run parent first means the foreign keys on telemetry_runs,
-- telemetry_turns and telemetry_decisions always resolve inside the transaction; writing
-- children last means a partially applied batch would leave orphans rather than dangling
-- references, and the transaction rollback removes even that.
--
-- Every `not null default ...` column below is coalesced to that default. A
-- `jsonb_to_recordset` key the JSON row omits (or sets null) arrives as SQL NULL, and
-- *naming* such a column in an INSERT sends that NULL past the column default and trips
-- 23502 - so a payload that leaves `flags` or `ally_lineup` off still lands a row with
-- `{}`, instead of failing the whole batch (and, for the client, retrying it forever).
--
-- `distinct on (...)` on every group keeps the function safe when the *caller* passes two
-- rows with the same conflict key in one call: Postgres rejects a single INSERT whose
-- ON CONFLICT DO UPDATE would touch the same row twice (21000), and this project treats a
-- 21000 as a transient 500 the client retries forever. rows.ts already de-duplicates, so
-- this is defence in depth for a direct SQL caller rather than the normal path.
--
-- Returns the number of rows actually written per group, so a replayed batch reads back as
-- zeros instead of a phantom "stored everything" count.
create or replace function public.ingest_telemetry_batch(payload jsonb)
returns jsonb
language plpgsql
-- Runs with the caller's privileges: the Edge Function connects as the service role (which
-- already bypasses RLS), so no definer escalation is needed, and INVOKER keeps this
-- function out of every privilege-escalation path the way 008 keeps the views in line.
security invoker
set search_path = public, pg_temp
as $$
declare
    v_balance_versions int := 0;
    v_run_skeletons    int := 0;
    v_run_starts       int := 0;
    v_run_ends         int := 0;
    v_turn_starts      int := 0;
    v_turn_ends        int := 0;
    v_decisions        int := 0;
    v_payload          jsonb := coalesce(payload, '{}'::jsonb);
begin
    -- 1. One row per balance fingerprint. Insert-only: a re-sent batch must not overwrite
    --    the game_version / config_snapshot a patch was first seen with.
    insert into balance_versions (balance_hash, game_version, config_snapshot)
    select distinct on (balance_hash)
           balance_hash, game_version, config_snapshot
      from jsonb_to_recordset(coalesce(v_payload -> 'balance_versions', '[]'::jsonb))
        as x(balance_hash text, game_version text, config_snapshot jsonb)
     where balance_hash is not null
       and balance_hash <> ''
    on conflict (balance_hash) do nothing;
    get diagnostics v_balance_versions = row_count;

    -- 2. Bare `{ run_id }` parents for runs this batch mentions but does not start or end,
    --    so a turn/decision foreign key resolves. Insert-only, so it can never blank a row
    --    that is already there.
    insert into telemetry_runs (run_id)
    select distinct on (run_id) run_id
      from jsonb_to_recordset(coalesce(v_payload -> 'run_skeletons', '[]'::jsonb))
        as x(run_id uuid)
     where run_id is not null
    on conflict (run_id) do nothing;
    get diagnostics v_run_skeletons = row_count;


    -- 3. The start half of a run. Updates its own columns (so a start batch that lands
    --    *after* an end-only batch still fills them in) but only while the half is
    --    unsealed, so a replayed start can never overwrite it.
    insert into telemetry_runs (
        run_id, player_anon_id, balance_hash, game_version, is_debug_build,
        ally_lineup, starting_deck, config_snapshot, flags, run_seed,
        player_run_number, started_at, start_received_at
    )
    select distinct on (run_id)
           run_id, player_anon_id, balance_hash, game_version,
           coalesce(is_debug_build, false), coalesce(ally_lineup, '{}'::text[]),
           starting_deck, config_snapshot, coalesce(flags, '{}'::jsonb), run_seed,
           player_run_number, started_at, now()
      from jsonb_to_recordset(coalesce(v_payload -> 'run_starts', '[]'::jsonb)) as x(
        run_id uuid, player_anon_id uuid, balance_hash text, game_version text,
        is_debug_build boolean, ally_lineup text[], starting_deck jsonb,
        config_snapshot jsonb, flags jsonb, run_seed bigint,
        player_run_number int, started_at timestamptz
      )
     where run_id is not null
    on conflict (run_id) do update set
        player_anon_id    = excluded.player_anon_id,
        balance_hash      = excluded.balance_hash,
        game_version      = excluded.game_version,
        is_debug_build    = excluded.is_debug_build,
        ally_lineup       = excluded.ally_lineup,
        starting_deck     = excluded.starting_deck,
        config_snapshot   = excluded.config_snapshot,
        flags             = excluded.flags,
        run_seed          = excluded.run_seed,
        player_run_number = excluded.player_run_number,
        started_at        = excluded.started_at,
        start_received_at = excluded.start_received_at
      where telemetry_runs.start_received_at is null;
    get diagnostics v_run_starts = row_count;

    -- 4. The end half of a run. Same rule on end_received_at. Start and end own disjoint
    --    column sets, so neither direction can blank the other (pinned by rows.test.ts).
    insert into telemetry_runs (
        run_id, was_debug_tainted, abandoned, victory, end_reason, final_wave,
        total_turns, total_decisions, killed_by, ended_at, end_received_at
    )
    select distinct on (run_id)
           run_id, coalesce(was_debug_tainted, false), coalesce(abandoned, false),
           victory, end_reason, final_wave, total_turns, total_decisions,
           killed_by, ended_at, now()
      from jsonb_to_recordset(coalesce(v_payload -> 'run_ends', '[]'::jsonb)) as x(
        run_id uuid, was_debug_tainted boolean, abandoned boolean, victory boolean,
        end_reason text, final_wave int, total_turns int, total_decisions int,
        killed_by text, ended_at timestamptz
      )
     where run_id is not null
    on conflict (run_id) do update set
        was_debug_tainted = excluded.was_debug_tainted,
        abandoned         = excluded.abandoned,
        victory           = excluded.victory,
        end_reason        = excluded.end_reason,
        final_wave        = excluded.final_wave,
        total_turns       = excluded.total_turns,
        total_decisions   = excluded.total_decisions,
        killed_by         = excluded.killed_by,
        ended_at          = excluded.ended_at,
        end_received_at   = excluded.end_received_at
      where telemetry_runs.end_received_at is null;
    get diagnostics v_run_ends = row_count;


    -- 5. The start half of a turn, on the (run_id, turn_number) cell.
    insert into telemetry_turns (
        run_id, turn_number, wave_index, dice_sides, active_enemy_ids,
        ally_hp_pct_start, enemy_hp_pct_start, incoming_intent_damage, threat_ratio,
        intents_json, hand_start_json, start_received_at
    )
    select distinct on (run_id, turn_number)
           run_id, turn_number, wave_index, dice_sides,
           coalesce(active_enemy_ids, '{}'::text[]), ally_hp_pct_start,
           enemy_hp_pct_start, incoming_intent_damage, threat_ratio,
           intents_json, hand_start_json, now()
      from jsonb_to_recordset(coalesce(v_payload -> 'turn_starts', '[]'::jsonb)) as x(
        run_id uuid, turn_number int, wave_index int, dice_sides int,
        active_enemy_ids text[], ally_hp_pct_start real, enemy_hp_pct_start real,
        incoming_intent_damage int, threat_ratio real, intents_json jsonb,
        hand_start_json jsonb
      )
     where run_id is not null
       and turn_number is not null
    on conflict (run_id, turn_number) do update set
        wave_index             = excluded.wave_index,
        dice_sides             = excluded.dice_sides,
        active_enemy_ids       = excluded.active_enemy_ids,
        ally_hp_pct_start      = excluded.ally_hp_pct_start,
        enemy_hp_pct_start     = excluded.enemy_hp_pct_start,
        incoming_intent_damage = excluded.incoming_intent_damage,
        threat_ratio           = excluded.threat_ratio,
        intents_json           = excluded.intents_json,
        hand_start_json        = excluded.hand_start_json,
        start_received_at      = excluded.start_received_at
      where telemetry_turns.start_received_at is null;
    get diagnostics v_turn_starts = row_count;

    -- 6. The end half of a turn, on the same cell.
    insert into telemetry_turns (
        run_id, turn_number, unused_actions, unused_merges, damage_dealt, hp_lost,
        shield_blocked, merges_made, converts_made, player_skills_used,
        player_ultimates_cast, enemy_damage_json, end_received_at
    )
    select distinct on (run_id, turn_number)
           run_id, turn_number, unused_actions, unused_merges, damage_dealt, hp_lost,
           shield_blocked, merges_made, converts_made,
           coalesce(player_skills_used, '{}'::text[]),
           coalesce(player_ultimates_cast, '{}'::text[]),
           enemy_damage_json, now()
      from jsonb_to_recordset(coalesce(v_payload -> 'turn_ends', '[]'::jsonb)) as x(
        run_id uuid, turn_number int, unused_actions int, unused_merges int,
        damage_dealt int, hp_lost int, shield_blocked int, merges_made int,
        converts_made int, player_skills_used text[], player_ultimates_cast text[],
        enemy_damage_json jsonb
      )
     where run_id is not null
       and turn_number is not null
    on conflict (run_id, turn_number) do update set
        unused_actions        = excluded.unused_actions,
        unused_merges         = excluded.unused_merges,
        damage_dealt          = excluded.damage_dealt,
        hp_lost               = excluded.hp_lost,
        shield_blocked        = excluded.shield_blocked,
        merges_made           = excluded.merges_made,
        converts_made         = excluded.converts_made,
        player_skills_used    = excluded.player_skills_used,
        player_ultimates_cast = excluded.player_ultimates_cast,
        enemy_damage_json     = excluded.enemy_damage_json,
        end_received_at       = excluded.end_received_at
      where telemetry_turns.end_received_at is null;
    get diagnostics v_turn_ends = row_count;


    -- 7. The decisions. Insert-only: `event_id` is a UUIDv4 generated once by the client,
    --    so the same decision replayed in a retried batch is the same row, not a new one.
    insert into telemetry_decisions (
        event_id, run_id, turn_number, wave_index, decision_index, decision_type,
        thinking_time_ms, actor_unit_id, skill_id, card_key, card_effective_value,
        card_is_odd, card_merge_rank, offered_skills, offered_card_keys,
        ready_ultimate_skills, active_enemy_ids, intent_max_roll, intent_condition_met,
        intent_ult_imminent, ally_hp_pct_before, enemy_hp_pct_before,
        threat_ratio_before, offered_options, chosen_payload, immediate_outcome,
        recorded_at
    )
    select distinct on (event_id)
           event_id, run_id, turn_number, wave_index, decision_index, decision_type,
           thinking_time_ms, actor_unit_id, skill_id, card_key, card_effective_value,
           card_is_odd, card_merge_rank, coalesce(offered_skills, '{}'::text[]),
           coalesce(offered_card_keys, '{}'::text[]),
           coalesce(ready_ultimate_skills, '{}'::text[]),
           coalesce(active_enemy_ids, '{}'::text[]), intent_max_roll,
           intent_condition_met, intent_ult_imminent, ally_hp_pct_before,
           enemy_hp_pct_before, threat_ratio_before, offered_options, chosen_payload,
           immediate_outcome, coalesce(recorded_at, now())
      from jsonb_to_recordset(coalesce(v_payload -> 'decisions', '[]'::jsonb)) as x(
        event_id uuid, run_id uuid, turn_number int, wave_index int,
        decision_index int, decision_type text, thinking_time_ms int,
        actor_unit_id text, skill_id text, card_key text, card_effective_value int,
        card_is_odd boolean, card_merge_rank smallint, offered_skills text[],
        offered_card_keys text[], ready_ultimate_skills text[], active_enemy_ids text[],
        intent_max_roll int, intent_condition_met boolean, intent_ult_imminent boolean,
        ally_hp_pct_before real, enemy_hp_pct_before real, threat_ratio_before real,
        offered_options jsonb, chosen_payload jsonb, immediate_outcome jsonb,
        recorded_at timestamptz
      )
     where event_id is not null
       and run_id is not null
       and decision_type is not null
    on conflict (event_id) do nothing;
    get diagnostics v_decisions = row_count;

    return jsonb_build_object(
        'balance_versions', v_balance_versions,
        'run_skeletons',    v_run_skeletons,
        'run_starts',       v_run_starts,
        'run_ends',         v_run_ends,
        'turn_starts',      v_turn_starts,
        'turn_ends',        v_turn_ends,
        'decisions',        v_decisions
    );
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Lock the function down.
--
-- Supabase grants EXECUTE on a new function to PUBLIC by default, and PostgREST publishes
-- every public function under /rest/v1/rpc/. If an anon-key holder could call this
-- directly it would bypass every bound in the Edge Function - the 1 MiB body cap, the 500
-- event cap and rows.ts's uuid/size validation - and write straight into the tables. So
-- EXECUTE is revoked from PUBLIC and the API roles and granted only to `service_role`,
-- which is the role the Edge Function connects as.
--
-- Guarded rather than unconditional, exactly like 008: the migration test applies this
-- chain to a plain PostgreSQL that has neither `anon` nor `authenticated` nor
-- `service_role`, and each step is a no-op where the role does not exist.
revoke all on function public.ingest_telemetry_batch(jsonb) from public;

do $$
begin
    if exists (select 1 from pg_roles where rolname = 'anon') then
        execute 'revoke all on function public.ingest_telemetry_batch(jsonb) from anon';
    end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then
        execute 'revoke all on function public.ingest_telemetry_batch(jsonb) from authenticated';
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute 'grant execute on function public.ingest_telemetry_batch(jsonb) to service_role';
    end if;
end $$;

