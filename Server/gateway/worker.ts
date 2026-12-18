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
//   2. applies an approximate per-IP fixed-window request limit, keyed by a salted hash of
//      the address so the store never holds one: on Cloudflare's native Rate Limiting
//      binding when one is bound (`RATE_LIMITER`), and on a `RATE_LIMIT` KV namespace
//      otherwise. It is skipped altogether when no salt is configured, because that key
//      would be a bare hash (the authoritative limits still live in the function and the
//      database - see migration 010 - so an edge miss is not a gap); a counter error fails
//      *open*, so a blip never turns a forwarded request into a 500;
//   3. forwards to the Edge Function with the `X-Gateway-Secret` header the function
//      requires, so traffic that skips the gateway by hitting the *.supabase.co URL
//      directly is refused there, with an `X-Client-IP` (the address the edge saw, which
//      Cloudflare would otherwise lose on the subrequest), an `X-Client-Version` (the build
//      that sent the batch, sanitised - see `clientVersionOf` - so an incident can be sliced
//      by client version without anyone parsing a body) and an `X-Request-Id` (`cf-ray`)
//      so the gateway's log line and the function's can be joined;
//   4. bounds the wait for the upstream (UPSTREAM_TIMEOUT_MS) and turns a failed forward into
//      a clean 5xx, so a hung Supabase invocation cannot hold the Worker open: `504` when the
//      wait ran out, `502` when the upstream could not be reached at all. Both are statuses
//      the client reads as transient and retries, but only one of them means "try again in a
//      minute" rather than "the deployment is wrong".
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

/** The slice of Cloudflare's native Rate Limiting binding (`[[ratelimits]]`) this gateway uses. */
export type EdgeRateLimiter = {
  limit(options: { key: string }): Promise<{ success: boolean }>;
};

/** The bindings and vars the gateway reads (see wrangler.toml.example). */
export type GatewayEnv = {
  /** The full URL of the deployed Edge Function. */
  SUPABASE_INGEST_URL: string;
  /** Shared secret the Edge Function checks; must match INGEST_GATEWAY_SECRET there. */
  INGEST_GATEWAY_SECRET?: string;
  /**
   * Cloudflare's native Rate Limiting binding. Preferred over `RATE_LIMIT` when present:
   * its counter is atomic per edge location and carries no per-key write limit, so it keeps
   * counting during a flood - where a KV counter throws on the second write to one key
   * within a second and the gateway then fails open. Optional, so a deployment on a plan
   * without the binding keeps the KV path below.
   */
  RATE_LIMITER?: EdgeRateLimiter;
  /**
   * The KV namespace holding the per-IP counters, used when no native `RATE_LIMITER` is
   * bound. Cloudflare KV allows roughly one write per second per key, so under a flood this
   * path can fail open; it is the fallback, not the recommended primary.
   */
  RATE_LIMIT?: EdgeStore;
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
 * that into a clean `504` the client reads as transient and retries. It is applied in the
 * default export's `fetch`, so `createGateway` itself stays free of the runtime.
 *
 * It is deliberately *above* `Managers/TelemetryUploader.gd`'s `REQUEST_TIMEOUT` (20 s), so a
 * request the game itself gives up on is still answered by the edge rather than abandoned
 * mid-flight - the `504` is then the record of what happened, for the log and for any client
 * that waits longer than the game does. Both are read as transient either way, so nothing is
 * lost whichever fires first.
 */
export const UPSTREAM_TIMEOUT_MS = 25_000;

/**
 * Raised by the default export's `fetch` when `UPSTREAM_TIMEOUT_MS` is exhausted, so the
 * handler can tell "the upstream never answered" from "the upstream refused the connection".
 *
 * They are different verdicts for the caller: a timeout is `504 Gateway Timeout` (the request
 * may well succeed if retried later), while a connection failure is `502 Bad Gateway`. Both are
 * 5xx and the client retries either, but an operator reading the logs needs to know which - a
 * slow upstream and a broken one have different playbooks (Server/OPS_RUNBOOK.md section 1).
 *
 * It is exported so `worker.test.ts` can throw it through the `fetch` seam: the real
 * `AbortSignal.timeout` is a runtime detail of the default export, and a test that had to
 * reproduce it would be testing `AbortSignal`, not this gateway.
 */
export class UpstreamTimeout extends Error {
  constructor() {
    super(`the upstream did not answer within ${UPSTREAM_TIMEOUT_MS}ms`);
    this.name = "UpstreamTimeout";
  }
}

/**
 * The one JSON response shape. Every response the gateway builds itself carries
 * `cache-control: no-store` (a telemetry answer is per-request and must never be cached by
 * an intermediary) and `x-content-type-options: nosniff` (the type is declared here, so a
 * browser must not re-sniff it). The caller's own headers win, so a `429` keeps its
 * `Retry-After`.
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
 * Whether a request declares a JSON body.
 *
 * The game client always sends `application/json`, so anything else is refused at the edge
 * before it spends a Supabase Edge Function invocation - a proxy whose only job is to shed
 * traffic should not forward a body the function cannot use. The charset parameter is
 * allowed (`application/json; charset=utf-8`) and the type is matched case-insensitively.
 */
export const isJsonContentType = (raw: string | null): boolean => {
  if (raw === null) return false;
  return (raw.split(";", 1)[0] ?? "").trim().toLowerCase() === "application/json";
};

/**
 * The only inbound headers forwarded to the Edge Function.
 *
 * `authorization` and `apikey` are what the Supabase gateway verifies the JWT with
 * (`verify_jwt = true` in Server/supabase/config.toml), so dropping them would answer every
 * production request with a 401. `content-encoding` is what tells the function the body is
 * gzip, and `user-agent` is its fallback source for the client version. Everything else - a
 * hop-by-hop header, a request-smuggling vector, a client's own `x-gateway-secret` or
 * `x-client-ip` - is rebuilt or intentionally dropped before the forward.
 */
export const FORWARDED_HEADERS: readonly string[] = [
  "accept",
  "apikey",
  "authorization",
  "content-encoding",
  "content-type",
  "user-agent",
];

const intEnv = (raw: string | undefined, fallback: number): number => {
  if (raw === undefined || raw.trim() === "") return fallback;
  const value = Number(raw);
  return Number.isFinite(value) && value > 0 ? Math.floor(value) : fallback;
};

/** The client address from the Cloudflare headers, or "" when none was present. */
export const clientKeyOf = (request: Request): string => {
  const direct = request.headers.get("cf-connecting-ip");
  if (direct && direct.trim() !== "") return direct.trim();
  const forwarded = request.headers.get("x-forwarded-for");
  if (forwarded) {
    const first = forwarded.split(",")[0].trim();
    if (first !== "") return first;
  }
  return "";
};

/**
 * The shape a correlation id may take. It is logged and forwarded, so a hostile header could
 * otherwise bloat the log or inject a newline that forges a line; anything else is dropped in
 * favour of the next candidate (or a fresh uuid).
 */
const SAFE_REQUEST_ID = /^[A-Za-z0-9._-]{1,64}$/;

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
  if (ray && SAFE_REQUEST_ID.test(ray.trim())) return ray.trim();
  const given = request.headers.get("x-request-id");
  if (given && SAFE_REQUEST_ID.test(given.trim())) return given.trim();
  return globalThis.crypto.randomUUID();
};

/**
 * The shape a client version may take: a token, not free text. It is logged and forwarded, so
 * the cap and the character class are what stop a hostile header bloating a log line or
 * injecting a newline into it.
 */
const SAFE_CLIENT_VERSION = /^[A-Za-z0-9._+-]{1,32}$/;

/**
 * The build that sent the batch, so a log line answers "which client version is this?" without
 * anyone parsing the request body.
 *
 * `x-client-version` is preferred, because Managers/TelemetryUploader.gd sends it explicitly and
 * it is then the same value the client itself believes it is. Failing that, the token inside the
 * `User-Agent` is used: Godot's own default is `GodotEngine/4.x (stable; ...)`, and the game
 * overrides it with `HololiveTheProphecy/<version>`, so either form resolves to a version
 * string. An absent or unsafe value yields `""`, which the forward simply omits - the header is
 * a diagnostic, never a gate, so an unparsable one must not refuse the batch.
 */
export const clientVersionOf = (request: Request): string => {
  const declared = request.headers.get("x-client-version");
  if (declared) {
    const trimmed = declared.trim();
    if (SAFE_CLIENT_VERSION.test(trimmed)) return trimmed;
  }
  const agent = request.headers.get("user-agent") ?? "";
  const match = /(?:HololiveTheProphecy|GodotEngine)\/([A-Za-z0-9._+-]{1,32})/i.exec(agent);
  return match === null ? "" : match[1];
};

/** The outcome of reading a capped request body. */
type BodyResult =
  | { ok: true; bytes: Uint8Array }
  | { ok: false; reason: "too_large" | "unreadable" };

/**
 * Reads the request body while counting *bytes*, so a hostile streamed body - one sent with
 * `Transfer-Encoding: chunked` and no `Content-Length` - cannot be buffered past
 * MAX_BODY_BYTES before it is refused. `request.text()` would read the whole payload into
 * memory first, which is the cost this cap exists to avoid; the Edge Function's handler.ts
 * uses the same cap, so the two layers agree on where "too large" is.
 *
 * The bytes are returned *undecoded*, so the gateway forwards the body it received. That is
 * what keeps a `Content-Encoding: gzip` request intact: decoding it to text here would
 * corrupt the compressed stream before the function could decompress it. The compressed body
 * is what the cap bounds at the edge; the function bounds the decompressed size.
 */
const readBodyCapped = async (request: Request): Promise<BodyResult> => {
  const declared = Number(request.headers.get("content-length") ?? Number.NaN);
  if (Number.isFinite(declared) && declared > MAX_BODY_BYTES) {
    return { ok: false, reason: "too_large" };
  }
  if (request.body === null) return { ok: true, bytes: new Uint8Array(0) };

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
  return { ok: true, bytes: merged };
};

/**
 * The forwarded request body, as an `ArrayBuffer` slice. Deno's `BodyInit` union only accepts
 * a non-shared `ArrayBuffer`-backed view, and a `Uint8Array` widened to `<ArrayBufferLike>`
 * does not satisfy it structurally - slicing the exact range yields the `ArrayBuffer` it wants
 * without changing the bytes.
 */
const asRequestBody = (bytes: Uint8Array): ArrayBuffer =>
  bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;

/**
 * The one-way key for a client address: a salted SHA-256 of the normalised address.
 *
 * The raw address is never stored - neither KV nor the native limiter holds anything but a
 * hash, so nothing there names a player (Server/README.md, "Privacy"). The salt is what makes
 * that hash one-way in practice, which is why `spendEdgeWindow` refuses to count without one
 * instead of calling this with an empty salt.
 */
export const clientHash = async (address: string, salt: string): Promise<string> => {
  const material = `${salt}:${address.trim().toLowerCase()}`;
  const digest = await globalThis.crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(material),
  );
  const hex = Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
  return `rl:${hex}`;
};

/**
 * The KV key for one client in one window: the client hash plus the fixed-window index, so a
 * new window is a new key and the entry expires (`expirationTtl`) once the window is over.
 */
export const clientBucketKey = async (
  address: string,
  salt: string,
  windowIndex: number,
): Promise<string> => `${await clientHash(address, salt)}:${windowIndex}`;

/**
 * Spends one request against the edge rate limit, answering `429` when the client is over it
 * and `null` when the request may proceed.
 *
 * The counter runs on Cloudflare's native Rate Limiting binding when one is bound (atomic,
 * no per-key write limit), and on the `RATE_LIMIT` KV namespace otherwise. A salt is what
 * makes the counter key one-way, so without one this returns `null` without counting at all:
 * the key would be a bare SHA-256 of an address, and the whole IPv4 space is small enough to
 * enumerate, so not counting is the lesser evil. The misconfiguration is logged rather than
 * passed over silently, and everything that does not depend on the address still runs - the
 * stateless guards in `createGateway`, and the two layers below it (the function's own
 * window, the database counter in migration 010).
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
  if (env.RATE_LIMITER) return spendNativeWindow(env, deps, request, requestId, salt);
  if (env.RATE_LIMIT) return spendKvWindow(env, deps, request, requestId, salt);
  // A salt but no store: the counter cannot run, and saying so beats a silent pass-through.
  deps.log?.({ stage: "edge_rate_limit", outcome: "misconfigured", reason: "no_store", request_id: requestId });
  return null;
};

/**
 * The preferred counter: Cloudflare's native Rate Limiting binding.
 *
 * The window and the limit are configured on the binding (`[[ratelimits]]` in
 * wrangler.toml), so this only keys the request and reads the verdict. The binding is atomic
 * per edge location and imposes no per-key write limit, which is what keeps it counting
 * through a flood - the exact case a KV counter gives up on (one write per second per key,
 * then a throw and a fail-open). A binding error fails *open* (logged), the same posture as
 * the KV path, because the authoritative limits live in the function and the database.
 */
const spendNativeWindow = async (
  env: GatewayEnv,
  deps: GatewayDeps,
  request: Request,
  requestId: string,
  salt: string,
): Promise<Response | null> => {
  const limiter = env.RATE_LIMITER;
  if (!limiter) return null;
  const key = await clientHash(clientKeyOf(request), salt);
  let decision: { success: boolean };
  try {
    decision = await limiter.limit({ key });
  } catch {
    deps.log?.({ stage: "edge_rate_limit", outcome: "fail_open", reason: "limiter_error", request_id: requestId });
    return null;
  }
  if (decision.success) return null;

  const windowSeconds = intEnv(env.EDGE_WINDOW_SECONDS, DEFAULT_EDGE_WINDOW_SECONDS);
  const maxRequests = intEnv(env.EDGE_MAX_REQUESTS, DEFAULT_EDGE_MAX_REQUESTS);
  return json(
    { error: "rate limited", retry_after: windowSeconds },
    429,
    {
      "Retry-After": String(windowSeconds),
      "X-RateLimit-Limit": String(maxRequests),
      "X-RateLimit-Remaining": "0",
    },
  );
};

/**
 * The fallback counter: an approximate per-IP fixed window in the `RATE_LIMIT` KV namespace.
 *
 * KV allows roughly one write per second per key, so a flood can make the `put` throw and
 * this path then fails open - which is why the native binding above is preferred wherever a
 * deployment can bind one. Where it cannot, this still sheds a script's traffic, and the
 * function's own window and the database counter remain the authoritative limits.
 */
const spendKvWindow = async (
  env: GatewayEnv,
  deps: GatewayDeps,
  request: Request,
  requestId: string,
  salt: string,
): Promise<Response | null> => {
  const store = env.RATE_LIMIT;
  if (!store) return null;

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
    const seenRaw = await store.get(key);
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
    await store.put(key, String(counted + 1), { expirationTtl: ttl });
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

    // A body that is not JSON can never be a valid batch, so it is refused here - before it
    // costs a Supabase invocation and before it is counted against the rate limit. Like the
    // 405 above and the size cap below, this is a stateless guard on the request itself.
    if (!isJsonContentType(request.headers.get("content-type"))) {
      return json({ error: "unsupported media type" }, 415);
    }

    // A coding the function would refuse anyway is refused here first, so it costs no Supabase
    // invocation: the game sends plain JSON or gzip and nothing else.
    const encoding = (request.headers.get("content-encoding") ?? "").trim().toLowerCase();
    if (encoding !== "" && encoding !== "identity" && encoding !== "gzip") {
      return json({ error: "unsupported content-encoding" }, 415);
    }

    const requestId = requestIdOf(request);
    // Resolved once, then both logged and forwarded: the function's own `stored` line can then
    // be filtered by build without either layer having to parse an event body.
    const clientVersion = clientVersionOf(request);

    // Without its secret the gateway forwards nothing the function can authenticate, so a
    // deployment that set one on the function refuses every request with a 403. Say so on the
    // same per-request log the function uses for its own missing salt.
    if (!env.INGEST_GATEWAY_SECRET) {
      deps.log?.({
        stage: "gateway_secret",
        outcome: "misconfigured",
        reason: "missing_secret",
        request_id: requestId,
      });
    }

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
    const body = read.bytes;

    // An allowlist, not a denylist: only the headers the Edge Function reads (and the two the
    // Supabase gateway needs to verify the JWT) are forwarded, so a hop-by-hop header, a
    // request-smuggling vector or a client-invented `x-*` cannot ride along by default. The
    // gateway's own proof of origin is then always rebuilt from this deployment's
    // configuration, and `host` never survives to name the upstream.
    //
    // The client address is captured from the inbound request before the headers are rebuilt
    // and re-stamped as `x-client-ip`: Cloudflare rewrites `cf-connecting-ip` on a Worker's
    // subrequest, so the Edge Function cannot recover the original from it and would bucket
    // every player behind this PoP together. The function trusts `x-client-ip` only when the
    // gateway secret verified, and a caller-supplied one is simply not forwarded.
    const clientIp = clientKeyOf(request);
    const headers = new Headers();
    for (const name of FORWARDED_HEADERS) {
      const value = request.headers.get(name);
      if (value !== null) headers.set(name, value);
    }
    if (env.INGEST_GATEWAY_SECRET) headers.set("x-gateway-secret", env.INGEST_GATEWAY_SECRET);
    if (clientIp !== "") headers.set("x-client-ip", clientIp);
    if (clientVersion !== "") headers.set("x-client-version", clientVersion);
    // The correlation id this gateway logged, so the Edge Function's lines carry the same
    // value and an incident can be followed across both.
    headers.set("x-request-id", requestId);

    // A hung or failing upstream must not hang the client: the wait is bounded
    // (UPSTREAM_TIMEOUT_MS, applied in the default export's fetch) and a rejection is turned
    // into a status the client reads as transient and retries. The two rejections are kept
    // apart, because they mean different things to whoever reads the logs: `504` is "the
    // upstream never answered" (a slow or wedged invocation) and `502` is "the upstream could
    // not be reached" (DNS, a bad SUPABASE_INGEST_URL, a refused connection). Either way one
    // line records what happened and how long it took, so a latency regression is visible
    // before the client's own timeout starts firing.
    const forwardStarted = deps.now();
    try {
      const upstream = await deps.fetch(
        new Request(env.SUPABASE_INGEST_URL, { method: "POST", headers, body: asRequestBody(body) }),
      );
      deps.log?.({
        stage: "forward",
        outcome: "ok",
        status: upstream.status,
        duration_ms: deps.now() - forwardStarted,
        request_id: requestId,
        client_version: clientVersion,
      });
      return upstream;
    } catch (error) {
      const timedOut = error instanceof UpstreamTimeout;
      deps.log?.({
        stage: "forward",
        outcome: timedOut ? "timeout" : "error",
        duration_ms: deps.now() - forwardStarted,
        request_id: requestId,
        client_version: clientVersion,
        message: String(error),
      });
      return timedOut
        ? json({ error: "upstream timeout" }, 504)
        : json({ error: "upstream unavailable" }, 502);
    }
  };

/**
 * The runtime's own `fetch`, with the wait bounded and its rejection normalised.
 *
 * `AbortSignal.timeout` rejects with a `DOMException` named `TimeoutError`, which is a detail of
 * the Cloudflare/`AbortSignal` implementation rather than of this gateway - so it is translated
 * here into `UpstreamTimeout` and the handler never has to know the runtime's error shape. The
 * name is matched rather than `instanceof` because that `DOMException` comes from the runtime's
 * own realm, where `instanceof` across realms is unreliable. `AbortError` is included because a
 * Worker torn down mid-request surfaces the same way, and "the wait was cut short" is the same
 * answer to the client either way.
 */
const timeoutAwareFetch = async (outbound: Request): Promise<Response> => {
  try {
    return await fetch(outbound, { signal: AbortSignal.timeout(UPSTREAM_TIMEOUT_MS) });
  } catch (error) {
    const name = (error as { name?: unknown } | null)?.name;
    if (name === "TimeoutError" || name === "AbortError") throw new UpstreamTimeout();
    throw error;
  }
};

export default {
  fetch: (request: Request, env: GatewayEnv): Promise<Response> =>
    createGateway(env, {
      // Bounded wait for Supabase, so a hung invocation answers 504 instead of hanging the
      // Worker until Cloudflare's own hard kill.
      fetch: timeoutAwareFetch,
      now: () => Date.now(),
      // The one line a deployer can alert on: it means the edge counter is not running.
      log: (event: Record<string, unknown>) => console.log(JSON.stringify(event)),
    })(request),
};

