// Edge gateway in front of the telemetry-ingest Edge Function.
//
// This is the outermost rate-limit layer, and the only one that sees the client at all:
// it runs on Cloudflare's edge, in front of the Supabase project, so the bulk of a flood
// is refused before a single Supabase Edge Function invocation or database connection is
// spent. Supabase's own gateway does not throttle Edge Functions per IP by default, which
// is why a proxy in front is the recommended first line (Server/README.md, "Abuse limits").
//
// It does three things, and no business logic:
//
//   1. refuses a non-POST, or a body past MAX_BODY_BYTES, before forwarding;
//   2. applies an approximate per-IP fixed-window request limit with a `RATE_LIMIT` KV
//      namespace (the authoritative limits still live in the function and the database -
//      see migration 010 - so an edge miss is not a gap);
//   3. forwards to the Edge Function with the `X-Gateway-Secret` header the function
//      requires, so traffic that skips the gateway by hitting the *.supabase.co URL
//      directly is refused there.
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
  EDGE_WINDOW_SECONDS?: string;
  EDGE_MAX_REQUESTS?: string;
};

/** The seams a test drives in place of the Cloudflare runtime. */
export type GatewayDeps = {
  fetch: (request: Request) => Promise<Response>;
  now: () => number;
};

/** Matches the Edge Function's own cap, so the two never disagree on "too large". */
export const MAX_BODY_BYTES = 1_048_576;
export const DEFAULT_EDGE_WINDOW_SECONDS = 60;
/** The edge is an approximate outer filter, so it is looser than the function's own cap. */
export const DEFAULT_EDGE_MAX_REQUESTS = 60;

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
 * Builds the request handler from its bindings and seams.
 *
 * The counter is a fixed window keyed by the client address and the window index, so it
 * needs no cleanup - the KV entry expires (`expirationTtl`) once the window and a grace
 * window have passed. KV is only eventually consistent, so this is an *approximate*
 * filter: it reliably stops a script, and the exact limits are enforced again inside the
 * function (migration 010). That trade is deliberate - the edge exists to shed volume, not
 * to be the source of truth.
 */
export const createGateway =
  (env: GatewayEnv, deps: GatewayDeps) =>
  async (request: Request): Promise<Response> => {
    if (request.method !== "POST") return json({ error: "POST only" }, 405);

    // The cheap rejections come first, before the body is ever read: the volume shed here
    // is volume the Supabase Edge Function never has to spend an invocation on.
    const declared = Number(request.headers.get("content-length") ?? Number.NaN);
    if (Number.isFinite(declared) && declared > MAX_BODY_BYTES) {
      return json({ error: "payload too large" }, 413);
    }

    const windowSeconds = intEnv(env.EDGE_WINDOW_SECONDS, DEFAULT_EDGE_WINDOW_SECONDS);
    const maxRequests = intEnv(env.EDGE_MAX_REQUESTS, DEFAULT_EDGE_MAX_REQUESTS);
    const nowSeconds = Math.floor(deps.now() / 1000);
    const windowIndex = Math.floor(nowSeconds / windowSeconds);
    const key = `rl:${clientKeyOf(request)}:${windowIndex}`;

    const seenRaw = await env.RATE_LIMIT.get(key);
    const seen = Number(seenRaw ?? "0");
    const counted = Number.isFinite(seen) ? seen : 0;
    if (counted >= maxRequests) {
      const retryAfter = Math.max(1, windowSeconds - (nowSeconds - windowIndex * windowSeconds));
      return json(
        { error: "rate limited", retry_after: retryAfter },
        429,
        { "Retry-After": String(retryAfter) },
      );
    }
    await env.RATE_LIMIT.put(key, String(counted + 1), { expirationTtl: windowSeconds * 2 });

    // One more byte-count guard for a chunked body with no `Content-Length`.
    const body = await request.text();
    if (new TextEncoder().encode(body).length > MAX_BODY_BYTES) {
      return json({ error: "payload too large" }, 413);
    }

    // Stamp the shared secret, so the Edge Function can tell a request that came through
    // the gateway from one aimed straight at the *.supabase.co URL.
    const headers = new Headers(request.headers);
    if (env.INGEST_GATEWAY_SECRET) headers.set("x-gateway-secret", env.INGEST_GATEWAY_SECRET);
    return deps.fetch(new Request(env.SUPABASE_INGEST_URL, { method: "POST", headers, body }));
  };

export default {
  fetch: (request: Request, env: GatewayEnv): Promise<Response> =>
    createGateway(env, {
      fetch: (outbound: Request) => fetch(outbound),
      now: () => Date.now(),
    })(request),
};

