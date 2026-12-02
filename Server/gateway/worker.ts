// Edge gateway in front of the telemetry-ingest Edge Function.
//
// This is the outermost rate-limit layer, and the only one that sees the client at all:
// it runs on Cloudflare's edge, in front of the Supabase project, so the bulk of a flood
// is refused before a single Supabase Edge Function invocation or database connection is
// spent. Supabase's own gateway does not throttle Edge Functions per IP by default, which
// is why a proxy in front is the recommended first line (Server/README.md, "Abuse limits").
//
// It does four things, and no business logic:
//
//   1. refuses a non-POST, or a body past MAX_BODY_BYTES, before forwarding - the byte
//      count is taken while the stream is read, so a chunked body with no `Content-Length`
//      is refused without being buffered whole;
//   2. applies an approximate per-IP fixed-window request limit in a `RATE_LIMIT` KV
//      namespace, keyed by a salted hash of the address so the store never holds one - and
//      skipped altogether when no salt is configured, because that key would be a bare hash
//      (the authoritative limits still live in the function and the database - see migration
//      010 - so an edge miss is not a gap); a KV error fails *open*, so a counter blip never
//      turns a forwarded request into a 500;
//   3. forwards to the Edge Function with the `X-Gateway-Secret` header the function
//      requires, so traffic that skips the gateway by hitting the *.supabase.co URL
//      directly is refused there, and with an `X-Request-Id` (`cf-ray`) so the gateway's log
//      line and the function's can be joined;
//   4. bounds the wait for the upstream (UPSTREAM_TIMEOUT_MS) and turns a failed forward
//      into a clean 502, so a hung Supabase invocation cannot hold the Worker open.
//
// The request-handling logic is a pure factory of its environment and its `fetch`, so it
// is exercised offline with `node --test` (worker.test.ts) exactly like the Edge
// Function's own modules - no Cloudflare runtime, no network, no KV.
//
//   node --test "Server/gateway/*.test.ts"
//
// Deploy:  wrangler deploy   (see wrangler.toml.example)

/** The slice of a Cloudflare KV namespace this gateway uses. */
export type EdgeStore = {
  get(key: string): Promise<string | null>;
  put(key: string, value: string, options?: { expirationTtl?: number }): Promise<void>;
};

/** The bindings and vars the gateway reads (see wrangler.toml.example). */
export type GatewayEnv = {
  /** The full URL of the deployed Edge Function. */
  SUPABASE_INGEST_URL: string;
  /** Shared secret the Edge Function checks; must match INGEST_GATEWAY_SECRET there. */
  INGEST_GATEWAY_SECRET?: string;
  /** The KV namespace holding the per-IP counters. */
  RATE_LIMIT: EdgeStore;
  /**
   * Salt for the hashed counter key (`wrangler secret put RATE_LIMIT_SALT`). Without it the
   * key would be a bare SHA-256 of an address, which the whole IPv4 space is small enough to
   * enumerate - so the counter is skipped rather than written that way, and a
   * `misconfigured` line is logged (the same posture the function takes without its salt).
   */
  RATE_LIMIT_SALT?: string;
  EDGE_WINDOW_SECONDS?: string;
  EDGE_MAX_REQUESTS?: string;
};

/** The seams a test drives in place of the Cloudflare runtime. */
export type GatewayDeps = {
  fetch: (request: Request) => Promise<Response>;
  now: () => number;
  /** Structured server-side log line. Optional, so a test can omit or capture it. */
  log?: (event: Record<string, unknown>) => void;
};

/** Matches the Edge Function's own cap, so the two never disagree on "too large". */
export const MAX_BODY_BYTES = 1_048_576;
export const DEFAULT_EDGE_WINDOW_SECONDS = 60;
/** The edge is an approximate outer filter, so it is looser than the function's own cap. */
export const DEFAULT_EDGE_MAX_REQUESTS = 60;
/**
 * How long the gateway waits for the Edge Function before giving up.
 *
 * A Supabase invocation that hangs would otherwise hold the Worker open until Cloudflare's
 * own hard limit kills it, and the client would see no answer at all. A bounded wait turns
 * that into a clean `502` the client reads as transient and retries. It is applied in the
 * default export's `fetch`, so `createGateway` itself stays free of the runtime.
 */
export const UPSTREAM_TIMEOUT_MS = 25_000;

const json = (body: unknown, status = 200, headers: Record<string, string> = {}): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json", ...headers },
  });

const intEnv = (raw: string | undefined, fallback: number): number => {
  if (raw === undefined || raw.trim() === "") return fallback;
  const value = Number(raw);
  return Number.isFinite(value) && value > 0 ? Math.floor(value) : fallback;
};

/** The client address from the Cloudflare headers, or "unknown" when none was present. */
export const clientKeyOf = (request: Request): string => {
  const direct = request.headers.get("cf-connecting-ip");
  if (direct && direct.trim() !== "") return direct.trim();
  const forwarded = request.headers.get("x-forwarded-for");
  if (forwarded) {
    const first = forwarded.split(",")[0].trim();
    if (first !== "") return first;
  }
  return "unknown";
};

/**
 * The id that ties this request's gateway log line to the Edge Function's own.
 *
 * Cloudflare's `cf-ray` is unique per request and already on every inbound request, so it is
 * preferred; a client-supplied `x-request-id` is honoured next (useful when the game adds
 * one), and otherwise a fresh uuid is generated. It is forwarded as `x-request-id` so the
 * function logs the same value and an incident can be followed across both layers.
 */
export const requestIdOf = (request: Request): string => {
  const ray = request.headers.get("cf-ray");
  if (ray && ray.trim() !== "") return ray.trim();
  const given = request.headers.get("x-request-id");
  if (given && given.trim() !== "") return given.trim();
  return globalThis.crypto.randomUUID();
};

/** The outcome of reading a capped request body. */
type BodyResult =
  | { ok: true; text: string }
  | { ok: false; reason: "too_large" | "unreadable" };

/**
 * Reads the request body while counting *bytes*, so a hostile streamed body - one sent with
 * `Transfer-Encoding: chunked` and no `Content-Length` - cannot be buffered past
 * MAX_BODY_BYTES before it is refused. `request.text()` would read the whole payload into
 * memory first, which is the cost this cap exists to avoid; the Edge Function's handler.ts
 * uses the same reader, so the two layers agree on where "too large" is.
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

/**
 * The KV key for one client in one window: a salted SHA-256 of the normalised address.
 *
 * The raw address is never written to KV - the counter store holds only a hash, so nothing
 * in it names a player (Server/README.md, "Privacy"). The salt is what makes that hash
 * one-way in practice, which is why `spendEdgeWindow` refuses to count without one instead
 * of calling this with an empty salt.
 */
export const clientBucketKey = async (
  address: string,
  salt: string,
  windowIndex: number,
): Promise<string> => {
  const material = `${salt}:${address.trim().toLowerCase()}`;
  const digest = await globalThis.crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(material),
  );
  const hex = Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
  return `rl:${hex}:${windowIndex}`;
};

/**
 * Spends one request against the approximate per-IP fixed window, answering `429` when the
 * client is over it and `null` when the request may proceed.
 *
 * A salt is what makes the counter key one-way, so without one this returns `null` without
 * touching KV at all: the key would be a bare SHA-256 of an address, and the whole IPv4
 * space is small enough to enumerate, so not counting is the lesser evil. The
 * misconfiguration is logged rather than passed over silently, and everything that does not
 * depend on the address still runs - the stateless guards in `createGateway`, and the two
 * layers below it (the function's own window, the database counter in migration 010).
 */
const spendEdgeWindow = async (
  env: GatewayEnv,
  deps: GatewayDeps,
  request: Request,
  requestId: string,
): Promise<Response | null> => {
  const salt = (env.RATE_LIMIT_SALT ?? "").trim();
  if (salt === "") {
    deps.log?.({ stage: "edge_rate_limit", outcome: "misconfigured", reason: "missing_salt", request_id: requestId });
    return null;
  }

  const windowSeconds = intEnv(env.EDGE_WINDOW_SECONDS, DEFAULT_EDGE_WINDOW_SECONDS);
  const maxRequests = intEnv(env.EDGE_MAX_REQUESTS, DEFAULT_EDGE_MAX_REQUESTS);
  const nowSeconds = Math.floor(deps.now() / 1000);
  const windowIndex = Math.floor(nowSeconds / windowSeconds);
  const key = await clientBucketKey(clientKeyOf(request), salt, windowIndex);

  // KV is a network hop and can fail transiently. A counter that cannot be read or written
  // fails *open* (logged) rather than turning every forwarded request into a 500: the
  // authoritative limits live in the function and the database (migration 010), so an edge
  // miss is not a gap.
  let counted: number;
  try {
    const seenRaw = await env.RATE_LIMIT.get(key);
    const seen = Number(seenRaw ?? "0");
    counted = Number.isFinite(seen) ? seen : 0;
  } catch {
    deps.log?.({ stage: "edge_rate_limit", outcome: "fail_open", reason: "kv_error", request_id: requestId });
    return null;
  }

  if (counted >= maxRequests) {
    const retryAfter = Math.max(1, windowSeconds - (nowSeconds - windowIndex * windowSeconds));
    return json(
      { error: "rate limited", retry_after: retryAfter },
      429,
      {
        "Retry-After": String(retryAfter),
        "X-RateLimit-Limit": String(maxRequests),
        "X-RateLimit-Remaining": "0",
      },
    );
  }

  // Cloudflare KV rejects an `expirationTtl` under 60s, so a window shorter than that is
  // floored - otherwise the put throws and turns every forwarded request into a 500.
  const ttl = Math.max(60, windowSeconds * 2);
  try {
    await env.RATE_LIMIT.put(key, String(counted + 1), { expirationTtl: ttl });
  } catch {
    deps.log?.({ stage: "edge_rate_limit", outcome: "fail_open", reason: "kv_error", request_id: requestId });
    return null;
  }
  return null;
};

/**
 * Builds the request handler from its bindings and seams.
 *
 * The counter is a fixed window keyed by a hash of the address plus the window index, so
 * it needs no cleanup - the KV entry expires (`expirationTtl`) once the window and a grace
 * window have passed. KV is only eventually consistent, so this is an *approximate*
 * filter: it reliably stops a script, and the exact limits are enforced again inside the
 * function (migration 010). That trade is deliberate - the edge exists to shed volume, not
 * to be the source of truth. The window is also the only salted part: with no
 * `RATE_LIMIT_SALT` the request is forwarded uncounted (see `spendEdgeWindow`).
 */
export const createGateway =
  (env: GatewayEnv, deps: GatewayDeps) =>
  async (request: Request): Promise<Response> => {
    if (request.method !== "POST") return json({ error: "POST only" }, 405);

    const requestId = requestIdOf(request);

    // The cheap rejections come first, before the body is ever read: the volume shed here
    // is volume the Supabase Edge Function never has to spend an invocation on.
    const declared = Number(request.headers.get("content-length") ?? Number.NaN);
    if (Number.isFinite(declared) && declared > MAX_BODY_BYTES) {
      return json({ error: "payload too large" }, 413);
    }

    const throttled = await spendEdgeWindow(env, deps, request, requestId);
    if (throttled) return throttled;

    // The byte-count guard for a chunked body with no `Content-Length`: the stream is
    // counted as it is read, so a hostile payload is refused without being buffered whole.
    const read = await readBodyCapped(request);
    if (!read.ok) {
      return read.reason === "too_large"
        ? json({ error: "payload too large" }, 413)
        : json({ error: "unreadable body" }, 400);
    }
    const body = read.text;

    // The header is this gateway's own proof of origin, so it is always rebuilt from this
    // deployment's configuration - a caller-supplied value is deleted first, or a client
    // could forward its own guess while the gateway itself had none configured. `Host` is
    // dropped for the same reason: it names the gateway, and the upstream host comes from
    // `SUPABASE_INGEST_URL`.
    const headers = new Headers(request.headers);
    headers.delete("host");
    headers.delete("x-gateway-secret");
    if (env.INGEST_GATEWAY_SECRET) headers.set("x-gateway-secret", env.INGEST_GATEWAY_SECRET);
    // The correlation id this gateway logged, so the Edge Function's lines carry the same
    // value and an incident can be followed across both.
    headers.set("x-request-id", requestId);

    // A hung or failing upstream must not hang the client: the wait is bounded
    // (UPSTREAM_TIMEOUT_MS, applied in the default export's fetch) and any rejection is
    // turned into a clean 502 the client reads as transient and retries.
    try {
      return await deps.fetch(new Request(env.SUPABASE_INGEST_URL, { method: "POST", headers, body }));
    } catch (error) {
      deps.log?.({ stage: "forward", outcome: "error", request_id: requestId, message: String(error) });
      return json({ error: "upstream unavailable" }, 502);
    }
  };

export default {
  fetch: (request: Request, env: GatewayEnv): Promise<Response> =>
    createGateway(env, {
      // Bounded wait for Supabase, so a hung invocation answers 502 instead of hanging the
      // Worker until Cloudflare's own hard kill.
      fetch: (outbound: Request) =>
        fetch(outbound, { signal: AbortSignal.timeout(UPSTREAM_TIMEOUT_MS) }),
      now: () => Date.now(),
      // The one line a deployer can alert on: it means the edge counter is not running.
      log: (event: Record<string, unknown>) => console.log(JSON.stringify(event)),
    })(request),
};

