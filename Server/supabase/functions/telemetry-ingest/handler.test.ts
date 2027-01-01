// Behaviour tests for the telemetry-ingest HTTP handler (./handler.ts).
//
// They drive the real `Request`/`Response` path with a fake environment and a stateful
// in-memory database, so the whole server-side contract is executable offline with no
// Deno, no network and no database:
//
// - that a batch's `stored` line names the client build it came from (the header the gateway
//   forwards, or the `User-Agent` on a direct hit), since that is how an incident is sliced by
//   version,
// - every status code (405 / 400 / 413 / 500 / 200),
// - that the whole batch is one RPC call, and that a failure inside it commits nothing,
// - the write-once rule each half of a record obeys: a replayed run or turn keeps the
//   values that landed first,
// - the two bugs the ordering exists for: one run split across two batches must come out
//   with *both* halves of its record intact, and a batch that carries only turns (a run
//   longer than MAX_EVENTS, or a file whose first line was truncated) must still have a
//   parent row to point at - otherwise the insert fails its foreign key, the client reads
//   the 500 as transient and retries forever.
//
// Run with:  node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"

import assert from "node:assert/strict";
import { test } from "node:test";
import { gzipSync } from "node:zlib";
import { createIngestHandler, INGEST_RPC, MAX_BATCH, MAX_BODY_BYTES } from "./handler.ts";
import type { DbClient, IngestDeps } from "./handler.ts";
import { SCHEMA_VERSION } from "./rows.ts";
import type { Event, Row } from "./rows.ts";
import { DEFAULT_GLOBAL_MAX_REQUESTS } from "./rate_limit.ts";

const RUN_ID = "11111111-2222-3333-4444-555555555555";
const URL = "https://fn.invalid/functions/v1/telemetry-ingest";

/** The ISO-8601 string an event's unix-seconds `t` must be stored as. */
const iso = (seconds: number): string => new Date(seconds * 1000).toISOString();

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

/** A distinct, well-formed event uuid, so a large batch is a batch of distinct decisions. */
const eventId = (index: number): string =>
  `00000000-0000-4000-8000-${String(index).padStart(12, "0")}`;

const decision = (id: string = "99999999-8888-7777-6666-555555555555"): Event => ({
  type: "decision",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  turn_number: 0,
  event_id: id,
  decision_type: "play_card",
  context: { metrics: { ally_hp_pct: 0.8 } },
  offered: { playable_skill_ids: ["striker_1"], offered_card_keys: ["3"], active_enemy_ids: ["normal_enemy"] },
  chosen: { skill_id: "striker_1", card: { key: "3", parity: "odd" } },
  outcome: {},
  t: 150,
});

/** One recorded RPC call, so a test can assert the function name and its payload. */
type Call = { fn: string; payload: Record<string, Row[]> };

/** The half-columns each section owns, mirroring migration 009's INSERT column lists. */
const RUN_START_COLUMNS = [
  "player_anon_id", "balance_hash", "game_version", "is_debug_build", "ally_lineup",
  "starting_deck", "config_snapshot", "flags", "run_seed", "player_run_number", "started_at",
];
const RUN_END_COLUMNS = [
  "was_debug_tainted", "abandoned", "victory", "end_reason", "final_wave",
  "total_turns", "total_decisions", "killed_by", "ended_at",
];
const TURN_START_COLUMNS = [
  "wave_index", "dice_sides", "active_enemy_ids", "ally_hp_pct_start",
  "enemy_hp_pct_start", "incoming_intent_damage", "threat_ratio", "intents_json",
  "hand_start_json",
];
const TURN_END_COLUMNS = [
  "unused_actions", "unused_merges", "damage_dealt", "hp_lost", "shield_blocked",
  "merges_made", "converts_made", "player_skills_used", "player_ultimates_cast",
  "enemy_damage_json",
];

/**
 * An in-memory stand-in for the database side of `public.ingest_telemetry_batch`
 * (migration 009), reproducing the three behaviours the handler now relies on:
 *
 * - the write order, so a turn/decision always finds its `run_id` parent (the foreign key);
 * - the write-once rule: a half only lands while its seal column is still unset, so a
 *   replayed run or turn keeps the values that landed first;
 * - the transaction: a section that fails rolls the whole call back, so a batch is
 *   all-or-nothing rather than half-applied.
 *
 * Without the first two a test could not tell the two halves of a record apart, which is
 * exactly the bug the write order and the seals exist to prevent.
 */
class FakeDb {
  calls: Call[] = [];
  /** Every `check_ingest_rate_limits` call, so a test can assert the handler consulted it. */
  rateCalls: Record<string, unknown>[] = [];
  tables: Record<string, Map<string, Row>> = {};
  /** When set to a section name (e.g. "turn_starts"), that section's write fails. */
  failOn: string | null = null;

  private rateBuckets: Map<string, { windowStart: number; requests: number; events: number }> = new Map();
  private rateNow = 1_000_000;

  private keyColumns: Record<string, string[]> = {
    balance_versions: ["balance_hash"],
    telemetry_runs: ["run_id"],
    telemetry_turns: ["run_id", "turn_number"],
    telemetry_decisions: ["event_id"],
  };

  asClient(): DbClient {
    return {
      rpc: (fn: string, args: Record<string, unknown>) => {
        // The limiter's combined counter RPC (migration 017) is emulated here too, so a
        // handler test can turn rate limiting on and see the real 429 path: a fixed window
        // per bucket that resets when it expires, advanced atomically on each call.
        if (fn === "check_ingest_rate_limits") {
          this.rateCalls.push(args);
          return Promise.resolve({ data: this.checkRateLimit(args), error: null });
        }
        const payload = (args.payload ?? {}) as Record<string, Row[]>;
        this.calls.push({ fn, payload });
        const snapshot = this.snapshot();
        try {
          return Promise.resolve({ data: this.apply(payload), error: null });
        } catch (error) {
          // The real PostgreSQL transaction rolls every write back, so the fake must too.
          this.restore(snapshot);
          return Promise.resolve({ error: { message: (error as Error).message } });
        }
      },
    };
  }

  /**
   * The combined decision `check_ingest_rate_limits` (migration 017) would return: the
   * per-IP bucket first, and the shared breaker only once that bucket is under its cap, so
   * a request already over its own window never advances the breaker.
   */
  private checkRateLimit(args: Record<string, unknown>): Record<string, unknown> {
    const windowMs = Number(args.p_window_seconds) * 1000;
    const cost = Number(args.p_event_cost);

    const ipKey = String(args.p_ip_key ?? "");
    if (ipKey !== "") {
      const ip = this.countBucket(ipKey, windowMs, cost, Number(args.p_max_requests), Number(args.p_max_events));
      if (!ip.allowed) {
        return this.rateRefusal("ip", ip, Number(args.p_max_requests), Number(args.p_max_events));
      }
    }

    const globalKey = String(args.p_global_key ?? "");
    const global = this.countBucket(
      globalKey, windowMs, cost,
      Number(args.p_global_max_requests), Number(args.p_global_max_events),
    );
    if (!global.allowed) {
      return this.rateRefusal("global", global, Number(args.p_global_max_requests), Number(args.p_global_max_events));
    }
    return {
      allowed: true,
      scope: null,
      remaining_requests: Math.max(Number(args.p_global_max_requests) - global.requests, 0),
      remaining_events: Math.max(Number(args.p_global_max_events) - global.events, 0),
      retry_after_seconds: 0,
    };
  }

  /** Advances one bucket's fixed window and reports whether it is still under its caps. */
  private countBucket(
    key: string,
    windowMs: number,
    cost: number,
    maxRequests: number,
    maxEvents: number,
  ): { allowed: boolean; requests: number; events: number; retry: number } {
    const existing = this.rateBuckets.get(key);
    const fresh = !existing || existing.windowStart + windowMs <= this.rateNow;
    const bucket = fresh
      ? { windowStart: this.rateNow, requests: 1, events: cost }
      : { windowStart: existing.windowStart, requests: existing.requests + 1, events: existing.events + cost };
    this.rateBuckets.set(key, bucket);
    const allowed = (maxRequests === 0 || bucket.requests <= maxRequests)
      && (maxEvents === 0 || bucket.events <= maxEvents);
    const retry = allowed ? 0 : Math.max(1, Math.ceil((bucket.windowStart + windowMs - this.rateNow) / 1000));
    return { allowed, requests: bucket.requests, events: bucket.events, retry };
  }

  /** The refusal `check_ingest_rate_limits` returns, in the shape `decisionOf` reads. */
  private rateRefusal(
    scope: "ip" | "global",
    bucket: { requests: number; events: number; retry: number },
    maxRequests: number,
    maxEvents: number,
  ): Record<string, unknown> {
    return {
      allowed: false,
      scope,
      remaining_requests: Math.max(maxRequests - bucket.requests, 0),
      remaining_events: Math.max(maxEvents - bucket.events, 0),
      retry_after_seconds: bucket.retry,
    };
  }

  /** The whole batch, in the order migration 009 writes it, returning the rows written. */
  private apply(payload: Record<string, Row[]>): Record<string, number> {
    const rows = (key: string): Row[] => Array.isArray(payload[key]) ? payload[key] : [];
    const written: Record<string, number> = {
      balance_versions: 0, run_skeletons: 0, run_starts: 0, run_ends: 0,
      turn_starts: 0, turn_ends: 0, decisions: 0,
    };

    written.balance_versions = this.insertOnly(
      "balance_versions", "balance_versions", rows("balance_versions"),
    );
    written.run_skeletons = this.insertSkeletons(rows("run_skeletons"));
    written.run_starts = this.upsertHalf(
      "telemetry_runs", "run_starts", rows("run_starts"), RUN_START_COLUMNS,
      "start_received_at", false,
    );
    written.run_ends = this.upsertHalf(
      "telemetry_runs", "run_ends", rows("run_ends"), RUN_END_COLUMNS,
      "end_received_at", false,
    );
    written.turn_starts = this.upsertHalf(
      "telemetry_turns", "turn_starts", rows("turn_starts"), TURN_START_COLUMNS,
      "start_received_at", true,
    );
    written.turn_ends = this.upsertHalf(
      "telemetry_turns", "turn_ends", rows("turn_ends"), TURN_END_COLUMNS,
      "end_received_at", true,
    );
    written.decisions = this.insertOnly("telemetry_decisions", "decisions", rows("decisions"));
    return written;
  }

  /** ON CONFLICT DO NOTHING: the row lands only if its key is not already present. */
  private insertOnly(table: string, section: string, rows: Row[]): number {
    let count = 0;
    const seen = new Set<string>();
    for (const row of rows) {
      const key = this.keyOf(table, row);
      if (seen.has(key)) continue; // DISTINCT ON (…): the first row wins
      seen.add(key);
      if (this.failOn === section) throw new Error(`write failed: ${table}`);
      const store = this.store(table);
      if (!store.has(key)) {
        store.set(key, { ...row });
        count++;
      }
    }
    return count;
  }

  /** The bare `{ run_id }` parents; insert-only, so a later write can only fill one in. */
  private insertSkeletons(rows: Row[]): number {
    let count = 0;
    const seen = new Set<string>();
    for (const row of rows) {
      const key = String(row.run_id);
      if (seen.has(key)) continue;
      seen.add(key);
      if (this.failOn === "run_skeletons") throw new Error("write failed: telemetry_runs");
      const store = this.store("telemetry_runs");
      if (!store.has(key)) {
        store.set(key, { run_id: row.run_id });
        count++;
      }
    }
    return count;
  }

  /**
   * One half of a run or a turn: insert it (with its seal set), or update its own columns
   * while the seal is still unset. A sealed half is left exactly as it landed.
   */
  private upsertHalf(
    table: string,
    section: string,
    rows: Row[],
    halfColumns: string[],
    sealColumn: string,
    requireParent: boolean,
  ): number {
    let count = 0;
    const seen = new Set<string>();
    const store = this.store(table);
    for (const row of rows) {
      const key = this.keyOf(table, row);
      if (seen.has(key)) continue;
      seen.add(key);
      if (this.failOn === section) throw new Error(`write failed: ${table}`);
      if (requireParent && !this.tables.telemetry_runs?.has(String(row.run_id))) {
        throw new Error(`foreign key violation: ${table}.run_id = ${String(row.run_id)}`);
      }
      const existing = store.get(key);
      if (!existing) {
        const created: Row = { ...this.keyProjection(table, row), [sealColumn]: "sealed" };
        for (const column of halfColumns) created[column] = row[column] ?? null;
        store.set(key, created);
        count++;
      } else if (!existing[sealColumn]) {
        for (const column of halfColumns) existing[column] = row[column] ?? null;
        existing[sealColumn] = "sealed";
        count++;
      }
    }
    return count;
  }

  /** The conflict-key columns a freshly inserted row carries (so `row(table, key)` works). */
  private keyProjection(table: string, row: Row): Row {
    const projection: Row = {};
    for (const column of this.keyColumns[table] ?? ["run_id"]) {
      projection[column] = row[column];
    }
    return projection;
  }

  private store(table: string): Map<string, Row> {
    return this.tables[table] ?? (this.tables[table] = new Map<string, Row>());
  }

  private snapshot(): Record<string, Map<string, Row>> {
    const copy: Record<string, Map<string, Row>> = {};
    for (const [table, store] of Object.entries(this.tables)) {
      copy[table] = new Map([...store.entries()].map(([key, row]) => [key, { ...row }]));
    }
    return copy;
  }

  private restore(snapshot: Record<string, Map<string, Row>>): void {
    this.tables = snapshot;
  }

  keyOf(table: string, row: Row): string {
    return (this.keyColumns[table] ?? ["run_id"])
      .map((column) => String(row[column]))
      .join("|");
  }

  row(table: string, key: string): Row {
    return this.tables[table]?.get(key) ?? {};
  }
}

const CONFIGURED: Record<string, string | undefined> = {
  SUPABASE_URL: "https://db.invalid",
  SUPABASE_SERVICE_ROLE_KEY: "service-role-key",
};

/**
 * A clock that returns each of `times` in turn and then repeats the last, so a log line's
 * `duration_ms` is a value the test chose rather than a real elapsed time.
 */
const clockOf = (...times: number[]): (() => number) => {
  let index = 0;
  return () => times[Math.min(index++, times.length - 1)];
};

const deps = (
  db: FakeDb,
  env: Record<string, string | undefined> = CONFIGURED,
  log?: (event: Record<string, unknown>) => void,
  now?: () => number,
): IngestDeps => ({
  getEnv: (name: string) => env[name],
  createDb: () => db.asClient(),
  ...(log ? { log } : {}),
  ...(now ? { now } : {}),
});

const post = (events: unknown, headers: Record<string, string> = {}): Request =>
  new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", ...headers },
    body: JSON.stringify({ events }),
  });

/** The same batch, gzip-compressed and announced as such - the transport the game uses. */
const gzipPost = (events: unknown): Request =>
  new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "content-encoding": "gzip" },
    body: gzipSync(new TextEncoder().encode(JSON.stringify({ events }))),
  });

const stored = async (response: Response): Promise<Record<string, unknown>> => {
  const body: unknown = await response.json();
  return (body as { stored?: Record<string, unknown> }).stored ?? {};
};

const errorOf = async (response: Response): Promise<string> => {
  const body: unknown = await response.json();
  return (body as { error?: string }).error ?? "";
};

test("a non-POST request is refused without touching the database", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(new Request(URL, { method: "GET" }));
  assert.equal(response.status, 405);
  assert.equal(db.calls.length, 0);
});

test("a server with no configuration is reported", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db, {}))(post([runStarted()]));
  assert.equal(response.status, 500);
  assert.equal(await errorOf(response), "server not configured");
  assert.equal(db.calls.length, 0);
});

test("an unparsable body is refused", async () => {
  const db = new FakeDb();
  const request = new Request(URL, { method: "POST", body: "{" });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 400);
  assert.equal(await errorOf(response), "invalid JSON body");
  assert.equal(db.calls.length, 0);
});

test("a gzip body is decompressed and stored", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(gzipPost([runStarted(), runEnded()]));
  assert.equal(response.status, 200);
  const counts = await stored(response);
  assert.equal(counts.run_starts, 1);
  assert.equal(counts.run_ends, 1);
});

test("a gzip body that expands past the cap is refused before it is decoded", async () => {
  const db = new FakeDb();
  // "a" repeated compresses to a couple of KB but expands past MAX_BODY_BYTES: the classic
  // zip bomb. The cap has to apply to the *decompressed* size, or compression smuggles it in.
  const huge = "a".repeat(MAX_BODY_BYTES + 1);
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "content-encoding": "gzip" },
    body: gzipSync(new TextEncoder().encode(JSON.stringify({ events: [], pad: huge }))),
  });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 413);
  assert.equal(await errorOf(response), "payload too large");
  assert.equal(db.calls.length, 0);
});

test("a corrupt gzip body is refused as unreadable", async () => {
  const db = new FakeDb();
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "content-encoding": "gzip" },
    // A gzip magic header followed by a broken deflate stream: decompression errors mid-read.
    body: new Uint8Array([0x1f, 0x8b, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xde, 0xad]),
  });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 400);
  assert.equal(await errorOf(response), "unreadable body");
  assert.equal(db.calls.length, 0);
});

test("an unsupported content-encoding is refused", async () => {
  const db = new FakeDb();
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "content-encoding": "br" },
    body: "{}",
  });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 415);
  assert.equal(await errorOf(response), "unsupported content-encoding");
  assert.equal(db.calls.length, 0);
});

test("an empty batch short-circuits with the same all-zero shape the RPC returns", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(post([]));
  assert.equal(response.status, 200);
  // The same seven keys a stored batch reports, so a client never has to special-case the
  // empty one.
  assert.deepEqual(await stored(response), {
    balance_versions: 0,
    run_skeletons: 0,
    run_starts: 0,
    run_ends: 0,
    turn_starts: 0,
    turn_ends: 0,
    decisions: 0,
  });
  assert.equal(db.calls.length, 0);
});

test("an oversized batch is refused", async () => {
  const db = new FakeDb();
  const events = Array.from({ length: MAX_BATCH + 1 }, () => decision());
  const response = await createIngestHandler(deps(db))(post(events));
  assert.equal(response.status, 413);
  assert.equal(await errorOf(response), "batch too large");
  assert.equal(db.calls.length, 0);
});

test("an over-large body is refused before it is parsed", async () => {
  const db = new FakeDb();
  // The anon key ships in the client, so the endpoint is reachable by anyone: a body
  // past MAX_BODY_BYTES is turned away instead of being read into memory and parsed.
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ events: [], padding: "x".repeat(MAX_BODY_BYTES + 1) }),
  });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 413);
  assert.equal(await errorOf(response), "payload too large");
  assert.equal(db.calls.length, 0);
});

test("a stored batch is logged with its counts", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(
    // A deterministic clock, so the `duration_ms` on the line is a value the test chose.
    deps(db, CONFIGURED, (event) => logged.push(event), clockOf(1000, 1007)),
  )(post([runStarted(), decision()]));
  assert.equal(response.status, 200);
  assert.deepEqual(logged, [
    {
      stage: "stored",
      events: 2,
      duration_ms: 7,
      balance_versions: 1,
      run_skeletons: 0,
      run_starts: 1,
      run_ends: 0,
      turn_starts: 0,
      turn_ends: 0,
      decisions: 1,
    },
  ]);
});

// The build a batch came from is what lets an incident be sliced by client version instead of by
// reading event bodies, and the gateway forwards it (Server/gateway/worker.ts). A direct hit on the
// *.supabase.co URL has no gateway, so the `User-Agent` the client sets is the fallback.
test("the build that sent a batch lands on its stored log line", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(
    deps(db, CONFIGURED, (event) => logged.push(event), clockOf(1000, 1007)),
  )(post([runStarted()], { "x-client-version": "0.1.0" }));

  assert.equal(response.status, 200);
  assert.equal(logged.length, 1);
  assert.equal(logged[0].stage, "stored");
  assert.equal(logged[0].client_version, "0.1.0");
});

test("a User-Agent naming the game resolves to its version when the header is absent", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  // Exactly what Managers/TelemetryUploader.gd sets; Godot's own `GodotEngine/4.x (stable; ...)`
  // default resolves the same way, which is why the pattern accepts both prefixes.
  const response = await createIngestHandler(deps(db, CONFIGURED, (event) => logged.push(event)))(
    post([runStarted()], { "user-agent": "HololiveTheProphecy/0.2.0" }),
  );

  assert.equal(response.status, 200);
  assert.equal(logged[0].client_version, "0.2.0");
});

test("an unsafe client version is dropped rather than logged, and never refuses the batch", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  // Valid HTTP, not a token: a log line is the one place a hostile header could forge a second
  // line, so the value is discarded and the batch is stored exactly as it would have been.
  const response = await createIngestHandler(deps(db, CONFIGURED, (event) => logged.push(event)))(
    post([runStarted()], { "x-client-version": "version with spaces", "user-agent": "curl/8.0" }),
  );

  assert.equal(response.status, 200);
  assert.equal(logged[0].stage, "stored");
  assert.equal("client_version" in logged[0], false);
  assert.equal(db.calls.length, 1);
});

test("the whole batch is one RPC call, keyed by the sections the SQL reads", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(
    post([runStarted(), turnStarted(0), turnEnded(0), runEnded(), decision()]),
  );

  assert.equal(response.status, 200);
  // One call, not seven: the write order and the write-once rule moved into the database,
  // so the handler's only database interaction is this single round trip.
  assert.equal(db.calls.length, 1);
  assert.equal(db.calls[0].fn, INGEST_RPC);
  // Every section is present in the payload, so the SQL owns which half each row belongs to.
  assert.deepEqual(Object.keys(db.calls[0].payload).sort(), [
    "balance_versions", "decisions", "run_ends", "run_skeletons", "run_starts",
    "turn_ends", "turn_starts",
  ]);
  assert.equal(db.calls[0].payload.run_starts.length, 1);
  assert.equal(db.calls[0].payload.run_ends.length, 1);
  assert.equal(db.calls[0].payload.turn_starts.length, 1);
  assert.equal(db.calls[0].payload.turn_ends.length, 1);
  assert.equal(db.calls[0].payload.decisions.length, 1);
});

test("one run split across two batches keeps every column", async () => {
  const db = new FakeDb();
  const handler = createIngestHandler(deps(db));

  // Batch 1 stops at the MAX_EVENTS boundary: the run's start and its turn's start.
  const first = await handler(post([runStarted(), turnStarted(0)]));
  assert.equal(first.status, 200);
  // Batch 2 carries the other halves, a whole POST later.
  const second = await handler(post([turnEnded(0), runEnded()]));
  assert.equal(second.status, 200);

  const run = db.row("telemetry_runs", RUN_ID);
  // The start half survived the later write...
  assert.equal(run.balance_hash, "hash-a");
  assert.equal(run.run_seed, 4242);
  assert.equal(run.player_anon_id, "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee");
  assert.deepEqual(run.flags, { exp: true });
  assert.equal(run.started_at, iso(100));
  // ...and the end half still landed.
  assert.equal(run.victory, true);
  assert.equal(run.end_reason, "final_wave_cleared");
  assert.equal(run.ended_at, iso(200));

  const turn = db.row("telemetry_turns", `${RUN_ID}|0`);
  assert.equal(turn.ally_hp_pct_start, 0.8);
  assert.deepEqual(turn.hand_start_json, [{ key: "3" }]);
  assert.equal(turn.damage_dealt, 9);
  assert.equal(turn.unused_actions, 1);
  assert.deepEqual(turn.enemy_damage_json, [{ enemy_id: "normal_enemy" }]);
});

test("a failed batch is logged with the real error, rolled back, and not leaked", async () => {
  const db = new FakeDb();
  db.failOn = "turn_starts";
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(
    deps(db, CONFIGURED, (event) => logged.push(event), clockOf(1000, 1007)),
  )(post([runStarted(), turnStarted(0), runEnded(), decision()]));

  // The client gets a generic message; the real one names a table and a constraint, and
  // the client is holding the public anon key.
  assert.equal(response.status, 500);
  assert.equal(await errorOf(response), "ingest failed");
  // The real error is still recorded server-side, where an operator can read it.
  assert.deepEqual(logged, [{
    stage: "rpc",
    fn: INGEST_RPC,
    message: "write failed: telemetry_turns",
    events: 4,
    duration_ms: 7,
  }]);
  // The balance row, the run and its start half would all have been written before the
  // failing statement - but the whole call is one transaction, so it commits nothing.
  assert.equal(db.calls.length, 1);
  assert.deepEqual(db.tables, {});
});

test("the response reports what was stored", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(
    post([runStarted(), turnStarted(0), turnEnded(0), runEnded(), decision()]),
  );
  assert.deepEqual(await stored(response), {
    balance_versions: 1,
    run_skeletons: 0,
    run_starts: 1,
    run_ends: 1,
    turn_starts: 1,
    turn_ends: 1,
    decisions: 1,
  });
});

test("a batch of turns with no run start creates the parent row first", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(post([turnStarted(0), decision()]));

  assert.equal(response.status, 200);
  // Without the skeleton row the turn and the decision would fail their foreign key -
  // which is a 500 to the client, and therefore an infinite retry that starves every run
  // behind it. The RPC writes `run_skeletons` before the children for exactly that reason.
  assert.equal(db.calls.length, 1);
  assert.equal(db.calls[0].payload.run_skeletons.length, 1);
  assert.deepEqual(db.row("telemetry_runs", RUN_ID), { run_id: RUN_ID });
  assert.equal(db.row("telemetry_turns", `${RUN_ID}|0`).ally_hp_pct_start, 0.8);
  assert.equal(db.row("telemetry_decisions", "99999999-8888-7777-6666-555555555555").skill_id, "striker_1");
});

test("a run start that arrives after the end half still fills in the start columns", async () => {
  const db = new FakeDb();
  const handler = createIngestHandler(deps(db));

  await handler(post([runEnded()]));
  assert.equal(db.row("telemetry_runs", RUN_ID).balance_hash, undefined);

  const late = await handler(post([runStarted()]));
  assert.equal(late.status, 200);
  const run = db.row("telemetry_runs", RUN_ID);
  // The start half heals the row the end-only batch created...
  assert.equal(run.balance_hash, "hash-a");
  assert.equal(run.run_seed, 4242);
  assert.deepEqual(run.flags, { exp: true });
  // ...without touching the result the end half already wrote.
  assert.equal(run.victory, true);
  assert.equal(run.ended_at, iso(200));
});

test("a body that declares itself over-large is refused without being read", async () => {
  const db = new FakeDb();
  // The Content-Length fast path, on its own: the body below is tiny, so only the header
  // can trigger the refusal - which is the point, because reading a hostile multi-megabyte
  // body just to reject it is the cost the cap exists to avoid.
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "content-length": String(MAX_BODY_BYTES + 1) },
    body: JSON.stringify({ events: [] }),
  });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 413);
  assert.equal(await errorOf(response), "payload too large");
  assert.equal(db.calls.length, 0);
});

test("a batch at exactly the event cap is accepted", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(
    // Distinct event ids, because `event_id` is the decisions primary key: MAX_BATCH *rows*
    // are what the cap bounds, and the SQL's DISTINCT ON would collapse duplicates.
    post(Array.from({ length: MAX_BATCH }, (_unused, index) => decision(eventId(index)))),
  );
  // The cap is a bound, not an off-by-one: MAX_BATCH events arrive, MAX_BATCH + 1 do not.
  assert.equal(response.status, 200);
  assert.equal((await stored(response)).decisions, MAX_BATCH);
});

test("a body with no events array stores nothing and touches no table", async () => {
  const db = new FakeDb();
  const raw = (body: unknown) =>
    new Request(URL, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(body),
    });

  for (const body of [{}, { events: "nope" }, { events: null }]) {
    const response = await createIngestHandler(deps(db))(raw(body));
    assert.equal(response.status, 200);
    assert.deepEqual(Object.keys(await stored(response)).sort(), [
      "balance_versions", "decisions", "run_ends", "run_skeletons", "run_starts",
      "turn_ends", "turn_starts",
    ]);
  }
  assert.equal(db.calls.length, 0);
});

test("a url without a service key is still an unconfigured server", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db, { SUPABASE_URL: "https://db.invalid" }))(
    post([runStarted()]),
  );
  assert.equal(response.status, 500);
  assert.equal(await errorOf(response), "server not configured");
  assert.equal(db.calls.length, 0);
});

test("a batch whose every event is malformed succeeds with nothing written", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(post([
    { ...runStarted(), run_id: "not-a-uuid" },
    { ...decision(), event_id: "nope" },
  ]));

  // A 500 would be transient to the client and retried forever, so a permanently
  // unusable batch has to come back as a success that stored nothing.
  assert.equal(response.status, 200);
  assert.deepEqual(await stored(response), {
    balance_versions: 0,
    run_skeletons: 0,
    run_starts: 0,
    run_ends: 0,
    turn_starts: 0,
    turn_ends: 0,
    decisions: 0,
  });
  assert.equal(db.calls.length, 0);
});

test("a database error without a log sink still answers the client", async () => {
  const db = new FakeDb();
  db.failOn = "decisions";
  // `log` is optional, so the failure path must not depend on a sink being wired up.
  const response = await createIngestHandler(deps(db))(post([runStarted(), decision()]));
  assert.equal(response.status, 500);
  assert.equal(await errorOf(response), "ingest failed");
});

test("a replayed batch never writes received_at", async () => {
  const db = new FakeDb();
  const handler = createIngestHandler(deps(db));
  const batch = [runStarted(), turnStarted(0), turnEnded(0), runEnded(), decision()];

  await handler(post(batch));
  // ...and again, the way the client replays a file after a transient failure.
  await handler(post(batch));

  const written = Object.values(db.tables).flatMap((table) => [...table.values()]);
  assert.ok(written.length > 0);
  for (const row of written) {
    assert.equal("received_at" in row, false, "007's stamp is the database's to set");
  }
});
test("a replayed run and turn never overwrite the halves that already landed", async () => {
  const db = new FakeDb();
  const handler = createIngestHandler(deps(db));

  await handler(post([runStarted(), turnStarted(0), turnEnded(0), runEnded(), decision()]));

  // A second batch re-uses the same ids with different values: a replayed outbox file, or
  // a hostile POST from anyone holding the client's public anon key.
  const replay = await handler(post([
    { ...runStarted(), run_seed: 9999, flags: { cheat: true } },
    { ...turnStarted(0), dice_sides: 20 },
    { ...turnEnded(0), unused_actions: 99, outcome: { damage_dealt: 1234 } },
    { ...runEnded(), victory: false, end_reason: "tampered" },
    decision(),
  ]));

  assert.equal(replay.status, 200);
  const run = db.row("telemetry_runs", RUN_ID);
  // The first landing wins for both halves of the run...
  assert.equal(run.run_seed, 4242);
  assert.deepEqual(run.flags, { exp: true });
  assert.equal(run.victory, true);
  assert.equal(run.end_reason, "final_wave_cleared");

  // ...and for both halves of the turn.
  const turn = db.row("telemetry_turns", `${RUN_ID}|0`);
  assert.equal(turn.dice_sides, 6);
  assert.equal(turn.unused_actions, 1);
  assert.equal(turn.damage_dealt, 9);

  // Nothing the replay carried was written, which the response reports honestly.
  assert.deepEqual(await stored(replay), {
    balance_versions: 0,
    run_skeletons: 0,
    run_starts: 0,
    run_ends: 0,
    turn_starts: 0,
    turn_ends: 0,
    decisions: 0,
  });
});

test("a write-once seal holds even when the first half carried only nulls", async () => {
  const db = new FakeDb();
  const handler = createIngestHandler(deps(db));

  // A start half whose every column the row builder leaves NULL: a `t` the date parser
  // could not read and a minimal run_started. A client field would be a useless marker
  // here, which is why the seal is a server column.
  await handler(post([{
    type: "run_started",
    schema_version: SCHEMA_VERSION,
    run_id: RUN_ID,
    t: "not-a-date",
  }]));

  const late = await handler(post([runStarted()]));
  assert.equal(late.status, 200);
  const run = db.row("telemetry_runs", RUN_ID);
  // The null-only half was still recorded as "the start has landed", so the later,
  // richer start half does not overwrite it.
  assert.equal(run.started_at, null);
  assert.equal(run.balance_hash, null);
});

test("a failure part-way through a batch commits nothing", async () => {
  const db = new FakeDb();
  db.failOn = "turn_starts";
  const response = await createIngestHandler(deps(db))(
    post([runStarted(), turnStarted(0), runEnded()]),
  );

  assert.equal(response.status, 500);
  // The balance row, the run and its start half would all have been written before the
  // failing turn statement; the single transaction rolls every one of them back.
  assert.deepEqual(db.tables, {});
});



test("a chunked body with no Content-Length is capped while it is read", async () => {
  const db = new FakeDb();
  // No `content-length` header, so the only guard is the byte counter as the stream is
  // read - `request.text()` would have buffered the whole hostile payload first.
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: new ReadableStream({
      start(controller) {
        controller.enqueue(new Uint8Array(MAX_BODY_BYTES + 10));
        controller.close();
      },
    }),
    duplex: "half",
  });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 413);
  assert.equal(await errorOf(response), "payload too large");
  assert.equal(db.calls.length, 0);
});

test("a small streamed body with no Content-Length is read and stored", async () => {
  const db = new FakeDb();
  const payload = JSON.stringify({ events: [runStarted()] });
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: new ReadableStream({
      start(controller) {
        controller.enqueue(new TextEncoder().encode(payload));
        controller.close();
      },
    }),
    duplex: "half",
  });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 200);
  assert.equal((await stored(response)).run_starts, 1);
});

/** A POST that carries a client address, the way the edge proxy stamps one. */
const postFrom = (events: unknown, ip: string): Request =>
  new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "cf-connecting-ip": ip },
    body: JSON.stringify({ events }),
  });

test("rate limiting is off unless a salt makes hashing privacy-preserving", async () => {
  // The default deployment ships no RATE_LIMIT_SALT, so no counter is consulted and the
  // ingest path is byte-for-byte the one every other test in this file exercises.
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(postFrom([runStarted()], "203.0.113.7"));

  assert.equal(response.status, 200);
  assert.equal(db.rateCalls.length, 0);
});

test("a batch over the per-IP window is refused with a 429 and a Retry-After", async () => {
  const db = new FakeDb();
  const env = {
    ...CONFIGURED,
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_MAX_REQUESTS: "1",
    RATE_LIMIT_GLOBAL_MAX_REQUESTS: "0", // the global breaker is unlimited here
  };
  const handler = createIngestHandler(deps(db, env));

  const first = await handler(postFrom([runStarted()], "203.0.113.7"));
  assert.equal(first.status, 200);

  // The same client, a second batch inside the window: refused, with the backoff a client
  // needs to honour so it does not hammer the endpoint (the client reads this header).
  const second = await handler(postFrom([runStarted()], "203.0.113.7"));
  assert.equal(second.status, 429);
  assert.equal(second.headers.get("retry-after"), "60");
  assert.equal(second.headers.get("x-ratelimit-limit"), "1");
  assert.equal(await errorOf(second), "rate limited");

  // The throttled batch never reached the ingest RPC, so no writes happened for it.
  assert.equal(db.calls.length, 1);

  // A different address is under its own window, so it still gets through.
  const other = await handler(postFrom([runStarted()], "198.51.100.9"));
  assert.equal(other.status, 200);
});

test("a request that bypasses the gateway is refused when a secret is configured", async () => {
  const db = new FakeDb();
  const env = { ...CONFIGURED, INGEST_GATEWAY_SECRET: "s3cret" };
  const handler = createIngestHandler(deps(db, env));

  // A direct hit on the *.supabase.co URL cannot present the gateway's secret.
  const direct = await handler(post([runStarted()]));
  assert.equal(direct.status, 403);
  assert.equal(await errorOf(direct), "gateway required");
  assert.equal(db.calls.length, 0);
  assert.equal(db.rateCalls.length, 0);

  // Through the gateway, the same batch is stored.
  const through = await handler(new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "x-gateway-secret": "s3cret" },
    body: JSON.stringify({ events: [runStarted()] }),
  }));
  assert.equal(through.status, 200);
  assert.equal((await stored(through)).run_starts, 1);
});

test("a limiter asked for without a salt logs the misconfiguration and stays off", async () => {
  const db = new FakeDb();
  // RATE_LIMIT_ENABLED alone cannot run the limiter: without a salt the client address
  // would be hashed with a guessable constant, so it is refused rather than degraded.
  const env = { ...CONFIGURED, RATE_LIMIT_ENABLED: "true" };
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(deps(db, env, (event) => logged.push(event)))(
    post([runStarted()]),
  );

  assert.equal(response.status, 200);
  assert.equal(db.rateCalls.length, 0);
  assert.deepEqual(logged[0], { stage: "rate_limit", outcome: "misconfigured", reason: "missing_salt" });
  assert.equal(logged.length, 2, "the batch is still stored after the warning");
});

test("a request through the gateway logs the correlation id it carried", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  // The gateway forwards its `cf-ray` as `x-request-id`, so the function's line can be
  // joined to the Worker's line for the same request.
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "x-request-id": "ray-9" },
    body: JSON.stringify({ events: [runStarted()] }),
  });

  const response = await createIngestHandler(deps(db, CONFIGURED, (event) => logged.push(event)))(request);

  assert.equal(response.status, 200);
  assert.equal(logged[0].stage, "stored");
  assert.equal(logged[0].request_id, "ray-9");
});

test("a direct hit with no correlation header logs no request id", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(deps(db, CONFIGURED, (event) => logged.push(event)))(
    post([runStarted()]),
  );

  assert.equal(response.status, 200);
  // No id to add, so the log line is exactly what it was before the id existed.
  assert.equal("request_id" in logged[0], false);
});

test("a request carrying the previous gateway secret is accepted mid-rotation", async () => {
  const db = new FakeDb();
  const env = {
    ...CONFIGURED,
    INGEST_GATEWAY_SECRET: "new",
    INGEST_GATEWAY_SECRET_PREVIOUS: "old",
  };
  const handler = createIngestHandler(deps(db, env));

  const withPrevious = (secret: string): Request =>
    new Request(URL, {
      method: "POST",
      headers: { "content-type": "application/json", "x-gateway-secret": secret },
      body: JSON.stringify({ events: [runStarted()] }),
    });

  // The old value still works while it is the configured previous one...
  const old = await handler(withPrevious("old"));
  assert.equal(old.status, 200);
  assert.equal((await stored(old)).run_starts, 1);

  // ...the new value works too, and anything else is still refused.
  assert.equal((await handler(withPrevious("new"))).status, 200);
  assert.equal((await handler(withPrevious("wrong"))).status, 403);
});

test("a grace secret with no current one is logged as a half-finished rotation", async () => {
  const db = new FakeDb();
  // What a rotation looks like when the operator clears INGEST_GATEWAY_SECRET but leaves the
  // previous one set: `gatewaySecretOk` answers true for an empty expected secret, so nothing is
  // refused and the request is served - which is exactly why the misconfiguration is logged.
  const env = { ...CONFIGURED, INGEST_GATEWAY_SECRET_PREVIOUS: "old" };
  const logged: Record<string, unknown>[] = [];

  const response = await createIngestHandler(deps(db, env, (event) => logged.push(event)))(
    post([runStarted()]),
  );

  assert.equal(response.status, 200);
  assert.deepEqual(logged[0], {
    stage: "rate_limit",
    scope: "gateway",
    outcome: "misconfigured",
    reason: "previous_without_current",
  });
  assert.equal(logged.length, 2, "the batch is still stored after the warning");
});

test("a batch that drops events logs why, so a schema drift is visible", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(deps(db, CONFIGURED, (event) => logged.push(event)))(post([
    { ...runStarted(), schema_version: 99 },
    { ...runStarted(), run_id: "not-a-uuid" },
    { ...decision(), event_id: "nope" },
    { ...runStarted(), type: "run_endedd" },
    runStarted(),
  ]));

  assert.equal(response.status, 200);
  // The batch is still stored (its one valid event), and the drops are reported beside the
  // counts. Without this line a client whose events the server cannot use reads as healthy.
  assert.equal(logged[0].stage, "stored");
  assert.equal(logged[0].events, 5);
  assert.equal(logged[0].dropped_schema, 1);
  assert.equal(logged[0].dropped_run_id, 1);
  assert.equal(logged[0].dropped_event_id, 1);
  assert.equal(logged[0].dropped_unknown_type, 1);
});

test("a batch whose every event was dropped still logs the drops", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(deps(db, CONFIGURED, (event) => logged.push(event)))(post([
    { ...runStarted(), schema_version: 99 },
  ]));

  // Nothing is written, but the reason is not lost: this is exactly the case a bumped
  // schema_version produces, and it must be visible in the logs.
  assert.equal(response.status, 200);
  assert.equal(db.calls.length, 0);
  assert.equal(logged[0].stage, "stored");
  assert.equal(logged[0].dropped_schema, 1);
});

/** A POST that carries both the gateway's stamp and headers a client could have set itself. */
const postThroughGateway = (
  events: unknown,
  clientIp: string,
  spoofed: string,
): Request =>
  new Request(URL, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-gateway-secret": "s3cret",
      "x-client-ip": clientIp,
      "cf-connecting-ip": spoofed,
      "x-forwarded-for": spoofed,
    },
    body: JSON.stringify({ events }),
  });

test("with a gateway configured the client address comes from its x-client-ip stamp", async () => {
  const db = new FakeDb();
  const env = {
    ...CONFIGURED,
    INGEST_GATEWAY_SECRET: "s3cret",
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_MAX_REQUESTS: "1",
    RATE_LIMIT_GLOBAL_MAX_REQUESTS: "0", // the global breaker is unlimited here
  };
  const handler = createIngestHandler(deps(db, env));

  // The same stamped address with two different spoofed chains shares one bucket, so the
  // second request is throttled - which only holds if the stamped address was counted.
  assert.equal((await handler(postThroughGateway([runStarted()], "203.0.113.7", "10.0.0.1"))).status, 200);
  assert.equal((await handler(postThroughGateway([runStarted()], "203.0.113.7", "10.0.0.2"))).status, 429);

  // A different stamped address is under its own window.
  assert.equal((await handler(postThroughGateway([runStarted()], "198.51.100.9", "10.0.0.1"))).status, 200);
});

test("without a gateway a caller-supplied x-client-ip is ignored", async () => {
  const db = new FakeDb();
  const env = {
    ...CONFIGURED,
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_MAX_REQUESTS: "1",
    RATE_LIMIT_GLOBAL_MAX_REQUESTS: "0",
  };
  const handler = createIngestHandler(deps(db, env));

  const withSpoof = (clientIp: string): Request =>
    new Request(URL, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-client-ip": clientIp,
        "cf-connecting-ip": "203.0.113.7",
      },
      body: JSON.stringify({ events: [runStarted()] }),
    });

  // The real address is the same in both, so they share a bucket and the second is throttled
  // even though each claimed a different x-client-ip: the header is not trusted without the
  // gateway secret that proves the request came through the gateway.
  assert.equal((await handler(withSpoof("1.1.1.1"))).status, 200);
  assert.equal((await handler(withSpoof("2.2.2.2"))).status, 429);
});

test("a request id that is not a safe token is not logged", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json", "x-request-id": "not a token @#$" },
    body: JSON.stringify({ events: [runStarted()] }),
  });

  const response = await createIngestHandler(deps(db, CONFIGURED, (event) => logged.push(event)))(request);

  // The value would end up in a log line, so anything outside the safe shape is discarded
  // rather than written; there is no other candidate, so no id is logged at all.
  assert.equal(response.status, 200);
  assert.equal("request_id" in logged[0], false);
});

test("a stored batch's log line reports how long the request took", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(
    deps(db, CONFIGURED, (event) => logged.push(event), clockOf(5000, 5123)),
  )(post([runStarted()]));

  assert.equal(response.status, 200);
  // The completion line carries the elapsed time, so a slow ingest shows up in the logs
  // instead of only as a client-side timeout.
  assert.equal(logged[0].stage, "stored");
  assert.equal(logged[0].duration_ms, 123);
});

test("every response is uncacheable and declares its own content type", async () => {
  const db = new FakeDb();
  const response = await createIngestHandler(deps(db))(post([runStarted()]));

  assert.equal(response.headers.get("content-type"), "application/json");
  assert.equal(response.headers.get("cache-control"), "no-store");
  assert.equal(response.headers.get("x-content-type-options"), "nosniff");
});
test("a body that parses to null is refused, not thrown on", async () => {
  // `JSON.parse("null")` succeeds; reading `.events` off it then threw a TypeError and left
  // the caller with an unhandled 500 instead of a 400.
  const db = new FakeDb();
  const request = new Request(URL, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: "null",
  });
  const response = await createIngestHandler(deps(db))(request);
  assert.equal(response.status, 400);
  assert.equal(await errorOf(response), "invalid JSON body");
  assert.equal(db.calls.length, 0);
});

test("a null element inside events is dropped and counted, never a 500", async () => {
  const db = new FakeDb();
  const logged: Record<string, unknown>[] = [];
  const response = await createIngestHandler(deps(db, CONFIGURED, (event) => logged.push(event)))(
    new Request(URL, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ events: [null, runStarted()] }),
    }),
  );

  // The null is skipped at the door; the valid event still lands.
  assert.equal(response.status, 200);
  assert.equal((await stored(response)).run_starts, 1);
  assert.equal(logged[0].dropped_malformed, 1);
});

test("an allowed batch still carries its remaining rate-limit budget", async () => {
  const db = new FakeDb();
  const env = { ...CONFIGURED, RATE_LIMIT_SALT: "pepper" };
  const response = await createIngestHandler(deps(db, env))(postFrom([runStarted()], "203.0.113.7"));

  assert.equal(response.status, 200);
  // The limiter computed this header on the allowed path all along; it used to be discarded,
  // so a client could only learn its budget by being refused. It reports the shared breaker's
  // remaining budget, the number the RPC's allowed answer carries.
  assert.equal(response.headers.get("x-ratelimit-remaining"), String(DEFAULT_GLOBAL_MAX_REQUESTS - 1));
});


