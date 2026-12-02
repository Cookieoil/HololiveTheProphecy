// HTTP handler for the telemetry-ingest Edge Function.
//
// index.ts is only the Deno entrypoint: it owns `Deno.serve` and the Supabase client
// import. Every rule - the status codes, the body cap, the envelope validation and the
// exact order the tables are written in - lives here, behind a three-method dependency
// seam:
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
// `node --test`: every status code, the upsert order, the body cap, and a stateful fake
// that replays two batches of one run to prove neither half erases the other. No Deno,
// no network, no database.
//
//   node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"
//   deno check  Server/supabase/functions/telemetry-ingest/index.ts

import { collectBatch, MAX_EVENTS } from "./rows.ts";
import type { Event, Row } from "./rows.ts";

/** The options a write may carry; `ignoreDuplicates` false means "update on conflict". */
export type UpsertOptions = {
  onConflict: string;
  ignoreDuplicates: boolean;
};

/**
 * The only two methods of `SupabaseClient` this function uses, so a test can pass an
 * in-memory fake and production can pass the real client.
 */
export type DbClient = {
  from(table: string): {
    upsert(
      rows: Row[],
      options: UpsertOptions,
    ): PromiseLike<{ error: { message: string } | null }>;
  };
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

/** One ordered write: the table, its conflict target, and whether a retry may update. */
export type Write = {
  table: string;
  rows: Row[];
  options: UpsertOptions;
};

const json = (body: unknown, status = 200): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });

/**
 * The exact order the tables must be written in.
 *
 * A run's events can straddle the batch boundary, so a batch may hold only one part of
 * a record - or, for a run longer than MAX_EVENTS, no start or end half at all.
 *
 * - The skeleton write comes first and is insert-only: it only guarantees the `run_id`
 *   its turns and decisions point at, and being insert-only it can never blank a row
 *   that is already there.
 * - The start halves then update their own columns (`ignoreDuplicates: false`), so a
 *   start batch that arrives *after* an end-only batch still fills them in - the failure
 *   that used to leave a run with a null `balance_hash` and `run_seed`.
 * - The end halves update theirs. Start and end own disjoint column sets, so neither
 *   direction can blank the other; rows.test.ts pins that.
 * - Children last, both so the parent exists (the foreign keys resolve) and so a
 *   partially applied batch leaves orphans rather than dangling references.
 */
export const writesFor = (rows: ReturnType<typeof collectBatch>): Write[] => [
  {
    table: "balance_versions",
    rows: rows.balance,
    options: { onConflict: "balance_hash", ignoreDuplicates: true },
  },
  {
    table: "telemetry_runs",
    rows: rows.runSkeletons,
    options: { onConflict: "run_id", ignoreDuplicates: true },
  },
  {
    table: "telemetry_runs",
    rows: rows.runStarts,
    options: { onConflict: "run_id", ignoreDuplicates: false },
  },
  {
    table: "telemetry_runs",
    rows: rows.runEnds,
    options: { onConflict: "run_id", ignoreDuplicates: false },
  },
  {
    table: "telemetry_turns",
    rows: rows.turnStarts,
    options: { onConflict: "run_id,turn_number", ignoreDuplicates: false },
  },
  {
    table: "telemetry_turns",
    rows: rows.turnEnds,
    options: { onConflict: "run_id,turn_number", ignoreDuplicates: false },
  },
  {
    table: "telemetry_decisions",
    rows: rows.decisions,
    options: { onConflict: "event_id", ignoreDuplicates: true },
  },
];

/**
 * Builds the request handler: validate the envelope, materialise the rows the SQL
 * views need, write them in order. A database error aborts the batch with a 500 so the
 * client keeps the file queued and retries it, which is safe because every write is
 * idempotent.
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

    const db = deps.createDb(url, key);
    const rows = collectBatch(events);

    for (const write of writesFor(rows)) {
      if (write.rows.length === 0) continue;
      const { error } = await db.from(write.table).upsert(write.rows, write.options);
      if (error) {
        // Log the real error server-side; answer the client with a generic 500 so a
        // Postgres/PostgREST message (schema names, constraint names) is never
        // reflected back to whoever holds the public key. A 500 is transient to the
        // client, so the file stays queued and is retried - which is why a *permanent*
        // failure (a bad id, an over-large field) is dropped in rows.ts, not left to
        // surface here.
        deps.log?.({
          stage: "write",
          table: write.table,
          message: error.message,
          events: events.length,
        });
        return json({ error: "ingest failed" }, 500);
      }
    }

    const stored = {
      balance_versions: rows.balance.length,
      run_skeletons: rows.runSkeletons.length,
      run_starts: rows.runStarts.length,
      run_ends: rows.runEnds.length,
      turn_starts: rows.turnStarts.length,
      turn_ends: rows.turnEnds.length,
      decisions: rows.decisions.length,
    };
    deps.log?.({ stage: "stored", events: events.length, ...stored });
    return json({ stored });
  };
