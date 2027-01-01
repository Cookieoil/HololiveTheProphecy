// Edge gateway in front of the telemetry-ingest Edge Function: sheds non-POST, non-JSON,
// unsupported-encoding, oversized and rate-limited traffic on Cloudflare's edge before a
// Supabase invocation or database connection is spent, then forwards with the gateway
// secret, client address/version and correlation id the function expects.
//
// The handler is a pure factory over its environment and fetch seam:
//   node --test "Server/gateway/*.test.ts"     (offline, no Cloudflare runtime or KV)
// Deploy: wrangler deploy (see wrangler.toml.example)

import {
  MAX_BODY_BYTES,
  clientVersionFromHeaders,
  isJsonContentType,
  isSupportedContentEncoding,
  json,
  readStreamCapped,
  sanitizedRequestId,
  sha256Hex,
} from "../supabase/functions/_shared/telemetry_http.ts";
import type { StreamResult } from "../supabase/functions/_shared/telemetry_http.ts";

export { MAX_BODY_BYTES, isJsonContentType };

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

export const DEFAULT_EDGE_WINDOW_SECONDS = 60;
/** The edge is an approximate outer filter, so it is looser than the function's own cap. */
export const DEFAULT_EDGE_MAX_REQUESTS = 60;
/** Bounded upstream wait; above TelemetryUploader's 20 s client timeout so the edge answers first. */
export const UPSTREAM_TIMEOUT_MS = 25_000;

/** Raised when that wait runs out, so the handler can answer 504 rather than 502. */
export class UpstreamTimeout extends Error {
  constructor() {
    super(`the upstream did not answer within ${UPSTREAM_TIMEOUT_MS}ms`);
    this.name = "UpstreamTimeout";
  }
}

/** The only inbound headers forwarded to the Edge Function (an allowlist, not a denylist). */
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

/** Correlation id tying gateway log lines to the function's; cf-ray preferred, else a fresh uuid. */
export const requestIdOf = (request: Request): string => {
  const ray = sanitizedRequestId(request.headers.get("cf-ray"));
  if (ray !== "") return ray;
  const given = sanitizedRequestId(request.headers.get("x-request-id"));
  if (given !== "") return given;
  return globalThis.crypto.randomUUID();
};

/** Build that sent the batch, from the sanitised header or the User-Agent token. */
export const clientVersionOf = (request: Request): string =>
  clientVersionFromHeaders(request.headers);

/** Reads the request body under the shared byte cap; bytes stay undecoded so gzip passes through. */
const readBodyCapped = async (request: Request): Promise<StreamResult> => {
  const declared = Number(request.headers.get("content-length") ?? Number.NaN);
  if (Number.isFinite(declared) && declared > MAX_BODY_BYTES) {
    return { ok: false, reason: "too_large" };
  }
  if (request.body === null) return { ok: true, bytes: new Uint8Array(0) };
  return await readStreamCapped(request.body);
};

/**
 * The forwarded request body, as an `ArrayBuffer` slice. Deno's `BodyInit` union only accepts
 * a non-shared `ArrayBuffer`-backed view, and a `Uint8Array` widened to `<ArrayBufferLike>`
 * does not satisfy it structurally - slicing the exact range yields the `ArrayBuffer` it wants
 * without changing the bytes.
 */
const asRequestBody = (bytes: Uint8Array): ArrayBuffer =>
  bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;

/** Salted SHA-256 of the client address; the raw address is never stored or logged. */
export const clientHash = async (address: string, salt: string): Promise<string> => {
  const material = `${salt}:${address.trim().toLowerCase()}`;
  return `rl:${await sha256Hex(material)}`;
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

/** Spends one request against the edge limit; 429 when over, null when it may proceed. */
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
  if (env.RATE_LIMITER) return await spendNativeWindow(env, deps, request, requestId, salt);
  if (env.RATE_LIMIT) return await spendKvWindow(env, deps, request, requestId, salt);
  // A salt but no store: the counter cannot run, and saying so beats a silent pass-through.
  deps.log?.({ stage: "edge_rate_limit", outcome: "misconfigured", reason: "no_store", request_id: requestId });
  return null;
};

/** Cloudflare's native Rate Limiting binding: atomic per edge location, no per-key write limit. */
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

/** KV fallback counter: approximate, expires each window, fails open when KV rejects a write. */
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

/** Request handler built from bindings and seams; the edge filter is approximate, not the source of truth. */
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

    // A coding the function would refuse anyway is refused here first, before a Supabase call.
    if (!isSupportedContentEncoding(request.headers.get("content-encoding"))) {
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

    // Headers are rebuilt from an allowlist; the client address is captured before the
    // subrequest (Cloudflare rewrites cf-connecting-ip) and re-stamped as x-client-ip.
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

    // A bounded upstream wait turns a hung Supabase invocation into 504 (timeout) or 502
    // (unreachable); both are transient to the client and retried.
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

/** Runtime fetch with a bounded wait; DOMException's name is matched because instanceof fails across realms. */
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

