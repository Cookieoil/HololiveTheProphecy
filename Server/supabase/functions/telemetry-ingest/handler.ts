// HTTP handler for the telemetry-ingest Edge Function.
//
// index.ts is only the Deno entrypoint: it owns `Deno.serve` and the Supabase client
// import. Every rule - the status codes, the body cap and the envelope validation - lives
// here, behind a three-method dependency seam, while the write order and the write-once
// rule live in the database (migration 009, `public.ingest_telemetry_batch`):
//
//   getEnv(name)        -> string | undefined   (Deno.env.get in production)
//   createDb(url, key)  -> DbClient             (createClient in production)
//   log(event)          -> void                 (console.log in production; optional)
//
// A database error is logged with its real message through that seam and answered with
// a generic 500, so a Postgres/PostgREST message never reaches a client that is holding
// the public anon key.
//
// The seam is what lets handler.test.ts drive the real request/response path with
// `node --test`: every status code, the body cap, and a stateful fake that replays two
// batches of one run to prove neither half erases the other. No Deno, no network, no
// database.
//
//   node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"
//   deno check  Server/supabase/functions/telemetry-ingest/index.ts

import { collectBatch, MAX_EVENTS } from "./rows.ts";
import type { DroppedEvents, Event, Row } from "./rows.ts";
import {
  clientIpFrom,
  enforceRateLimit,
  gatewaySecretOk,
  loadRateLimitConfig,
} from "./rate_limit.ts";

/**
 * The one method of `SupabaseClient` this function uses, so a test can pass an
 * in-memory fake and production can pass the real client.
 *
 * The whole batch is a single RPC: the write order and the write-once rule live in
 * `SQL` (migration 009), not here, so the handler no longer touches tables directly.
 */
export type DbClient = {
  rpc(
    fn: string,
    args: Record<string, unknown>,
  ): PromiseLike<{ data?: unknown; error: { message: string } | null }>;
};

/** What the handler needs from its environment. */
export type IngestDeps = {
  getEnv: (name: string) => string | undefined;
  createDb: (url: string, key: string) => DbClient;
  /** Structured server-side log line. Optional, so a test can omit or capture it. */
  log?: (event: Record<string, unknown>) => void;
  /**
   * A millisecond clock, so a completion log line can carry how long the request took.
   * Optional: production uses `Date.now()`, and a test injects a deterministic one so the
   * `duration_ms` it asserts is a value the test chose rather than a real elapsed time.
   */
  now?: () => number;
};

/** The batch size the Edge function accepts, re-exported so a test can pin it. */
export const MAX_BATCH: number = MAX_EVENTS;

/**
 * The largest request body the function will read, in UTF-8 bytes of JSON text.
 *
 * The anon key ships inside the client, so the endpoint is reachable by anyone. A batch
 * of 500 events is a few hundred KB at the very most, so a body past this bound is
 * refused before it is parsed - a multi-megabyte body cannot be turned into rows, and
 * reading it only to reject it is the thing the cap exists to avoid.
 */
export const MAX_BODY_BYTES: number = 1_048_576;

/** The outcome of reading a request body, once `Content-Encoding` is honoured. */
type BodyResult =
  | { ok: true; text: string }
  | { ok: false; reason: "too_large" | "unreadable" | "unsupported_encoding" };

/** The outcome of draining a byte stream under MAX_BODY_BYTES. */
type StreamResult =
  | { ok: true; bytes: Uint8Array }
  | { ok: false; reason: "too_large" | "unreadable" };

/**
 * Drains a byte stream while counting *bytes*, so a hostile streamed body - one sent
 * with `Transfer-Encoding: chunked` and no `Content-Length` - cannot be buffered past
 * MAX_BODY_BYTES before it is refused. `request.text()` would read the whole payload
 * into memory first, which is the cost this cap exists to avoid. The same reader caps a
 * *decompressed* stream, so a gzip bomb stops at the bound it would have had without gzip.
 */
const readStreamCapped = async (stream: ReadableStream<Uint8Array>): Promise<StreamResult> => {
  const reader = stream.getReader();
  const chunks: Uint8Array[] = [];
  let total = 0;
  try {
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      if (!value) continue;
      total += value.byteLength;
      if (total > MAX_BODY_BYTES) {
        await reader.cancel();
        return { ok: false, reason: "too_large" };
      }
      chunks.push(value);
    }
  } catch {
    return { ok: false, reason: "unreadable" };
  }

  const merged = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    merged.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return { ok: true, bytes: merged };
};

/** Feeds one in-memory buffer into a stream, so a decompressor can read it. */
const streamOf = (bytes: Uint8Array): ReadableStream<Uint8Array> =>
  new ReadableStream({
    start(controller) {
      controller.enqueue(bytes);
      controller.close();
    },
  });

/**
 * Gunzips a capped buffer through a byte-capped reader, so a small compressed payload that
 * expands past MAX_BODY_BYTES (a zip bomb) is refused at the same bound rather than decoded
 * into memory. A corrupt or truncated stream surfaces as `unreadable` when the decompressor
 * errors mid-read.
 */
const gunzipCapped = async (compressed: Uint8Array): Promise<BodyResult> => {
  let decompressed: ReadableStream<Uint8Array>;
  try {
    // Deno types DecompressionStream's writable as `<BufferSource>` while its readable is
    // `<Uint8Array>`, so the pair does not match `pipeThrough`'s chunk type even though it is
    // pipe-compatible at runtime; the cast through `unknown` bridges that lib mismatch only.
    const transform = new DecompressionStream("gzip") as unknown as TransformStream<Uint8Array, Uint8Array>;
    decompressed = streamOf(compressed).pipeThrough(transform);
  } catch {
    return { ok: false, reason: "unreadable" };
  }
  const result = await readStreamCapped(decompressed);
  if (!result.ok) {
    return { ok: false, reason: result.reason === "too_large" ? "too_large" : "unreadable" };
  }
  return { ok: true, text: new TextDecoder().decode(result.bytes) };
};

/**
 * Reads the request body under the byte cap, honouring `Content-Encoding: gzip`.
 *
 * A plain or `identity` body is drained and decoded directly. A `gzip` body is drained to
 * its *compressed* cap first, then gunzipped through the *same* cap, so compression cannot
 * smuggle a payload past MAX_BODY_BYTES. Any other coding (`br`, `deflate`, a chain) is
 * refused as `unsupported_encoding`: the client is the game, which sends plain JSON or gzip,
 * so an unexpected coding is a bug to surface rather than guess at. A `Content-Length`
 * header, when present, is the cheap fast path before any stream is touched.
 */
const readBody = async (request: Request): Promise<BodyResult> => {
  const encoding = (request.headers.get("content-encoding") ?? "").trim().toLowerCase();
  if (encoding !== "" && encoding !== "identity" && encoding !== "gzip") {
    return { ok: false, reason: "unsupported_encoding" };
  }
  const declared = Number(request.headers.get("content-length") ?? Number.NaN);
  if (Number.isFinite(declared) && declared > MAX_BODY_BYTES) {
    return { ok: false, reason: "too_large" };
  }
  if (request.body === null) return { ok: true, text: "" };

  const raw = await readStreamCapped(request.body);
  if (!raw.ok) return { ok: false, reason: raw.reason };
  if (encoding === "gzip") return gunzipCapped(raw.bytes);
  return { ok: true, text: new TextDecoder().decode(raw.bytes) };
};

/**
 * The one JSON response shape. Every response carries `cache-control: no-store` (a telemetry
 * answer is per-request and must never be cached by an intermediary) and
 * `x-content-type-options: nosniff` (the type is declared here, so a browser must not
 * re-sniff it). The caller's own headers win, so a `429` keeps its `Retry-After`.
 */
const json = (body: unknown, status = 200, headers: Record<string, string> = {}): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: {
      "content-type": "application/json",
      "cache-control": "no-store",
      "x-content-type-options": "nosniff",
      ...headers,
    },
  });

/**
 * The correlation id the edge gateway stamped, or "" when the request arrived without one.
 *
 * The gateway forwards its own `cf-ray` as `x-request-id` (Server/gateway/worker.ts), so a
 * request that came through it can be followed across both log streams; a direct hit on the
 * *.supabase.co URL carries neither and logs without an id.
 */
/**
 * The shape a correlation id may take. The value ends up in a log line, so a hostile header
 * could otherwise bloat it, or inject a newline that forges a second line; anything that is
 * not this shape is discarded in favour of the next candidate (or a fresh uuid).
 */
const SAFE_REQUEST_ID = /^[A-Za-z0-9._-]{1,64}$/;

const requestIdOf = (headers: Headers): string => {
  const given = headers.get("x-request-id");
  if (given && SAFE_REQUEST_ID.test(given.trim())) return given.trim();
  const ray = headers.get("cf-ray");
  return ray && SAFE_REQUEST_ID.test(ray.trim()) ? ray.trim() : "";
};

/**
 * The shape a client version may take: a token, not free text. It reaches a log line, so the cap
 * and the character class are what stop a hostile header bloating that line or injecting a
 * newline into it. The same pattern the edge gateway applies (Server/gateway/worker.ts), so both
 * layers agree on what a build string is.
 */
const SAFE_CLIENT_VERSION = /^[A-Za-z0-9._+-]{1,32}$/;

/**
 * The build that sent the batch, so a `stored` line answers "which client version is this?"
 * without anyone parsing an event body.
 *
 * `x-client-version` is preferred - Managers/TelemetryUploader.gd sets it, and through the edge
 * gateway it is already the sanitised value that gateway rebuilt - and the token inside a
 * `User-Agent` (`HololiveTheProphecy/<version>`, or Godot's own `GodotEngine/4.x`) is the
 * fallback for a direct hit on the *.supabase.co URL. An absent or unsafe value yields `""`,
 * which the log simply omits: this is a diagnostic, never a gate, so a batch is never refused
 * because of it.
 */
const clientVersionOf = (headers: Headers): string => {
  const declared = headers.get("x-client-version");
  if (declared) {
    const trimmed = declared.trim();
    if (SAFE_CLIENT_VERSION.test(trimmed)) return trimmed;
  }
  const agent = headers.get("user-agent") ?? "";
  const match = /(?:HololiveTheProphecy|GodotEngine)\/([A-Za-z0-9._+-]{1,32})/i.exec(agent);
  return match === null ? "" : match[1];
};

/** The RPC the Edge Function calls. Its write order and write-once rule live in 009. */
export const INGEST_RPC = "ingest_telemetry_batch";

/**
 * The seven row groups `collectBatch` produces, keyed by the names the RPC reads.
 *
 * Each key is exactly one section of the batch, so the SQL owns the write order and the
 * "this half is already sealed" rule without knowing anything about the event shapes.
 * The split matters: a batch can hold only one part of a record (a run split across the
 * MAX_EVENTS boundary, or a file whose first line was truncated), so `run_skeletons`
 * guarantees a parent for a turn/decision, `run_starts` / `turn_starts` fill the start
 * columns and `run_ends` / `turn_ends` the result columns, and each update touches only
 * its own half.
 */
export const payloadFor = (rows: ReturnType<typeof collectBatch>): Record<string, Row[]> => ({
  balance_versions: rows.balance,
  run_skeletons: rows.runSkeletons,
  run_starts: rows.runStarts,
  run_ends: rows.runEnds,
  turn_starts: rows.turnStarts,
  turn_ends: rows.turnEnds,
  decisions: rows.decisions,
});

/** The count keys the RPC returns, in one place so the response cannot drift from the SQL. */
export const STORED_KEYS = [
  "balance_versions",
  "run_skeletons",
  "run_starts",
  "run_ends",
  "turn_starts",
  "turn_ends",
  "decisions",
] as const;

/** Every section at zero, for a batch that carries nothing the database can store. */
const zeroStored = (): Record<string, number> =>
  Object.fromEntries(STORED_KEYS.map((key) => [key, 0] as const)) as Record<string, number>;

/**
 * The drop counters worth logging: only the non-zero ones, so a clean batch's `stored` line
 * stays byte-for-byte what it was before this existed. A non-empty result is the signal an
 * operator alerts on - a client whose events the server cannot use, which otherwise reads
 * as a perfectly healthy `200 OK`.
 */
const droppedFields = (dropped: DroppedEvents): Record<string, number> => {
  const fields: Record<string, number> = {};
  if (dropped.malformed > 0) fields.dropped_malformed = dropped.malformed;
  if (dropped.schema > 0) fields.dropped_schema = dropped.schema;
  if (dropped.runId > 0) fields.dropped_run_id = dropped.runId;
  if (dropped.eventId > 0) fields.dropped_event_id = dropped.eventId;
  if (dropped.type > 0) fields.dropped_unknown_type = dropped.type;
  return fields;
};

/**
 * The count to report per section: what the RPC actually wrote (its `GET DIAGNOSTICS
 * ROW_COUNT` per statement, so a replayed batch reads back as zeros), falling back to the
 * number of rows submitted when the RPC answered with something else.
 */
const storedCounts = (
  batch: Record<string, Row[]>,
  data: unknown,
): Record<string, number> => {
  const reported = (data && typeof data === "object" ? data : {}) as Record<string, unknown>;
  return Object.fromEntries(
    STORED_KEYS.map((key) => {
      const value = reported[key];
      return [key, typeof value === "number" ? value : batch[key].length] as const;
    }),
  ) as Record<string, number>;
};

/**
 * Builds the request handler: validate the envelope, materialise the rows the SQL views
 * need, and hand the whole batch to one RPC. The database writes every section in one
 * transaction, so a failure rolls the batch back instead of leaving it half-applied; the
 * client keeps the file queued and retries it, which is safe because every write is
 * idempotent (and, for each half of a record, write-once).
 */
export const createIngestHandler =
  (deps: IngestDeps) =>
  async (request: Request): Promise<Response> => {
    if (request.method !== "POST") return json({ error: "POST only" }, 405);

    // Every log line for this request carries the gateway's correlation id, when it sent
    // one, so an operator can join a Worker line to the function line for the same request.
    const requestId = requestIdOf(request.headers);
    // Resolved once and attached to every line this request logs, so the `stored` line can be
    // filtered by build without anyone parsing an event body (see clientVersionOf).
    const clientVersion = clientVersionOf(request.headers);
    // The clock is read once at the start, so a completion line's `duration_ms` measures the
    // whole request (validation, rate limit and the ingest RPC) rather than just the RPC.
    const now = deps.now ?? (() => Date.now());
    const started = now();
    const log = (event: Record<string, unknown>): void => {
      const line: Record<string, unknown> = { ...event };
      if (requestId) line.request_id = requestId;
      if (clientVersion) line.client_version = clientVersion;
      deps.log?.(line);
    };

    const url = deps.getEnv("SUPABASE_URL");
    const key = deps.getEnv("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !key) return json({ error: "server not configured" }, 500);

    // Rate limiting is enforced before anything expensive happens. The gateway secret is
    // checked first and cheaply: when the deployment puts an edge gateway in front (see
    // Server/gateway/), a request that skips it by hitting the *.supabase.co URL directly
    // cannot present the secret, so it is refused here without reading its body.
    const rateConfig = loadRateLimitConfig(deps.getEnv);
    if (rateConfig.wanted && !rateConfig.enabled) {
      // Asked for but incomplete: without a salt the client address would be hashed with a
      // guessable constant, so the limiter stays off. Log it rather than silently pass.
      log({ stage: "rate_limit", outcome: "misconfigured", reason: "missing_salt" });
    }
    if (rateConfig.gatewaySecret === "" && rateConfig.gatewaySecretPrevious !== "") {
      // A grace secret with no current one is a half-finished rotation: `gatewaySecretOk` answers
      // true for an empty `expected` whatever `previous` holds, so the enforcement an operator
      // thinks is on would silently be off. Say it on the same line the missing salt uses.
      log({ stage: "rate_limit", scope: "gateway", outcome: "misconfigured", reason: "previous_without_current" });
    }
    if (!gatewaySecretOk(request.headers, rateConfig.gatewaySecret, rateConfig.gatewaySecretPrevious)) {
      log({ stage: "rate_limit", scope: "gateway", outcome: "rejected" });
      // SYNC: .github/workflows/deploy_gateway.yml greps this body for "gateway required".
      return json({ error: "gateway required" }, 403);
    }

    // Refuse an over-large body before reading it into memory. `Content-Length` is the
    // cheap check; the byte count of the stream actually read is the backstop when the
    // header is absent (a chunked body) or a lie.
    const body = await readBody(request);
    if (!body.ok) {
      if (body.reason === "too_large") return json({ error: "payload too large" }, 413);
      if (body.reason === "unsupported_encoding") {
        return json({ error: "unsupported content-encoding" }, 415);
      }
      return json({ error: "unreadable body" }, 400);
    }
    const raw: string = body.text;

    let parsed: unknown;
    try {
      parsed = JSON.parse(raw);
    } catch {
      return json({ error: "invalid JSON body" }, 400);
    }
    // `JSON.parse("null")` and a bare primitive both succeed, and reading `.events` off either
    // then throws a TypeError that would leave the caller with an unhandled 500. The envelope
    // has to be a plain object for the batch contract to mean anything.
    if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
      return json({ error: "invalid JSON body" }, 400);
    }
    const payload = parsed as { events?: unknown };

    const events = Array.isArray(payload.events) ? payload.events as Event[] : [];
    // Every section at zero - the same shape the RPC's own answer has - so a client never has
    // to special-case a batch that carries nothing.
    if (events.length === 0) return json({ stored: zeroStored() });
    if (events.length > MAX_BATCH) return json({ error: "batch too large" }, 413);

    const db = deps.createDb(url, key);

    // Bound the request volume before the write. Every non-empty batch costs its event
    // count against the per-IP window and the global breaker (migration 010), so an
    // anon-key holder cannot flood synthetic runs or burn database quota. The check is one
    // atomic RPC; a counter that cannot be reached fails open (logged) so a database blip
    // never turns into data loss, since the ingest RPC below would fail on the same blip.
    let rateLimitHeaders: Record<string, string> = {};
    if (rateConfig.enabled) {
      const outcome = await enforceRateLimit(
        db,
        clientIpFrom(request.headers, rateConfig.gatewaySecret !== ""),
        events.length,
        rateConfig,
        log,
      );
      if (!outcome.ok) {
        return json(
          { error: "rate limited", scope: outcome.scope, retry_after: outcome.retryAfterSeconds },
          429,
          outcome.headers,
        );
      }
      // An allowed request still carries its remaining budget, so a client can pace itself
      // instead of learning the cap by being refused.
      rateLimitHeaders = outcome.headers;
    }

    const rows = collectBatch(events);
    const batch = payloadFor(rows);

    // A batch whose every event was unusable - a bad uuid, an unknown schema version -
    // leaves nothing to write, so it succeeds with zero counts and never reaches the
    // database. That is deliberate: a 500 would read as transient and be retried, so a
    // permanently unusable batch has to come back as a success that stored nothing. The
    // drop counts are still logged, which is the only place a schema drift becomes visible.
    if (STORED_KEYS.every((section) => batch[section].length === 0)) {
      log({
        stage: "stored",
        events: events.length,
        duration_ms: now() - started,
        ...zeroStored(),
        ...droppedFields(rows.dropped),
      });
      return json({ stored: zeroStored() }, 200, rateLimitHeaders);
    }

    // One RPC for the whole batch. The database writes the sections in the documented
    // order and seals each half of a record, so a failure here rolls every write back
    // and a replayed batch updates nothing. The real error is logged server-side and
    // answered with a generic 500 so a Postgres/PostgREST message (schema names,
    // constraint names) is never reflected back to whoever holds the public key.
    const { data, error } = await db.rpc(INGEST_RPC, { payload: batch });
    if (error) {
      log({
        stage: "rpc",
        fn: INGEST_RPC,
        message: error.message,
        events: events.length,
        duration_ms: now() - started,
      });
      return json({ error: "ingest failed" }, 500);
    }

    const stored = storedCounts(batch, data);
    log({
      stage: "stored",
      events: events.length,
      duration_ms: now() - started,
      ...stored,
      ...droppedFields(rows.dropped),
    });
    return json({ stored }, 200, rateLimitHeaders);
  };
