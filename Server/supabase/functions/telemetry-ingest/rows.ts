// Pure row-building layer behind the telemetry-ingest Edge Function.
//
// It is separate from index.ts (which owns Deno, HTTP and the Supabase client) for
// the same reason Tools/CodeIndexParser.gd is separate from Tools/gen_code_index.gd:
// turning an event into a database row is the part with the rules in it, so it is a
// pure function of its input and can be unit tested with no server and no network.
//
// The rule that matters: a run's events are POSTed in batches of at most MAX_EVENTS,
// so one batch can carry only the `run_started` half of a run while a later batch
// carries only its `run_ended` half. Each half therefore writes *only the columns it
// owns*. Writing a whole row from either half would blank the other half's columns on
// conflict - a batch carrying `run_ended` alone would erase the run's balance hash,
// seed, flags and player id, detaching it from its balance patch, and a batch
// carrying `run_started` alone would record `victory = false` for a battle that is
// still being played (which is how `v_flag_cohorts` tells a finished run from an
// abandoned one).
//
// Run with:  node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"
//
// It also bounds untrusted input: the anon key ships in the client, so anyone can POST
// to the endpoint. Id-like strings are capped (MAX_ID_LENGTH), a JSONB field that
// serialises larger than MAX_JSON_CHARS is dropped, and an event whose `run_id` or
// `event_id` is not a uuid is skipped here rather than sent to a uuid column - where
// Postgres would answer 22P02, which reaches the client as a 500, which it reads as
// transient and retries forever, starving every run queued behind it. The same rule covers
// the three inputs a `real`/`timestamptz`/`jsonb` column rejects with 22003, 22007 and
// 22P05: a float outside the column's range, a year outside 0001-9999, and a NUL byte.

export const SCHEMA_VERSION = 1;
export const MAX_EVENTS = 500;
/** Longest an id-like string may be, so a hostile client cannot park a novel in a row. */
export const MAX_ID_LENGTH = 128;
/** Longest a JSONB field may serialise to, so one event cannot bloat a row (or its TOAST). */
export const MAX_JSON_CHARS = 65536;
/** Most entries one text[] column may hold, so a hostile list cannot grow a row without bound. */
export const MAX_LIST_ITEMS = 64;

export type Event = Record<string, unknown>;
export type Row = Record<string, unknown>;

export const num = (value: unknown, fallback = 0): number => {
  if (typeof value === "number") return Number.isFinite(value) ? value : fallback;
  const coerced = Number(value);
  return Number.isFinite(coerced) ? coerced : fallback;
};

export const bool = (value: unknown, fallback = false): boolean =>
  typeof value === "boolean" ? value : fallback;

export const str = (value: unknown, fallback = ""): string =>
  typeof value === "string" ? value : fallback;

export const obj = (value: unknown): Record<string, unknown> =>
  value && typeof value === "object" && !Array.isArray(value)
    ? value as Record<string, unknown>
    : {};

export const list = (value: unknown): unknown[] => (Array.isArray(value) ? value : []);

/** A NUL byte is 22P05 for a `text` or `jsonb` value, so no string built here keeps one. */
const NUL = /\u0000/g;

/**
 * What a serialised body can carry that a `jsonb` or `text` column refuses with 22P05: a
 * NUL, or an unpaired UTF-16 surrogate (`"\ud800"` is valid JSON and invalid UTF-8). The
 * text scan is the cheap question - the tree is only copied when one is actually there.
 *
 * The backslash parity is what separates the two: an escape is real only after an even run
 * of backslashes, so a client's literal `"\\u0000"` text (one escaped backslash) stays on
 * the fast path while `"\\" + "\u0000"` is still caught.
 */
const UNSENDABLE_ESCAPE = /(?<!\\)(?:\\\\)*\\u(?:0000|[dD][89a-fA-F][0-9a-fA-F]{2})/;

/** How deep a JSON value may nest before it is dropped instead of copied. */
const MAX_JSON_DEPTH = 32;

/**
 * Whether a serialised JSON text nests past `max` containers, answered without parsing it.
 *
 * The repair below is the slow path, so the depth cap has to hold on the fast one too: a
 * clean payload of 16 000 nested arrays is 32 000 characters - inside MAX_JSON_CHARS, no
 * NUL, no lone surrogate - and `jsonb_in` refuses it with 54001 (`max_stack_depth`, measured
 * on PostgreSQL 19: 14 000 accepted, 16 000 refused), which is the batch's 500 and the
 * client's endless retry. Brackets inside a string literal are not nesting, so the scan
 * tracks quotes and the backslashes that escape them.
 */
export const exceedsJsonDepth = (serialized: string, max: number): boolean => {
  let depth = 0;
  let inString = false;
  let escaped = false;
  for (let index = 0; index < serialized.length; index += 1) {
    const char = serialized[index];
    if (inString) {
      if (escaped) escaped = false;
      else if (char === "\\") escaped = true;
      else if (char === '"') inString = false;
    } else if (char === '"') {
      inString = true;
    } else if (char === "{" || char === "[") {
      depth += 1;
      if (depth > max) return true;
    } else if (char === "}" || char === "]") {
      depth -= 1;
    }
  }
  return false;
};

/** Whether a JSON-shaped value could be stored, and the copy that can be. */
type Sanitized = { ok: true; value: unknown } | { ok: false };

/**
 * Defines an own data property, never the inherited accessor: a parsed key of `__proto__`
 * (or one that scrubs to it) would otherwise set the prototype, vanish from the payload and
 * hand the inherited value to every `in`/property read downstream.
 */
const setOwn = (target: Record<string, unknown>, key: string, value: unknown): void => {
  Object.defineProperty(target, key, { value, writable: true, enumerable: true, configurable: true });
};

/**
 * A copy of a JSON-shaped value whose strings a `jsonb` column can store: NUL stripped, an
 * unpaired surrogate replaced, object keys included.
 *
 * Iterative and depth-capped on purpose. A body under MAX_JSON_CHARS can still nest 12,000
 * levels deep, and a recursive walk of that overflows the stack; nothing this pipeline sends
 * nests past a handful, so a deeper value is dropped rather than walked.
 */
const sanitizeJson = (root: unknown): Sanitized => {
  const scrub = (text: string): string => text.replace(NUL, "").toWellFormed();
  if (typeof root === "string") return { ok: true, value: scrub(root) };
  if (root === null || typeof root !== "object") return { ok: true, value: root };

  const rootTarget: unknown[] | Record<string, unknown> = Array.isArray(root) ? [] : {};
  const queue: Array<{ source: object; target: unknown[] | Record<string, unknown>; depth: number }> = [
    { source: root, target: rootTarget, depth: 1 },
  ];
  while (queue.length > 0) {
    const frame = queue.pop() as { source: object; target: unknown[] | Record<string, unknown>; depth: number };
    if (frame.depth > MAX_JSON_DEPTH) return { ok: false };
    const source = frame.source;
    if (Array.isArray(source)) {
      const items: unknown[] = source;
      const target = frame.target as unknown[];
      for (let index = 0; index < items.length; index += 1) {
        const item = items[index];
        target[index] = typeof item === "string" ? scrub(item) : item;
        if (item !== null && typeof item === "object") {
          const child: unknown[] | Record<string, unknown> = Array.isArray(item) ? [] : {};
          target[index] = child;
          queue.push({ source: item, target: child, depth: frame.depth + 1 });
        }
      }
      continue;
    }
    const target = frame.target as Record<string, unknown>;
    const record = source as Record<string, unknown>;
    for (const [key, item] of Object.entries(record)) {
      const safeKey = scrub(key);
      if (typeof item === "string") {
        setOwn(target, safeKey, scrub(item));
      } else if (item !== null && typeof item === "object") {
        const child: unknown[] | Record<string, unknown> = Array.isArray(item) ? [] : {};
        setOwn(target, safeKey, child);
        queue.push({ source: item, target: child, depth: frame.depth + 1 });
      } else {
        setOwn(target, safeKey, item);
      }
    }
  }
  return { ok: true, value: rootTarget };
};

/**
 * An id-like string capped at MAX_ID_LENGTH; "" for a non-string.
 *
 * The NUL strip comes first because `JSON.parse` turns a `"\u0000"` escape in the client's
 * body into the byte itself, and Postgres refuses that inside a `text` column. `slice()`
 * counts UTF-16 units, so the cap itself can leave half a surrogate pair - the same 22P05 -
 * which is what `toWellFormed()` repairs.
 */
export const boundedStr = (value: unknown, fallback = ""): string => {
  const text = str(value, fallback).replace(NUL, "");
  const capped = text.length > MAX_ID_LENGTH ? text.slice(0, MAX_ID_LENGTH) : text;
  return capped.toWellFormed();
};

/**
 * An integer inside [min, max]; null for anything else.
 *
 * Every `int`/`smallint`/`bigint` column is a place a hostile body can land a value
 * that is a perfectly valid JSON number but not a valid integer for that column -
 * `1.5` on an `int`, `70000` on a `smallint`, `1e30` on a `bigint`. Postgres answers
 * `22P02` / `22003`, which reaches the client as a 500 it retries forever, so the
 * value is coerced here or dropped, exactly like a malformed uuid.
 */
export const intOrNull = (
  value: unknown,
  min = -2147483648,
  max = 2147483647,
): number | null => {
  if (typeof value === "number") {
    return Number.isInteger(value) && value >= min && value <= max ? value : null;
  }
  if (typeof value === "string") {
    const text = value.trim();
    if (!/^-?\d+$/.test(text)) return null;
    const parsed = Number(text);
    return Number.isInteger(parsed) && parsed >= min && parsed <= max ? parsed : null;
  }
  return null;
};

/**
 * The finite range a `real` (`float4`) column accepts.
 *
 * Past `FLOAT4_MAX` the value rounds to infinity, and below `FLOAT4_MIN` it underflows to
 * zero, and PostgreSQL answers both with `22003` - a 500 the client retries forever, so a
 * value outside the range is dropped here instead of being sent. Subnormals between them
 * are refused too: nothing this pipeline records (`*_hp_pct`, `threat_ratio`) is ever that
 * small, and the conservative edge is what makes the guarantee easy to hold.
 */
export const FLOAT4_MAX = 3.4028234663852886e38;
export const FLOAT4_MIN = 1.1754943508222875e-38;

/** A finite number (int or float) for a `real` column; null otherwise, so NaN/Infinity never leak. */
export const realOrNull = (value: unknown): number | null => {
  if (typeof value !== "number" && typeof value !== "string") return null;
  // `Number("")` and `Number("  ")` are 0, so a blank string would silently record a
  // real column as zero rather than "unknown"; drop it like any other bad value.
  if (typeof value === "string" && value.trim() === "") return null;
  const coerced = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(coerced)) return null;
  const magnitude = Math.abs(coerced);
  if (magnitude > FLOAT4_MAX || (magnitude !== 0 && magnitude < FLOAT4_MIN)) return null;
  return coerced;
};

/**
 * An array of id-like strings for a text[] column: each entry capped at
 * MAX_ID_LENGTH and the list itself at MAX_LIST_ITEMS, so one event cannot grow a
 * row (or its TOAST) without bound. Numbers are stringified; anything else is dropped.
 */
export const boundedStrList = (value: unknown): string[] => {
  if (!Array.isArray(value)) return [];
  const out: string[] = [];
  for (const item of value) {
    if (out.length >= MAX_LIST_ITEMS) break;
    if (typeof item === "string") {
      out.push(boundedStr(item));
    } else if (typeof item === "number" && Number.isFinite(item)) {
      out.push(boundedStr(String(item)));
    }
  }
  return out;
};

/** RFC-4122 shape, so a malformed id is caught before a uuid column rejects it. */
const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
export const isUuid = (value: string): boolean => UUID_PATTERN.test(value);

/** The id when it is a uuid, else null: a uuid column rejects anything else with a 500. */
export const uuidOrNull = (value: unknown): string | null => {
  const text = str(value);
  // Lower-cased so the same uuid in either case is the same row: Postgres normalises a
  // uuid, but a JS Map keys on the raw string.
  return isUuid(text) ? text.toLowerCase() : null;
};

/**
 * The two ends of the `timestamptz` range this module will send: 0001-01-01T00:00:00Z and
 * 9999-12-31T23:59:59.999Z, both of which `toISOString()` writes with a four-digit year.
 */
const MIN_TIMESTAMP_MS = -62135596800000;
const MAX_TIMESTAMP_MS = 253402300799999;

/**
 * A `timestamptz` literal PostgREST accepts.
 *
 * The recorder stamps `t` with `Time.get_unix_time_from_system()` - a float of seconds -
 * and an ISO-8601 string is the one form Postgres coerces from JSON without ambiguity,
 * so a number is converted and a string is validated and normalised. A string the
 * date parser cannot read (`"not-a-date"`) is dropped rather than sent to a
 * `timestamptz` column, where it would be `22007` and a retried 500.
 *
 * Anything that is neither a number nor a string is dropped too: `Number(false)` and
 * `Number([])` are both `0`, so coercing them would record a fabricated epoch-1970 stamp
 * instead of "unknown" - the reason `intOrNull` and `realOrNull` refuse the same inputs.
 */
export const timestampOf = (value: unknown): string | null => {
  let millis: number;
  if (typeof value === "string") {
    if (value.trim().length === 0) return null;
    millis = Date.parse(value);
  } else if (typeof value === "number") {
    if (!Number.isFinite(value)) return null;
    // A finite number can still sit outside Date's range, where toISOString() throws
    // RangeError - one absurd `t` would then take the whole batch down as a 500.
    millis = Math.round(value * 1000);
  } else {
    return null;
  }
  // What PostgreSQL cannot take is narrower than what Date can: it has no year 0, and a
  // year outside 0001-9999 is written by toISOString() with a sign (`-004368-...`,
  // `+274493-...`), which the `timestamptz` input rejects with 22007.
  if (!Number.isFinite(millis) || millis < MIN_TIMESTAMP_MS || millis > MAX_TIMESTAMP_MS) {
    return null;
  }
  return new Date(millis).toISOString();
};

/**
 * The value only while it serialises within MAX_JSON_CHARS and nests no deeper than
 * MAX_JSON_DEPTH; null otherwise.
 *
 * A string a `jsonb` column cannot store - a NUL, an unpaired surrogate - is repaired rather
 * than dropped: the column answers 22P05, and that refusal is the batch's 500, so the batch
 * is re-sent forever. Repairing keeps the rest of a legitimate `config` or `offered` blob.
 * Depth is read from the serialised text, because only a value that needs the repair reaches
 * the copy that would otherwise be the one place doing the counting.
 */
export const boundedJson = (value: unknown): unknown => {
  if (value === null || value === undefined) return null;
  try {
    const serialized = JSON.stringify(value);
    if (serialized === undefined || serialized.length > MAX_JSON_CHARS) return null;
    if (exceedsJsonDepth(serialized, MAX_JSON_DEPTH)) return null;
    if (!UNSENDABLE_ESCAPE.test(serialized)) return value;
    const sanitized = sanitizeJson(value);
    return sanitized.ok ? sanitized.value : null;
  } catch {
    return null;
  }
};

/** "enemy / skill" (or "status: id") for what ended a defeat; null otherwise. */
export const killedByLabel = (cause: unknown): string | null => {
  const row = obj(cause);
  const kind = str(row.kind);
  if (kind === "enemy_skill") {
    return `${boundedStr(row.source_unit_id) || "?"} / ${boundedStr(row.source_skill_id) || "?"}`;
  }
  if (kind === "status") {
    return `status: ${boundedStr(row.status_id) || "?"}`;
  }
  return null;
};

/** The columns a `run_started` event owns (the start half of a run, disjoint from the end half). */
export const runStartRow = (runId: string, started: Event): Row => ({
  run_id: runId,
  // A non-uuid player id would be rejected by the uuid column, so it is nulled here.
  player_anon_id: uuidOrNull(started.player_anon_id),
  balance_hash: boundedStr(started.balance_hash) || null,
  game_version: boundedStr(started.game_version) || null,
  is_debug_build: bool(started.is_debug_build),
  ally_lineup: boundedStrList(started.ally_lineup),
  starting_deck: boundedJson(started.decklist ?? null),
  config_snapshot: boundedJson(started.config ?? null),
  // {} keeps the column's default when a client from before the flag registry uploads. An
  // array is rejected as well as a primitive: the analytics views read this column as an
  // object (`-> 'experiment'`), and an array would satisfy `typeof === "object"` while
  // breaking every one of them.
  flags: boundedJson(
    started.flags && typeof started.flags === "object" && !Array.isArray(started.flags)
      ? started.flags
      : {},
  ) ?? {},
  run_seed: intOrNull(started.run_seed, Number.MIN_SAFE_INTEGER, Number.MAX_SAFE_INTEGER),
  player_run_number: intOrNull(started.player_run_number),
  started_at: timestampOf(started.t),
});

/** The columns a `run_ended` event owns. Deliberately no start column here. */
export const runEndRow = (runId: string, ended: Event): Row => ({
  run_id: runId,
  was_debug_tainted: bool(ended.was_debug_tainted),
  abandoned: bool(ended.abandoned),
  victory: bool(ended.victory),
  end_reason: boundedStr(ended.end_reason) || null,
  final_wave: intOrNull(ended.final_wave),
  total_turns: intOrNull(ended.total_turns),
  total_decisions: intOrNull(ended.total_decisions),
  killed_by: killedByLabel(ended.killed_by),
  ended_at: timestampOf(ended.t),
});

/** The columns a `turn_started` event owns, for its (run, turn) row. */
export const turnStartRow = (runId: string, started: Event): Row => {
  const metrics = obj(started.metrics);
  return {
    run_id: runId,
    turn_number: intOrNull(started.turn_number) ?? -1,
    wave_index: intOrNull(started.wave_index),
    dice_sides: intOrNull(started.dice_sides),
    active_enemy_ids: boundedStrList(started.active_enemy_ids),
    ally_hp_pct_start: realOrNull(metrics.ally_hp_pct),
    enemy_hp_pct_start: realOrNull(metrics.enemy_hp_pct),
    incoming_intent_damage: intOrNull(metrics.incoming_intent_damage),
    threat_ratio: realOrNull(metrics.threat_ratio),
    intents_json: boundedJson(started.intents ?? null),
    hand_start_json: boundedJson(started.hand ?? null),
  };
};

/** The columns a `turn_ended` event owns, for its (run, turn) row. */
export const turnEndRow = (runId: string, ended: Event): Row => {
  const outcome = obj(ended.outcome);
  return {
    run_id: runId,
    turn_number: intOrNull(ended.turn_number) ?? -1,
    unused_actions: intOrNull(ended.unused_actions),
    unused_merges: intOrNull(ended.unused_merges),
    damage_dealt: intOrNull(outcome.damage_dealt),
    hp_lost: intOrNull(outcome.hp_lost),
    shield_blocked: intOrNull(outcome.shield_gained),
    merges_made: intOrNull(outcome.merges_made),
    converts_made: intOrNull(outcome.converts_made),
    player_skills_used: boundedStrList(outcome.player_skills_used),
    player_ultimates_cast: boundedStrList(outcome.player_ultimates_cast),
    enemy_damage_json: boundedJson(
      Array.isArray(outcome.enemy_damage_events) ? outcome.enemy_damage_events : null,
    ),
  };
};

/**
 * The offer as the analytics views read it: the offered set, plus the prompts the skill
 * raised inside the decision.
 *
 * `sub_prompts` is a *sibling* of `offered` on the event - Managers/TelemetryManager.gd
 * writes `offered`, `chosen`, `sub_prompts` and `outcome` at the top level - while the
 * views reach it through `offered_options -> 'sub_prompts'`, because `v_target_priority`
 * counts focus fire with exactly that path. Writing `event.offered` alone therefore left
 * `v_target_priority` empty on every hosted deployment, and nothing local caught it:
 * Tools/analyze_telemetry.py reads the sibling directly.
 */
export const offeredOptions = (event: Event): Row | null => {
  const prompts = list(event.sub_prompts);
  if (event.offered === null || event.offered === undefined) {
    return prompts.length > 0 ? { sub_prompts: prompts } : null;
  }
  return { ...obj(event.offered), sub_prompts: prompts };
};


/** One player decision row, with the board state *before* it happened. */
export const decisionRow = (event: Event): Row => {
  const metrics = obj(obj(event.context).metrics);
  const offered = obj(event.offered);
  const chosen = obj(event.chosen);
  const card = obj(chosen.card);
  return {
    event_id: boundedStr(event.event_id).toLowerCase(),
    run_id: str(event.run_id).toLowerCase(),
    turn_number: intOrNull(event.turn_number) ?? 0,
    wave_index: intOrNull(event.wave_index),
    decision_index: intOrNull(event.decision_index),
    decision_type: boundedStr(event.decision_type),
    thinking_time_ms: intOrNull(event.thinking_time_ms),
    actor_unit_id: boundedStr(chosen.target_ally_id || chosen.caster_id) || null,
    skill_id: boundedStr(chosen.skill_id || chosen.ultimate_skill_id) || null,
    card_key: boundedStr(card.key) || null,
    card_effective_value: intOrNull(card.effective_value),
    card_is_odd: card.parity ? str(card.parity) === "odd" : null,
    card_merge_rank: intOrNull(card.merge_rank, -32768, 32767),
    offered_skills: boundedStrList(offered.playable_skill_ids),
    offered_card_keys: boundedStrList(offered.offered_card_keys),
    ready_ultimate_skills: boundedStrList(offered.ready_ultimate_skills),
    active_enemy_ids: boundedStrList(offered.active_enemy_ids),
    intent_max_roll: intOrNull(offered.intent_max_roll),
    intent_condition_met: bool(offered.intent_condition_met),
    intent_ult_imminent: bool(offered.intent_ultimate_imminent),
    ally_hp_pct_before: realOrNull(metrics.ally_hp_pct),
    enemy_hp_pct_before: realOrNull(metrics.enemy_hp_pct),
    threat_ratio_before: realOrNull(metrics.threat_ratio),
    offered_options: boundedJson(offeredOptions(event)),
    chosen_payload: boundedJson(event.chosen ?? null),
    immediate_outcome: boundedJson(event.outcome ?? null),
    recorded_at: timestampOf(event.t),
  };
};

export type BatchRows = {
  balance: Row[];
  /** Insert-only `{ run_id }` parents for runs this batch mentions but does not start. */
  runSkeletons: Row[];
  runStarts: Row[];
  runEnds: Row[];
  turnStarts: Row[];
  turnEnds: Row[];
  decisions: Row[];
  /** Events skipped at the door, by reason, so a schema drift is visible rather than silent. */
  dropped: DroppedEvents;
};

/**
 * The events `collectBatch` skipped, counted by the reason it skipped them.
 *
 * Every one of these is silent by design - a bad uuid or an unknown `type` is dropped so a
 * single unusable event cannot stall a whole outbox file - which is exactly why they are
 * counted: a client that bumps `schema_version` before the server is redeployed would
 * otherwise lose 100% of its telemetry while every response still read `200 OK`.
 */
export type DroppedEvents = {
  /** A batch element that is not a plain object: `null`, a string, a number, an array. */
  malformed: number;
  /** A `schema_version` this server does not speak: a newer client, an older server. */
  schema: number;
  /** A `run_id` that is not a uuid, which a uuid column would reject with `22P02`. */
  runId: number;
  /** A `decision` whose `event_id` is not a uuid (it is the decisions primary key). */
  eventId: number;
  /** A `type` this server does not handle at all: a typo, or a newer event kind. */
  type: number;
};

/**
 * The event types the ingest knows.
 *
 * `wave_started` is here on purpose: the client emits it (`Managers/TelemetryManager.gd`)
 * but the schema has no columns for it, so it is dropped without being reported as unknown.
 * A type outside this list is a genuine signal - a typo or an unshipped event kind.
 */
export const KNOWN_EVENT_TYPES: readonly string[] = [
  "run_started",
  "run_ended",
  "wave_started",
  "turn_started",
  "turn_ended",
  "decision",
];

/**
 * Every row one POST batch produces, grouped by the part of the record that owns it.
 *
 * Three shapes, and the difference between them is the whole point:
 *
 * - `runSkeletons` are the parent key and nothing else, insert-only. `telemetry_turns`
 *   and `telemetry_decisions` both declare `run_id ... references telemetry_runs`, so a
 *   batch that carries only turns or decisions - a run longer than MAX_EVENTS, or a file
 *   whose first line was truncated and skipped - needs its parent to exist first.
 *   Without it the insert fails the foreign key, and a 500 reads as transient to the
 *   client, so the file would retry forever and starve every run queued behind it.
 * - `runStarts` / `turnStarts` carry the start columns and *update* the row the batch
 *   above may have created, so a start half that arrives late still lands.
 * - `runEnds` / `turnEnds` carry the result columns and update the same row.
 *
 * Start and end halves own disjoint column sets (pinned by rows.test.ts), which is what
 * makes an update-on-conflict safe: neither half can blank the other.
 */
export const collectBatch = (events: Event[]): BatchRows => {
  const balance = new Map<string, Row>();
  const runs = new Map<string, { started?: Event; ended?: Event }>();
  const turns = new Map<string, { started?: Event; ended?: Event }>();
  const decisions: Row[] = [];
  /** Every run a child row (turn or decision) references, so that row can find its parent. */
  const referenced = new Set<string>();
  const dropped: DroppedEvents = { malformed: 0, schema: 0, runId: 0, eventId: 0, type: 0 };

  for (const event of events) {
    // A `null` or primitive element is not an event, and `event.schema_version` on one throws
    // a TypeError - which would answer a 400-shaped batch with an unhandled 500.
    if (event === null || typeof event !== "object" || Array.isArray(event)) {
      dropped.malformed += 1;
      continue;
    }
    if (num(event.schema_version, 0) !== SCHEMA_VERSION) {
      dropped.schema += 1;
      continue;
    }
    // `run_id` is a uuid column: a malformed one is a Postgres error (22P02) that
    // reaches the client as a 500, which it reads as transient and retries forever.
    // Dropping it here costs one event instead of stalling the whole outbox. It is
    // lower-cased so that two case variants of the same uuid are one key, not two rows
    // the upsert would then try to update twice in one statement (21000).
    const runId = str(event.run_id).toLowerCase();
    if (!isUuid(runId)) {
      dropped.runId += 1;
      continue;
    }
    const type = str(event.type);
    if (!KNOWN_EVENT_TYPES.includes(type)) {
      dropped.type += 1;
      continue;
    }
    // `event_id` is the decisions primary key (also a uuid), so the same rule applies.
    if (type === "decision" && !isUuid(str(event.event_id))) {
      dropped.eventId += 1;
      continue;
    }
    if (type === "run_started") {
      // Bounded exactly like the run row it accompanies: `balance_hash` is the foreign
      // key the two rows join on, so an unbounded value here would defeat the cap that
      // runStartRow applies (and leave the pair disagreeing).
      const hash = boundedStr(event.balance_hash);
      if (hash) {
        balance.set(hash, {
          balance_hash: hash,
          game_version: boundedStr(event.game_version),
          config_snapshot: boundedJson(event.config ?? null),
        });
      }
      runs.set(runId, { ...(runs.get(runId) ?? {}), started: event });
    } else if (type === "run_ended") {
      runs.set(runId, { ...(runs.get(runId) ?? {}), ended: event });
    } else if (type === "turn_started" || type === "turn_ended") {
      // One cell per (run, turn): the two events are merged onto a single row. The key
      // uses the same coercion the row writer does (intOrNull -> -1), not the raw value:
      // a turn number that is not an integer (1.5, "later") is written as -1, so keying
      // on the raw value would put two such events in two cells that both write
      // turn_number = -1 - one upsert updating the same row twice, which Postgres
      // rejects with 21000 (a 500 the client retries forever).
      referenced.add(runId);
      const key = `${runId}|${intOrNull(event.turn_number) ?? -1}`;
      const cell = turns.get(key) ?? {};
      if (type === "turn_started") {
        cell.started = event;
      } else {
        cell.ended = event;
      }
      turns.set(key, cell);
    } else if (type === "decision") {
      referenced.add(runId);
      decisions.push(decisionRow(event));
    }
  }

  const runStarts: Row[] = [];
  const runEnds: Row[] = [];
  for (const [runId, group] of runs.entries()) {
    if (group.started) runStarts.push(runStartRow(runId, group.started));
    if (group.ended) runEnds.push(runEndRow(runId, group.ended));
  }

  const turnStarts: Row[] = [];
  const turnEnds: Row[] = [];
  for (const cell of turns.values()) {
    const runId = str(cell.started?.run_id ?? cell.ended?.run_id).toLowerCase();
    if (!runId) continue;
    if (cell.started) turnStarts.push(turnStartRow(runId, cell.started));
    if (cell.ended) turnEnds.push(turnEndRow(runId, cell.ended));
  }

  // The parents a turn or a decision write needs, for the runs this batch never starts
  // or ends on its own. A batch that has a start or an end row for the run needs no
  // skeleton - that write creates the row itself, and both run before the children.
  const runSkeletons: Row[] = [];
  for (const runId of referenced) {
    const group = runs.get(runId);
    if (group && (group.started || group.ended)) continue;
    runSkeletons.push({ run_id: runId });
  }

  return {
    balance: [...balance.values()],
    runSkeletons,
    runStarts,
    runEnds,
    turnStarts,
    turnEnds,
    decisions,
    dropped,
  };
};
