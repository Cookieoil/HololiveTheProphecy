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
import type { Event, Row } from "./rows.ts";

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
};

/** The batch size the Edge function accepts, re-exported so a test can pin it. */
export const MAX_BATCH: number = MAX_EVENTS;

/**
 * The largest request body the function will read, in characters of JSON text.
 *
 * The anon key ships inside the client, so the endpoint is reachable by anyone. A batch
 * of 500 events is a few hundred KB at the very most, so a body past this bound is
 * refused before it is parsed - a multi-megabyte body cannot be turned into rows, and
 * reading it only to reject it is the thing the cap exists to avoid.
 */
export const MAX_BODY_BYTES: number = 1_048_576;

/** The outcome of reading a capped request body. */
type BodyResult =
  | { ok: true; text: string }
  | { ok: false; reason: "too_large" | "unreadable" };

/**
 * Reads the request body while counting *bytes*, so a hostile streamed body - one sent
 * with `Transfer-Encoding: chunked` and no `Content-Length` - cannot be buffered past
 * MAX_BODY_BYTES before it is refused. `request.text()` would read the whole payload
 * into memory first, which is the cost this cap exists to avoid. A `Content-Length`
 * header, when present and honest, is the cheap fast path.
 */
const readBodyCapped = async (request: Request): Promise<BodyResult> => {
  const declared = Number(request.headers.get("content-length") ?? Number.NaN);
  if (Number.isFinite(declared) && declared > MAX_BODY_BYTES) {
    return { ok: false, reason: "too_large" };
  }
  if (request.body === null) return { ok: true, text: "" };

  const reader = request.body.getReader();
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
  return { ok: true, text: new TextDecoder().decode(merged) };
};

const json = (body: unknown, status = 200): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });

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

    const url = deps.getEnv("SUPABASE_URL");
    const key = deps.getEnv("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !key) return json({ error: "server not configured" }, 500);

    // Refuse an over-large body before reading it into memory. `Content-Length` is the
    // cheap check; the byte count of the stream actually read is the backstop when the
    // header is absent (a chunked body) or a lie.
    const body = await readBodyCapped(request);
    if (!body.ok) {
      return body.reason === "too_large"
        ? json({ error: "payload too large" }, 413)
        : json({ error: "unreadable body" }, 400);
    }
    const raw: string = body.text;

    let payload: { events?: unknown };
    try {
      payload = JSON.parse(raw) as { events?: unknown };
    } catch {
      return json({ error: "invalid JSON body" }, 400);
    }

    const events = Array.isArray(payload.events) ? payload.events as Event[] : [];
    if (events.length === 0) return json({ stored: { decisions: 0 } });
    if (events.length > MAX_BATCH) return json({ error: "batch too large" }, 413);

    const batch = payloadFor(collectBatch(events));

    // A batch whose every event was unusable - a bad uuid, an unknown schema version -
    // leaves nothing to write, so it succeeds with zero counts and never reaches the
    // database. That is deliberate: a 500 would read as transient and be retried, so a
    // permanently unusable batch has to come back as a success that stored nothing.
    if (STORED_KEYS.every((section) => batch[section].length === 0)) {
      return json({ stored: zeroStored() });
    }

    const db = deps.createDb(url, key);
    // One RPC for the whole batch. The database writes the sections in the documented
    // order and seals each half of a record, so a failure here rolls every write back
    // and a replayed batch updates nothing. The real error is logged server-side and
    // answered with a generic 500 so a Postgres/PostgREST message (schema names,
    // constraint names) is never reflected back to whoever holds the public key.
    const { data, error } = await db.rpc(INGEST_RPC, { payload: batch });
    if (error) {
      deps.log?.({
        stage: "rpc",
        fn: INGEST_RPC,
        message: error.message,
        events: events.length,
      });
      return json({ error: "ingest failed" }, 500);
    }

    const stored = storedCounts(batch, data);
    deps.log?.({ stage: "stored", events: events.length, ...stored });
    return json({ stored });
  };
