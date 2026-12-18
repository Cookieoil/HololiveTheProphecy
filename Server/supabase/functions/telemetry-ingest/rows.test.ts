// Unit tests for the pure row-building layer behind the telemetry ingest.
//
// They exist because of one bug class: a run's events are POSTed in batches of at
// most MAX_EVENTS, so one batch can carry only half a run. If either half built a
// whole row, the upsert would blank the other half's columns - an end-only batch
// erasing the balance hash (detaching the run from its balance patch), or a
// start-only batch recording a still-running battle as `victory = false`.
//
// Run with:  node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"

import assert from "node:assert/strict";
import { test } from "node:test";
import {
  boundedJson,
  boundedStr,
  boundedStrList,
  collectBatch,
  decisionRow,
  intOrNull,
  killedByLabel,
  MAX_ID_LENGTH,
  MAX_JSON_CHARS,
  MAX_LIST_ITEMS,
  realOrNull,
  runEndRow,
  runStartRow,
  SCHEMA_VERSION,
  timestampOf,
  turnEndRow,
  turnStartRow,
} from "./rows.ts";
import type { Event } from "./rows.ts";

const RUN_ID = "11111111-2222-3333-4444-555555555555";

const runStarted = (): Event => ({
  type: "run_started",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  player_anon_id: "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
  balance_hash: "hash-a",
  game_version: "0.1.0",
  is_debug_build: false,
  ally_lineup: ["striker", "healer", "buff"],
  decklist: [[2, 7]],
  config: { hand_size: 7 },
  flags: { exp: true },
  run_seed: 4242,
  player_run_number: 3,
  t: 100,
});

const runEnded = (): Event => ({
  type: "run_ended",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  victory: true,
  abandoned: false,
  was_debug_tainted: false,
  end_reason: "final_wave_cleared",
  final_wave: 1,
  total_turns: 5,
  total_decisions: 12,
  killed_by: null,
  t: 200,
});

const turnStarted = (turn: number): Event => ({
  type: "turn_started",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  turn_number: turn,
  wave_index: 0,
  dice_sides: 6,
  active_enemy_ids: ["normal_enemy"],
  metrics: { ally_hp_pct: 0.8, enemy_hp_pct: 1.0, threat_ratio: 0.2, incoming_intent_damage: 3 },
  intents: [{ enemy_id: "normal_enemy" }],
  hand: [{ key: "3" }],
});

const turnEnded = (turn: number): Event => ({
  type: "turn_ended",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  turn_number: turn,
  unused_actions: 1,
  unused_merges: 0,
  outcome: {
    damage_dealt: 9,
    hp_lost: 2,
    shield_gained: 4,
    merges_made: 1,
    converts_made: 0,
    player_skills_used: ["striker_1"],
    player_ultimates_cast: [],
    enemy_damage_events: [{ enemy_id: "normal_enemy" }],
  },
});

const decision = (): Event => ({
  type: "decision",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  turn_number: 0,
  event_id: "99999999-8888-7777-6666-555555555555",
  decision_type: "play_card",
  context: { metrics: { ally_hp_pct: 0.8 } },
  offered: {
    playable_skill_ids: ["striker_1"],
    offered_card_keys: ["3"],
    active_enemy_ids: ["normal_enemy"],
  },
  chosen: { skill_id: "striker_1", card: { key: "3", parity: "odd" } },
  outcome: {},
  t: 150,
});

test("a run start row carries no result column", () => {
  const row = runStartRow(RUN_ID, runStarted());
  assert.equal(row.balance_hash, "hash-a");
  assert.equal(row.run_seed, 4242);
  assert.equal(row.flags && (row.flags as Event).exp, true);
  // The result half must be absent, so an insert-only upsert cannot blank it later.
  for (const column of ["victory", "abandoned", "was_debug_tainted", "end_reason", "ended_at"]) {
    assert.equal(column in row, false, `start row must not own ${column}`);
  }
});

test("a run end row carries no start column", () => {
  const row = runEndRow(RUN_ID, runEnded());
  assert.equal(row.victory, true);
  assert.equal(row.end_reason, "final_wave_cleared");
  // These are the columns the old whole-row upsert used to blank on an end-only batch.
  for (const column of ["balance_hash", "player_anon_id", "run_seed", "flags", "started_at"]) {
    assert.equal(column in row, false, `end row must not own ${column}`);
  }
});

test("an end-only batch never rewrites the run's start columns", () => {
  const rows = collectBatch([runEnded()]);
  assert.equal(rows.runStarts.length, 0);
  assert.equal(rows.runEnds.length, 1);
});

test("a start-only batch never records a result", () => {
  const rows = collectBatch([runStarted()]);
  assert.equal(rows.runStarts.length, 1);
  assert.equal(rows.runEnds.length, 0);
  assert.equal("victory" in rows.runStarts[0], false);
});

test("a batch carrying both halves writes both", () => {
  const rows = collectBatch([runStarted(), runEnded()]);
  assert.equal(rows.runStarts.length, 1);
  assert.equal(rows.runEnds.length, 1);
  assert.equal(rows.balance.length, 1);
});

test("a turn split across two batches keeps both halves", () => {
  const startOnly = collectBatch([turnStarted(0)]);
  assert.equal(startOnly.turnStarts.length, 1);
  assert.equal(startOnly.turnEnds.length, 0);

  const endOnly = collectBatch([turnEnded(0)]);
  assert.equal(endOnly.turnStarts.length, 0);
  assert.equal(endOnly.turnEnds.length, 1);
});

test("a turn's two events merge onto one row", () => {
  const rows = collectBatch([turnStarted(0), turnEnded(0)]);
  assert.equal(rows.turnStarts.length, 1);
  assert.equal(rows.turnEnds.length, 1);
  assert.equal(rows.turnStarts[0].turn_number, 0);
  assert.equal(rows.turnStarts[0].ally_hp_pct_start, 0.8);
  assert.equal(rows.turnEnds[0].turn_number, 0);
  assert.equal(rows.turnEnds[0].damage_dealt, 9);
  // The end half owns no start column, so the merged row keeps the snapshot.
  assert.equal("ally_hp_pct_start" in rows.turnEnds[0], false);
});

test("a turn start row carries no outcome column", () => {
  const row = turnStartRow(RUN_ID, turnStarted(0));
  assert.equal(row.dice_sides, 6);
  assert.equal("damage_dealt" in row, false);
  assert.equal("unused_actions" in row, false);
});

test("a turn end row carries no start column", () => {
  const row = turnEndRow(RUN_ID, turnEnded(0));
  assert.equal(row.damage_dealt, 9);
  assert.equal("ally_hp_pct_start" in row, false);
  assert.equal("hand_start_json" in row, false);
});

test("events from another schema version are ignored", () => {
  const rows = collectBatch([
    { ...runStarted(), schema_version: 99 },
    { ...decision(), schema_version: 99 },
  ]);
  assert.equal(rows.runStarts.length, 0);
  assert.equal(rows.runEnds.length, 0);
  assert.equal(rows.decisions.length, 0);
});

test("a batch reports why each event was dropped", () => {
  const rows = collectBatch([
    { ...runStarted(), schema_version: 99 },
    { ...runStarted(), run_id: "not-a-uuid" },
    { ...decision(), event_id: "nope" },
    { ...runStarted(), type: "run_endedd" },
    runStarted(),
  ]);

  // One of each reason, and the valid event still lands: a drop is counted, never fatal. The
  // count is the only place a client/server schema drift is visible - every response is 200.
  assert.deepEqual(rows.dropped, { malformed: 0, schema: 1, runId: 1, eventId: 1, type: 1 });
  assert.equal(rows.runStarts.length, 1);
});

test("a clean batch reports no drops", () => {
  const rows = collectBatch([runStarted(), turnStarted(0), turnEnded(0), runEnded(), decision()]);
  assert.deepEqual(rows.dropped, { malformed: 0, schema: 0, runId: 0, eventId: 0, type: 0 });
});

test("a null element is counted as malformed, not thrown on", () => {
  // `{"events": [null]}` is valid JSON; reading `schema_version` off the null would throw a
  // TypeError and answer a 400-shaped batch with an unhandled 500.
  const rows = collectBatch([null as unknown as Event, runStarted()]);
  assert.equal(rows.dropped.malformed, 1);
  assert.equal(rows.runStarts.length, 1);
});

test("an array in flags is replaced with the empty object the column expects", () => {
  // `typeof [] === "object"`, so an array would pass a naive check while the analytics views
  // read the column as an object (`flags -> 'experiment'`).
  const row = runStartRow(RUN_ID, { ...runStarted(), flags: ["not", "an", "object"] });
  assert.deepEqual(row.flags, {});
});

test("wave_started is a known type, not an unknown one", () => {
  // The client emits it (Managers/TelemetryManager.gd) and the schema has no columns for it,
  // so it is dropped without being reported - otherwise every run would log a false drop.
  const rows = collectBatch([
    { type: "wave_started", schema_version: SCHEMA_VERSION, run_id: RUN_ID },
  ]);
  assert.equal(rows.dropped.type, 0);
  // It writes nothing, so it must not leave a parent row for a child that never arrives.
  assert.deepEqual(rows.runSkeletons, []);
});

test("a decision carries its event id and the offered set", () => {
  const rows = collectBatch([decision()]);
  assert.equal(rows.decisions.length, 1);
  assert.equal(rows.decisions[0].event_id, "99999999-8888-7777-6666-555555555555");
  assert.equal(rows.decisions[0].decision_type, "play_card");
  assert.deepEqual(rows.decisions[0].offered_skills, ["striker_1"]);
  assert.equal(rows.decisions[0].card_is_odd, true);
});

test("a turn-only batch produces the run skeleton its rows point at", () => {
  // No run_started and no run_ended in this batch: telemetry_turns.run_id would have
  // nothing to reference, so the parent key is inserted first (see writesFor).
  const rows = collectBatch([turnStarted(0), decision()]);
  assert.deepEqual(rows.runSkeletons, [{ run_id: RUN_ID }]);
  assert.equal(rows.runStarts.length, 0);
  assert.equal(rows.runEnds.length, 0);
});

test("a batch that starts or ends the run needs no skeleton", () => {
  // Those writes create the row themselves, so a skeleton would only add a no-op insert.
  assert.equal(collectBatch([runStarted()]).runSkeletons.length, 0);
  assert.equal(collectBatch([runEnded()]).runSkeletons.length, 0);
  assert.equal(collectBatch([runStarted(), runEnded(), turnStarted(0)]).runSkeletons.length, 0);
});

test("sub_prompts travel with the offer, at the path the views read", () => {
  // v_target_priority reads `offered_options -> 'sub_prompts'`, while the recorder writes
  // `sub_prompts` beside `offered` - dropping the sibling left that view empty.
  const prompt = {
    prompt: "pick_target",
    candidates: [{ unit_id: "boss_enemy" }],
    picked: [{ unit_id: "boss_enemy" }],
  };
  const row = decisionRow({ ...decision(), sub_prompts: [prompt] });
  const offered = row.offered_options as Event;

  assert.deepEqual(offered.sub_prompts, [prompt]);
  // ...and the offered set is still there beside it.
  assert.deepEqual(offered.playable_skill_ids, ["striker_1"]);
});

test("a decision with no prompts keeps an empty list, never a missing key", () => {
  const offered = decisionRow(decision()).offered_options as Event;
  assert.deepEqual(offered.sub_prompts, []);
});

test("a decision with neither an offer nor prompts stores nothing", () => {
  const bare: Event = {
    type: "decision",
    schema_version: SCHEMA_VERSION,
    run_id: RUN_ID,
    event_id: "eeeeeeee-0000-0000-0000-000000000000",
  };
  assert.equal(decisionRow(bare).offered_options, null);
});

test("a timestamp is stored as the ISO-8601 string a timestamptz column takes", () => {
  // The recorder stamps `t` with unix seconds (a float); a JSON number handed to a
  // timestamptz column's input function is rejected, so it must travel as ISO-8601.
  assert.equal(runStartRow(RUN_ID, runStarted()).started_at, new Date(100 * 1000).toISOString());
  assert.equal(runEndRow(RUN_ID, runEnded()).ended_at, new Date(200 * 1000).toISOString());
  assert.equal(decisionRow(decision()).recorded_at, new Date(150 * 1000).toISOString());
});

test("an event whose run id is not a uuid is dropped", () => {
  // run_id is a uuid column: a malformed one is a Postgres error (22P02), which reaches
  // the client as a 500 it retries forever - dropped at the door instead.
  const rows = collectBatch([{ ...runStarted(), run_id: "not-a-uuid" }]);
  assert.equal(rows.runStarts.length, 0);
  assert.equal(rows.runSkeletons.length, 0);
  assert.equal(rows.balance.length, 0);
});

test("a decision whose event id is not a uuid is dropped", () => {
  const rows = collectBatch([{ ...decision(), event_id: "nope" }]);
  assert.equal(rows.decisions.length, 0);
});

test("a non-uuid player id is nulled rather than sent to a uuid column", () => {
  const row = runStartRow(RUN_ID, { ...runStarted(), player_anon_id: "not-a-uuid" });
  assert.equal(row.player_anon_id, null);
  // ...and the rest of the start row is untouched.
  assert.equal(row.balance_hash, "hash-a");
});

test("a json field larger than the cap is dropped, not stored", () => {
  const huge = { blob: "x".repeat(MAX_JSON_CHARS + 1) };
  assert.equal(decisionRow({ ...decision(), chosen: huge }).chosen_payload, null);
  assert.equal(runStartRow(RUN_ID, { ...runStarted(), config: huge }).config_snapshot, null);
});

test("an over-long id-like string is capped before it reaches the column", () => {
  const long = "x".repeat(MAX_ID_LENGTH + 50);

  const start = runStartRow(RUN_ID, { ...runStarted(), balance_hash: long, game_version: long });
  assert.equal((start.balance_hash as string).length, MAX_ID_LENGTH);
  assert.equal((start.game_version as string).length, MAX_ID_LENGTH);

  const ended = runEndRow(RUN_ID, { ...runEnded(), end_reason: long });
  assert.equal((ended.end_reason as string).length, MAX_ID_LENGTH);

  const row = decisionRow({
    ...decision(),
    decision_type: long,
    chosen: { skill_id: long, target_ally_id: long },
  });
  assert.equal((row.decision_type as string).length, MAX_ID_LENGTH);
  assert.equal((row.skill_id as string).length, MAX_ID_LENGTH);
  assert.equal((row.actor_unit_id as string).length, MAX_ID_LENGTH);
});

test("the balance_versions row is bounded like the run row it accompanies", () => {
  // balance_versions repeats the run's balance_hash / game_version / config, and the two
  // tables join on balance_hash - so the cap has to be applied in both places, or the
  // pair disagrees (and a hostile config lands unbounded in a table nothing capped).
  const rows = collectBatch([{
    ...runStarted(),
    balance_hash: "h".repeat(MAX_ID_LENGTH + 10),
    config: { blob: "x".repeat(MAX_JSON_CHARS + 1) },
  }]);

  assert.equal(rows.balance.length, 1);
  assert.equal((rows.balance[0].balance_hash as string).length, MAX_ID_LENGTH);
  assert.equal(rows.balance[0].config_snapshot, null);
  // The foreign key the two writes are joined by must still match.
  assert.equal(rows.runStarts[0].balance_hash, rows.balance[0].balance_hash);
});

test("every bounded json column drops an oversized payload", () => {
  const huge = { blob: "x".repeat(MAX_JSON_CHARS + 1) };

  const start = turnStartRow(RUN_ID, { ...turnStarted(0), intents: [huge], hand: [huge] });
  assert.equal(start.intents_json, null);
  assert.equal(start.hand_start_json, null);

  const end = turnEndRow(RUN_ID, { ...turnEnded(0), outcome: { enemy_damage_events: [huge] } });
  assert.equal(end.enemy_damage_json, null);

  assert.equal(decisionRow({ ...decision(), offered: huge, sub_prompts: [huge] }).offered_options, null);
});

test("an oversized flags blob keeps the empty object the column's default expects", () => {
  // flags is `jsonb not null default '{}'`, so dropping it to null would fail the insert
  // rather than leaving the client's flags off the row.
  const row = runStartRow(RUN_ID, { ...runStarted(), flags: { blob: "x".repeat(MAX_JSON_CHARS + 1) } });
  assert.deepEqual(row.flags, {});
});

test("a timestamp that cannot be a real date is null, never a thrown RangeError", () => {
  // `t` comes from whoever holds the anon key, and a finite number can still sit outside
  // Date's range - where toISOString() throws, turning one bad field into a 500 for the
  // whole batch (which the client then retries forever).
  assert.equal(timestampOf(1e20), null);
  assert.equal(timestampOf(-1e20), null);
  assert.equal(timestampOf(Number.NaN), null);
  assert.equal(timestampOf(Number.POSITIVE_INFINITY), null);
  assert.equal(timestampOf(""), null);
  assert.equal(timestampOf(null), null);
  assert.equal(timestampOf(undefined), null);
});

test("an ISO-8601 string is passed through untouched", () => {
  const iso = "2026-01-01T00:00:00.000Z";
  assert.equal(timestampOf(iso), iso);
  assert.equal(runEndRow(RUN_ID, { ...runEnded(), t: iso }).ended_at, iso);
});

test("fractional unix seconds keep their millisecond precision", () => {
  // Time.get_unix_time_from_system() is a float, so `t` is almost never a whole second.
  assert.equal(timestampOf(1700000000.125), "2023-11-14T22:13:20.125Z");
  assert.equal(
    runStartRow(RUN_ID, { ...runStarted(), t: 1700000000.125 }).started_at,
    "2023-11-14T22:13:20.125Z",
  );
});

test("a turn number that is not a number falls back to the sentinel, not NaN", () => {
  // JSON numbers parse as floats and a hostile body can send a string: neither may leak
  // NaN into an int column.
  assert.equal(turnStartRow(RUN_ID, { ...turnStarted(0), turn_number: Number.NaN }).turn_number, -1);
  assert.equal(turnEndRow(RUN_ID, { ...turnEnded(0), turn_number: "later" }).turn_number, -1);
  assert.equal(turnEndRow(RUN_ID, { ...turnEnded(0), turn_number: Number.POSITIVE_INFINITY }).turn_number, -1);
  assert.equal(decisionRow({ ...decision(), turn_number: Number.NaN }).turn_number, 0);
});

test("a malformed event is dropped without disturbing the rest of the batch", () => {
  const rows = collectBatch([
    { ...runStarted(), run_id: "not-a-uuid" },
    { ...decision(), event_id: "nope" },
    runStarted(),
    decision(),
  ]);

  assert.equal(rows.runStarts.length, 1);
  assert.equal(rows.decisions.length, 1);
  assert.equal(rows.runSkeletons.length, 0);
  assert.equal(rows.runStarts[0].run_id, RUN_ID);
  assert.equal(rows.decisions[0].event_id, "99999999-8888-7777-6666-555555555555");
});

test("a dropped decision leaves no orphan skeleton behind", () => {
  // The decision is skipped before its run is recorded as referenced, so a batch of
  // nothing but malformed decisions makes no write at all - no parent row inserted for
  // a child that will never arrive.
  const rows = collectBatch([{ ...decision(), event_id: "nope" }]);
  assert.equal(rows.runSkeletons.length, 0);
  assert.equal(rows.decisions.length, 0);
});

test("no row carries received_at: the stamp belongs to the database, not the client", () => {
  // 007 declares `received_at ... default now()`, and the ingest must never name the
  // column - an upsert's DO UPDATE would otherwise let a client overwrite the one
  // timestamp the server controls.
  const spoof = { received_at: "1999-01-01T00:00:00.000Z" };
  const rows = [
    runStartRow(RUN_ID, { ...runStarted(), ...spoof }),
    runEndRow(RUN_ID, { ...runEnded(), ...spoof }),
    turnStartRow(RUN_ID, { ...turnStarted(0), ...spoof }),
    turnEndRow(RUN_ID, { ...turnEnded(0), ...spoof }),
    decisionRow({ ...decision(), ...spoof }),
  ];
  for (const row of rows) {
    assert.equal("received_at" in row, false, "received_at is the database's clock");
  }

  // The batch path builds the same rows, so the field cannot slip through it either.
  const batch = collectBatch([{ ...runStarted(), ...spoof }, { ...decision(), ...spoof }]);
  for (const row of [...batch.balance, ...batch.runStarts, ...batch.runEnds, ...batch.decisions]) {
    assert.equal("received_at" in row, false, "received_at is the database's clock");
  }
});

test("an integer column with a float or out-of-range value is nulled, not sent to Postgres", () => {
  // `int` / `smallint` / `bigint` reject 1.5, 2^40 and "many" with 22P02/22003, which
  // reaches the client as a 500 it retries forever - so the value is dropped here.
  assert.equal(runEndRow(RUN_ID, { ...runEnded(), final_wave: 1.5 }).final_wave, null);
  assert.equal(runEndRow(RUN_ID, { ...runEnded(), total_turns: 2 ** 40 }).total_turns, null);
  assert.equal(runEndRow(RUN_ID, { ...runEnded(), total_decisions: "many" }).total_decisions, null);
  assert.equal(
    runStartRow(RUN_ID, { ...runStarted(), player_run_number: -1.5 }).player_run_number,
    null,
  );
  // A whole number typed as a JSON float is still an integer, and is kept.
  assert.equal(runEndRow(RUN_ID, { ...runEnded(), total_turns: 5.0 }).total_turns, 5);
  // intOrNull is the shared rule: a string that is a number is coerced, a bad one is null.
  assert.equal(intOrNull("42"), 42);
  assert.equal(intOrNull("4.2"), null);
});

test("a bigint seed inside the safe range survives; one past it is dropped", () => {
  assert.equal(runStartRow(RUN_ID, { ...runStarted(), run_seed: 4242 }).run_seed, 4242);
  assert.equal(
    runStartRow(RUN_ID, { ...runStarted(), run_seed: Number.MAX_SAFE_INTEGER + 2 }).run_seed,
    null,
  );
});

test("a merge rank past the smallint range is dropped", () => {
  const over = decisionRow({
    ...decision(),
    chosen: { skill_id: "s", card: { key: "3", merge_rank: 70000 } },
  });
  assert.equal(over.card_merge_rank, null);
  const ok = decisionRow({
    ...decision(),
    chosen: { skill_id: "s", card: { key: "3", merge_rank: 1 } },
  });
  assert.equal(ok.card_merge_rank, 1);
});

test("a real column drops NaN and Infinity but keeps a genuine float", () => {
  const nan = turnStartRow(RUN_ID, { ...turnStarted(0), metrics: { ally_hp_pct: Number.NaN } });
  assert.equal(nan.ally_hp_pct_start, null);
  const inf = turnStartRow(RUN_ID, {
    ...turnStarted(0),
    metrics: { threat_ratio: Number.POSITIVE_INFINITY },
  });
  assert.equal(inf.threat_ratio, null);
  const real = turnStartRow(RUN_ID, { ...turnStarted(0), metrics: { threat_ratio: 0.25 } });
  assert.equal(real.threat_ratio, 0.25);
  assert.equal(realOrNull("0.5"), 0.5);
  assert.equal(realOrNull(Number.NaN), null);
});

test("a timestamp string the parser cannot read is dropped, a real one is normalised", () => {
  assert.equal(timestampOf("not-a-date"), null);
  assert.equal(runEndRow(RUN_ID, { ...runEnded(), t: "yesterday" }).ended_at, null);
  // A parseable but non-ISO shape travels as ISO, the one form Postgres coerces cleanly.
  assert.equal(timestampOf("2026-01-01T00:00:00Z"), "2026-01-01T00:00:00.000Z");
});

test("an array column caps its length and keeps only id-like entries", () => {
  const long = Array.from({ length: MAX_LIST_ITEMS + 20 }, (_v, index) => `enemy_${index}`);
  const capped = turnStartRow(RUN_ID, { ...turnStarted(0), active_enemy_ids: long });
  assert.equal((capped.active_enemy_ids as string[]).length, MAX_LIST_ITEMS);

  const mixed = turnStartRow(RUN_ID, {
    ...turnStarted(0),
    active_enemy_ids: ["a", { nope: true }, 7, null],
  });
  assert.deepEqual(mixed.active_enemy_ids, ["a", "7"]);
  assert.equal(boundedStrList("not-an-array").length, 0);
});

test("killed_by ids are capped like every other id-like string", () => {
  const label = killedByLabel({
    kind: "enemy_skill",
    source_unit_id: "x".repeat(500),
    source_skill_id: "ult",
  }) as string;
  assert.equal(label.split(" / ")[0].length, MAX_ID_LENGTH);
  assert.equal(killedByLabel({ kind: "status", status_id: "poison" }), "status: poison");
});

test("two turn numbers that both coerce to the sentinel merge onto one row", () => {
  // The upsert onto telemetry_turns is ON CONFLICT (run_id, turn_number) DO UPDATE, so a
  // batch that writes the same (run_id, turn_number) twice fails with 21000 ("cannot
  // affect row a second time"), which the client retries forever. turn_number is coerced
  // to the -1 sentinel when it is not an integer, so the dedup key must use the same
  // coercion as the row writer - keying on the raw value would split 1.5 and "later" into
  // two cells that both write -1.
  const rows = collectBatch([
    { ...turnStarted(0), turn_number: 1.5 },
    { ...turnStarted(1), turn_number: "later" },
  ]);
  assert.equal(rows.turnStarts.length, 1);
  assert.equal(rows.turnStarts[0].turn_number, -1);
});

test("a run id that arrives in another case is the same run, not a second row", () => {
  // Postgres normalises a uuid, so `11111111-...` and `11111111-...` upper-cased are one
  // row - but a JS Map keys on the raw string, so two case variants would emit one upsert
  // touching the same row twice (21000). The id is lower-cased to make them one key.
  const rows = collectBatch([
    { ...runStarted(), run_id: RUN_ID.toUpperCase() },
    { ...runStarted(), run_id: RUN_ID, player_run_number: 9 },
  ]);
  assert.equal(rows.runStarts.length, 1);
  assert.equal(rows.runStarts[0].run_id, RUN_ID);
  assert.equal(rows.runStarts[0].player_run_number, 9);
});

test("a decision id is lower-cased so case variants cannot collide on the primary key", () => {
  const mixed = decisionRow({ ...decision(), event_id: "99999999-8888-7777-6666-555555555555".toUpperCase() });
  assert.equal(mixed.event_id, "99999999-8888-7777-6666-555555555555");
  assert.equal(mixed.run_id, RUN_ID);
});

test("a blank string for a real column is null, not a silent zero", () => {
  // `Number("")` is 0, so an empty string would record an unknown metric as 0.0.
  assert.equal(realOrNull(""), null);
  assert.equal(realOrNull("   "), null);
  assert.equal(realOrNull("0"), 0);
  assert.equal(turnStartRow(RUN_ID, { ...turnStarted(0), metrics: { ally_hp_pct: "" } }).ally_hp_pct_start, null);
});

test("a real past the float4 range is dropped, not sent to a column that would reject it", () => {
  // `real` is float4: 1e100 overflows it and 1e-300 underflows it, and Postgres answers
  // both with 22003 - a 500 the client retries forever. The boundary itself still lands.
  assert.equal(realOrNull(1e100), null);
  assert.equal(realOrNull(-1e100), null);
  assert.equal(realOrNull(1e-300), null);
  assert.equal(realOrNull(3.4028234663852886e38), 3.4028234663852886e38);
  assert.equal(realOrNull(0), 0);
  assert.equal(
    turnStartRow(RUN_ID, { ...turnStarted(0), metrics: { threat_ratio: 1e100 } }).threat_ratio,
    null,
  );
});

test("a year outside PostgreSQL's range is dropped, not written as a signed year", () => {
  // Date spans years -271821..275760 and toISOString() signs anything outside 0001-9999
  // (`-004368-...`, `+274493-...`), while a `timestamptz` input rejects a signed year with
  // 22007 - again a 500 the client retries forever.
  assert.equal(timestampOf(-200000000000), null);
  assert.equal(timestampOf(8600000000000), null);
  assert.equal(timestampOf(-62135596800), "0001-01-01T00:00:00.000Z");
  assert.equal(timestampOf(253402300799.999), "9999-12-31T23:59:59.999Z");
  assert.equal(runStartRow(RUN_ID, { ...runStarted(), t: -200000000000 }).started_at, null);
});

test("a timestamp that is not a number or a string is dropped, not coerced to 1970", () => {
  // `Number(false)` and `Number([])` are both 0, so the old `num()` path stamped
  // 1970-01-01T00:00:00.000Z for a malformed `t` - a fabricated time the retention windows
  // and the replay ordering then read as real. `intOrNull`/`realOrNull` refuse the same input.
  assert.equal(timestampOf(false), null);
  assert.equal(timestampOf(true), null);
  assert.equal(timestampOf([]), null);
  assert.equal(timestampOf({}), null);
  assert.equal(timestampOf("   "), null);
  assert.equal(runStartRow(RUN_ID, { ...runStarted(), t: false }).started_at, null);
  assert.equal(timestampOf(0), "1970-01-01T00:00:00.000Z");
  assert.equal(timestampOf("2026-01-01T00:00:00Z"), "2026-01-01T00:00:00.000Z");
});

test("a NUL byte never reaches a text or jsonb column", () => {
  // JSON.parse produces a real NUL from a `"\u0000"` escape in the client's body, and
  // Postgres refuses one inside `text` or `jsonb` with 22P05 - the batch's 500.
  assert.equal(boundedStr("a\u0000b"), "ab");
  assert.deepEqual(boundedJson({ a: "x\u0000y", "\u0000k": [1, "z\u0000"] }), {
    a: "xy",
    k: [1, "z"],
  });

  const start = runStartRow(RUN_ID, {
    ...runStarted(),
    game_version: "0.1\u0000.0",
    config: { hand_size: 7, note: "n\u0000" },
    flags: { exp: true, "bad\u0000": true },
  });
  assert.equal(start.game_version, "0.1.0");
  assert.deepEqual(start.config_snapshot, { hand_size: 7, note: "n" });
  assert.deepEqual(start.flags, { exp: true, bad: true });
  assert.equal(JSON.stringify(start).includes("\\u0000"), false);

  const plain = decisionRow({ ...decision(), chosen: { skill_id: "s\u0000kill" } });
  assert.equal(plain.skill_id, "skill");
});

test("an unpaired surrogate never reaches a text or jsonb column", () => {
  // `"\ud800"` is valid RFC-8259 JSON, so `JSON.parse` hands it through and `stringify`
  // re-emits the escape - and PostgreSQL refuses an unpaired surrogate with 22P05, exactly
  // like a NUL. A real pair (an emoji) must survive untouched.
  const lone = "bad\ud800str";
  assert.equal(boundedStr(lone).isWellFormed(), true);
  assert.equal(boundedStr(lone).includes("\ud800"), false);

  const repaired = boundedJson({ s: lone, "k\ud800": "v\ud800" });
  assert.equal(JSON.stringify(repaired).isWellFormed(), true);
  assert.equal(JSON.stringify(repaired).includes("\\ud800"), false);

  const pair = "\u{1F600}";
  assert.deepEqual(boundedJson({ s: pair }), { s: pair });
  assert.equal(boundedStr(pair), pair);
});

test("the id cap cannot leave half a surrogate pair", () => {
  // `slice()` counts UTF-16 units, so a 4-byte character straddling MAX_ID_LENGTH used to
  // come out as a lone high surrogate - a 22P05 the client would retry forever.
  const straddle = "a".repeat(MAX_ID_LENGTH - 1) + "\u{1F600}";
  const capped = boundedStr(straddle);
  assert.equal(capped.length, MAX_ID_LENGTH);
  assert.equal(capped.isWellFormed(), true);
  assert.equal(JSON.stringify(capped).includes("\\ud83d"), false);
});

test("a deeply nested json value is dropped instead of overflowing the stack", () => {
  // MAX_JSON_CHARS does not bound depth, and a recursive walk of a deep value throws
  // RangeError - so the copy is iterative and refuses past MAX_JSON_DEPTH. 40 levels is
  // what separates the two: `JSON.stringify` handles it, `sanitizeJson` refuses it.
  const nest = (depth: number): unknown => {
    let node: unknown = "x\u0000y";
    for (let level = 0; level < depth; level += 1) node = level % 2 === 0 ? [node] : { n: node };
    return node;
  };
  assert.equal(boundedJson(nest(40)), null);
  assert.deepEqual(boundedJson(nest(4)), { n: [{ n: ["xy"] }] });
});

test("a deep payload with nothing to repair is still refused", () => {
  // The depth cap used to live only in the copy, and the copy only runs when a NUL or a lone
  // surrogate forces it - so a clean 16 000-deep payload sailed through the fast path: 32 000
  // characters, inside MAX_JSON_CHARS, and PostgreSQL answers 54001 (`max_stack_depth`, which
  // the client reads as a transient 500 and retries forever). Measured on PG 19: 14 000
  // accepted, 16 000 refused.
  const nest = (depth: number, leaf: unknown): unknown => {
    let node: unknown = leaf;
    for (let level = 0; level < depth; level += 1) node = level % 2 === 0 ? [node] : { n: node };
    return node;
  };
  assert.equal(boundedJson(nest(33, "clean")), null);
  assert.equal(boundedJson(nest(16000, "clean")), null);
  assert.deepEqual(boundedJson(nest(4, "clean")), { n: [{ n: ["clean"] }] });

  // The edge is exact and shared with the repaired path: 32 containers survive, 33 do not,
  // whether or not a NUL forces the copy.
  assert.notEqual(boundedJson(nest(32, "clean")), null);
  assert.notEqual(boundedJson(nest(32, "x\u0000y")), null);
  assert.equal(boundedJson(nest(33, "x\u0000y")), null);

  // A bracket inside a string literal is text, not nesting, and an escaped quote cannot end it.
  const brackets = "[[[".repeat(200);
  assert.deepEqual(boundedJson({ s: brackets }), { s: brackets });
  const quoted = '"' + brackets;
  assert.deepEqual(boundedJson({ s: quoted }), { s: quoted });

  // A string ending in a backslash serialises as `\\` before its closing quote; reading that
  // run as one escape would swallow the quote and hide every bracket after it.
  assert.equal(boundedJson({ a: "\\", deep: nest(33, "clean") }), null);
  assert.notEqual(boundedJson({ a: "\\", deep: nest(31, "clean") }), null);
});

test("a literal backslash-u0000 is not a NUL byte and is kept without a copy", () => {
  // The escape scan runs over serialised text, where a client's own `"\u0000"` (six
  // printable characters) looks like the NUL escape unless an escaped backslash is read as
  // what it is. The reference check is the point: a false positive costs a whole-tree copy.
  const literal = { s: "\\u0000", t: "\\\\ud800" };
  assert.strictEqual(boundedJson(literal), literal);
  assert.deepEqual(boundedJson({ s: literal.s }), { s: literal.s });
});

test("a __proto__ key survives the copy as an own property", () => {
  // `target["__proto__"] = ...` invokes the prototype setter: the key vanishes from the
  // payload and every downstream property read answers from the injected object.
  const payload = JSON.parse('{"__proto__":{"a":1},"x":"\\u0000"}') as Record<string, unknown>;
  const copy = boundedJson(payload) as Record<string, unknown>;
  assert.equal(Object.prototype.hasOwnProperty.call(copy, "__proto__"), true);
  assert.equal(JSON.stringify(copy), '{"__proto__":{"a":1},"x":""}');
  assert.equal((copy as { a?: number }).a, undefined);
  assert.equal(Object.getPrototypeOf(copy), Object.prototype);

  const scrubbed = boundedJson(JSON.parse('{"__pro\\u0000to__":{"a":1}}')) as Record<string, unknown>;
  assert.equal(Object.prototype.hasOwnProperty.call(scrubbed, "__proto__"), true);
  assert.equal((scrubbed as { a?: number }).a, undefined);
});
