// HTTP handler for the telemetry-ingest Edge Function.
//
// Everything transport-level lives behind an injectable seam (getEnv / createDb / log /
// now); the write order and the write-once rule live in the database (migration 009,
// `public.ingest_telemetry_batch`). Tests drive it offline:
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
import {
  MAX_BODY_BYTES,
  clientVersionFromHeaders,
  isSupportedContentEncoding,
  json,
  readStreamCapped,
  sanitizedRequestId,
} from "../_shared/telemetry_http.ts";

export { MAX_BODY_BYTES };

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

/** The outcome of reading a request body, once `Content-Encoding` is honoured. */
type BodyResult =
  | { ok: true; text: string }
  | { ok: false; reason: "too_large" | "unreadable" | "unsupported_encoding" };

/** Feeds one in-memory buffer into a stream, so a decompressor can read it. */
const streamOf = (bytes: Uint8Array): ReadableStream<Uint8Array> =>
  new ReadableStream({
    start(controller) {
      controller.enqueue(bytes);
      controller.close();
    },
  });

/** Gunzips through the capped reader so a zip bomb stops at MAX_BODY_BYTES. */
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

/** Reads the request body under the shared byte cap, honouring Content-Encoding: gzip. */
const readBody = async (request: Request): Promise<BodyResult> => {
  const encoding = (request.headers.get("content-encoding") ?? "").trim().toLowerCase();
  if (!isSupportedContentEncoding(encoding)) {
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

/** Correlation id the edge gateway stamped (x-request-id first, then cf-ray), else "". */
const requestIdOf = (headers: Headers): string =>
  sanitizedRequestId(headers.get("x-request-id")) || sanitizedRequestId(headers.get("cf-ray"));

/** The RPC the Edge Function calls. Its write order and write-once rule live in 009. */
export const INGEST_RPC = "ingest_telemetry_batch";

/** The seven row groups `collectBatch` produces, keyed by the names the ingest RPC reads. */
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

/** Only the non-zero drop counters, so a clean batch's `stored` line stays unchanged. */
const droppedFields = (dropped: DroppedEvents): Record<string, number> => {
  const fields: Record<string, number> = {};
  if (dropped.malformed > 0) fields.dropped_malformed = dropped.malformed;
  if (dropped.schema > 0) fields.dropped_schema = dropped.schema;
  if (dropped.runId > 0) fields.dropped_run_id = dropped.runId;
  if (dropped.eventId > 0) fields.dropped_event_id = dropped.eventId;
  if (dropped.type > 0) fields.dropped_unknown_type = dropped.type;
  return fields;
};

/** What the RPC actually wrote per section (its ROW_COUNTs), else the submitted row count. */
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

/** Validates the envelope, builds the rows and hands the whole batch to one transactional RPC. */
export const createIngestHandler =
  (deps: IngestDeps) =>
  async (request: Request): Promise<Response> => {
    if (request.method !== "POST") return json({ error: "POST only" }, 405);

    // Every log line for this request carries the gateway's correlation id, when it sent
    // one, so an operator can join a Worker line to the function line for the same request.
    const requestId = requestIdOf(request.headers);
    // Resolved once for the whole request and attached to every line this request logs.
    const clientVersion = clientVersionFromHeaders(request.headers);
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
