// Rate limiting for the telemetry-ingest Edge Function: a per-IP fixed window plus a
// global circuit breaker, decided atomically in one database round-trip (migration 017,
// public.check_ingest_rate_limits). The client address is salted and hashed here; only the
// hash reaches the database or a log line. The edge gateway is the first layer - when
// INGEST_GATEWAY_SECRET is set, a direct hit on *.supabase.co is refused 403.
//
// Tests drive it offline:  node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"

import { sha256Hex } from "../_shared/telemetry_http.ts";

/**
 * The one method of `SupabaseClient` the limiter uses, so a test can pass an in-memory
 * fake and production can pass the real client (structurally identical to handler.ts's
 * `DbClient`).
 */
export type RateLimitDb = {
  rpc(
    fn: string,
    args: Record<string, unknown>,
  ): PromiseLike<{ data?: unknown; error: { message: string } | null }>;
};

/** The atomic, combined fixed-window counter the limiter calls (migration 017). */
export const RATE_LIMIT_RPC = "check_ingest_rate_limits";

/** The bucket key the global circuit breaker uses, shared by every caller. */
export const GLOBAL_BUCKET = "global";

/**
 * The global breaker's bucket key for one shard.
 *
 * Shard 0 is the plain `global` name, so a deployment that never raises
 * `RATE_LIMIT_GLOBAL_SHARDS` keeps the exact key it always used; the rest are suffixed
 * (`global:1`, `global:2`, …). See `DEFAULT_GLOBAL_SHARDS` for why sharding exists.
 */
export const globalBucketKey = (shard: number): string =>
  shard <= 0 ? GLOBAL_BUCKET : `${GLOBAL_BUCKET}:${shard}`;

/**
 * The headers a client address is read from, most trustworthy first, when no gateway is
 * configured.
 *
 * `cf-connecting-ip` is the edge proxy's own stamp and cannot be spoofed by the client;
 * `x-forwarded-for` is a comma-separated chain whose first entry is the client. The
 * function cannot see a socket address, which is why it reads a proxy header at all.
 */
export const CLIENT_IP_HEADERS: readonly string[] = ["cf-connecting-ip", "x-real-ip", "x-forwarded-for"];

/**
 * The header the edge gateway stamps with the real client address (Server/gateway/worker.ts).
 *
 * Cloudflare rewrites `cf-connecting-ip` on a Worker's subrequest, so the Edge Function
 * cannot read the original client from it once a gateway sits in front. The gateway
 * therefore forwards the address it saw in `x-client-ip`, and this module trusts that
 * header only when the gateway secret verified - i.e. the request provably came through the
 * gateway - never on a direct hit, where a caller could set it itself.
 */
export const TRUSTED_CLIENT_IP_HEADER = "x-client-ip";

/** A single player syncs at most a handful of runs a minute; these allow a real backlog. */
export const DEFAULT_WINDOW_SECONDS = 60;
export const DEFAULT_MAX_REQUESTS = 30;
export const DEFAULT_MAX_EVENTS = 6000;
export const DEFAULT_GLOBAL_MAX_REQUESTS = 2000;
export const DEFAULT_GLOBAL_MAX_EVENTS = 400000;

/** How many buckets the global breaker is spread across; sharding trades precision for less row contention. */
export const DEFAULT_GLOBAL_SHARDS = 1;
export const MAX_GLOBAL_SHARDS = 64;

/** The resolved limiter settings, read once per request from the function environment. */
export type RateLimitConfig = {
  /** Whether the limiter is actually enforced (requested *and* a salt is configured). */
  enabled: boolean;
  /** Whether it was asked for, so the caller can log a missing-salt misconfiguration. */
  wanted: boolean;
  salt: string;
  windowSeconds: number;
  maxRequests: number;
  maxEvents: number;
  globalMaxRequests: number;
  globalMaxEvents: number;
  /** How many buckets the global breaker is spread across (>= 1; see DEFAULT_GLOBAL_SHARDS). */
  globalShards: number;
  /** When non-empty, requests must carry `X-Gateway-Secret` matching it or the previous one. */
  gatewaySecret: string;
  /** The gateway secret being rotated out; accepted alongside the current one during a rotation. */
  gatewaySecretPrevious: string;
};

/** The result of a rate-limit check: allowed, or blocked with a `Retry-After`. */
export type RateLimitOutcome =
  | { ok: true; scope: null; retryAfterSeconds: 0; headers: Record<string, string> }
  | { ok: false; scope: "ip" | "global"; retryAfterSeconds: number; headers: Record<string, string> };

const boolEnv = (raw: string | undefined): boolean | null => {
  if (raw === undefined) return null;
  const value = raw.trim().toLowerCase();
  if (value === "1" || value === "true" || value === "yes" || value === "on") return true;
  if (value === "0" || value === "false" || value === "no" || value === "off") return false;
  return null;
};

const intEnv = (
  getEnv: (name: string) => string | undefined,
  name: string,
  fallback: number,
): number => {
  const raw = getEnv(name);
  if (raw === undefined || raw.trim() === "") return fallback;
  const value = Number(raw);
  return Number.isFinite(value) && value >= 0 ? Math.floor(value) : fallback;
};

/**
 * The fixed-window length: a positive integer, or the documented default.
 *
 * Unlike a max-requests cap, a window of `0` has no meaning - the SQL counter clamps it to one
 * second (`greatest(coalesce(p_window_seconds, 60), 1)`), which would silently turn the per-IP
 * limit into a per-second limit. A blank, non-numeric or non-positive value therefore falls
 * back to the default rather than being reinterpreted.
 */
const windowEnv = (getEnv: (name: string) => string | undefined): number => {
  const raw = getEnv("RATE_LIMIT_WINDOW_SECONDS");
  if (raw === undefined || raw.trim() === "") return DEFAULT_WINDOW_SECONDS;
  const value = Number(raw);
  return Number.isFinite(value) && value >= 1 ? Math.floor(value) : DEFAULT_WINDOW_SECONDS;
};

/**
 * An integer clamped into [min, max]; a blank or non-numeric value falls back rather than
 * becoming NaN. Used for a setting whose 0 is not meaningful (`RATE_LIMIT_GLOBAL_SHARDS`),
 * unlike `intEnv` where 0 legitimately means "not enforced".
 */
const clampIntEnv = (
  getEnv: (name: string) => string | undefined,
  name: string,
  fallback: number,
  min: number,
  max: number,
): number => {
  const raw = getEnv(name);
  if (raw === undefined || raw.trim() === "") return fallback;
  const value = Number(raw);
  if (!Number.isFinite(value)) return fallback;
  return Math.min(max, Math.max(min, Math.floor(value)));
};

/**
 * One shard's share of a global ceiling: `ceil(total / shards)`, so N shards sum back to at
 * least the total. A ceiling of `0` means "not enforced" and stays `0`.
 */
const perShardCap = (total: number, shards: number): number =>
  total <= 0 ? total : Math.max(1, Math.ceil(total / shards));

/**
 * Resolves the limiter settings from the function environment.
 *
 * It is enabled when `RATE_LIMIT_ENABLED` asks for it, or automatically once
 * `RATE_LIMIT_SALT` is set - the salt is what makes hashing the client address
 * privacy-preserving, so without it the limiter cannot run and stays off rather than
 * hashing an address with a guessable constant.
 */
export const loadRateLimitConfig = (
  getEnv: (name: string) => string | undefined,
): RateLimitConfig => {
  const salt = (getEnv("RATE_LIMIT_SALT") ?? "").trim();
  const requested = boolEnv(getEnv("RATE_LIMIT_ENABLED"));
  const wanted = requested ?? salt !== "";
  return {
    wanted,
    enabled: wanted && salt !== "",
    salt,
    windowSeconds: windowEnv(getEnv),
    maxRequests: intEnv(getEnv, "RATE_LIMIT_MAX_REQUESTS", DEFAULT_MAX_REQUESTS),
    maxEvents: intEnv(getEnv, "RATE_LIMIT_MAX_EVENTS", DEFAULT_MAX_EVENTS),
    globalMaxRequests: intEnv(getEnv, "RATE_LIMIT_GLOBAL_MAX_REQUESTS", DEFAULT_GLOBAL_MAX_REQUESTS),
    globalMaxEvents: intEnv(getEnv, "RATE_LIMIT_GLOBAL_MAX_EVENTS", DEFAULT_GLOBAL_MAX_EVENTS),
    globalShards: clampIntEnv(
      getEnv,
      "RATE_LIMIT_GLOBAL_SHARDS",
      DEFAULT_GLOBAL_SHARDS,
      1,
      MAX_GLOBAL_SHARDS,
    ),
    gatewaySecret: (getEnv("INGEST_GATEWAY_SECRET") ?? "").trim(),
    gatewaySecretPrevious: (getEnv("INGEST_GATEWAY_SECRET_PREVIOUS") ?? "").trim(),
  };
};

/**
 * The client address, read from the proxy headers.
 *
 * With `trustedGateway` (the request carried the gateway secret, so it provably came through
 * the gateway) the gateway's own `x-client-ip` stamp is the only source consulted: it is the
 * address the edge actually saw, and falling through to a client-supplied `x-forwarded-for`
 * would let a caller pick its own bucket. Without a gateway the proxy headers are read
 * most-trustworthy first.
 */
export const clientIpFrom = (headers: Headers, trustedGateway = false): string => {
  if (trustedGateway) {
    const stamped = headers.get(TRUSTED_CLIENT_IP_HEADER);
    return stamped ? stamped.split(",")[0].trim() : "";
  }
  for (const name of CLIENT_IP_HEADERS) {
    const raw = headers.get(name);
    if (!raw) continue;
    const first = raw.split(",")[0].trim();
    if (first !== "") return first;
  }
  return "";
};

/** The bucket key for a client address: a salted SHA-256, so the raw address is never stored. */
export const hashedClientKey = async (ip: string, salt: string): Promise<string> => {
  const material = `${salt}:${ip.trim().toLowerCase()}`;
  return `ip:${await sha256Hex(material)}`;
};

/**
 * A constant-time string comparison, so a gateway secret cannot be recovered by timing a
 * character-by-character guess. The length is not secret, so an early mismatch is fine.
 */
const constantTimeEqual = (provided: string, expected: string): boolean => {
  if (provided.length !== expected.length) return false;
  let diff = 0;
  for (let index = 0; index < expected.length; index += 1) {
    diff |= expected.charCodeAt(index) ^ provided.charCodeAt(index);
  }
  return diff === 0;
};

/** Whether the request carries the gateway secret (or the previous one during a rotation). */
export const gatewaySecretOk = (headers: Headers, expected: string, previous = ""): boolean => {
  if (expected === "") return true;
  const provided = headers.get("x-gateway-secret") ?? "";
  return constantTimeEqual(provided, expected)
    || (previous !== "" && constantTimeEqual(provided, previous));
};

/** The limiter's own read of one RPC answer: allowed, or a refusal with the window it hit. */
type Allowed = { allowed: true; remaining: number };
type Refusal = { allowed: false; scope: "ip" | "global"; remaining: number; retryAfter: number };
type Decision = Allowed | Refusal;

const decisionOf = (data: unknown): Decision | null => {
  if (!data || typeof data !== "object" || Array.isArray(data)) return null;
  const record = data as Record<string, unknown>;
  if (typeof record.allowed !== "boolean") return null;
  const remaining = typeof record.remaining_requests === "number" ? record.remaining_requests : 0;
  if (record.allowed) return { allowed: true, remaining };
  const retryAfter = typeof record.retry_after_seconds === "number" ? record.retry_after_seconds : 0;
  // The RPC always sets `scope` on a refusal; anything unexpected is read as the tighter
  // per-IP window rather than silently allowing the request.
  return { allowed: false, scope: record.scope === "global" ? "global" : "ip", remaining, retryAfter };
};

/** One atomic check of both windows, or null when the database could not be reached. */
const checkBuckets = async (
  db: RateLimitDb,
  ipKey: string,
  eventCost: number,
  config: RateLimitConfig,
): Promise<Decision | null> => {
  // One shard is picked at random per request, so concurrent ingests spread across N rows
  // instead of serialising on the single `global` one. At the default (1 shard) this is the
  // `global` key unchanged.
  const shard = config.globalShards > 1 ? Math.floor(Math.random() * config.globalShards) : 0;
  const { data, error } = await db.rpc(RATE_LIMIT_RPC, {
    p_ip_key: ipKey,
    p_global_key: globalBucketKey(shard),
    p_event_cost: eventCost,
    p_max_requests: config.maxRequests,
    p_max_events: config.maxEvents,
    p_global_max_requests: perShardCap(config.globalMaxRequests, config.globalShards),
    p_global_max_events: perShardCap(config.globalMaxEvents, config.globalShards),
    p_window_seconds: config.windowSeconds,
  });
  return error ? null : decisionOf(data);
};

/** The headers a throttled response carries, so the client can back off honestly. */
const throttleHeaders = (limit: number, decision: Refusal): Record<string, string> => ({
  "Retry-After": String(Math.max(1, Math.ceil(decision.retryAfter))),
  "X-RateLimit-Limit": String(limit),
  "X-RateLimit-Remaining": String(decision.remaining),
});

const allowed = (headers: Record<string, string> = {}): RateLimitOutcome => ({
  ok: true,
  scope: null,
  retryAfterSeconds: 0,
  headers,
});

const blocked = (scope: "ip" | "global", limit: number, decision: Refusal): RateLimitOutcome => ({
  ok: false,
  scope,
  retryAfterSeconds: Math.max(1, Math.ceil(decision.retryAfter)),
  headers: throttleHeaders(limit, decision),
});

/**
 * Checks the per-IP window and global breaker in one round-trip. The database checks the
 * per-IP bucket first and only touches the breaker when under it; a counter error logs
 * and fails open, so a database blip never drops real telemetry.
 */
export const enforceRateLimit = async (
  db: RateLimitDb,
  ip: string,
  eventCost: number,
  config: RateLimitConfig,
  log?: (event: Record<string, unknown>) => void,
): Promise<RateLimitOutcome> => {
  if (!config.enabled) return allowed();

  const ipKey = ip !== "" ? await hashedClientKey(ip, config.salt) : "";
  const decision = await checkBuckets(db, ipKey, eventCost, config);

  if (decision === null) {
    log?.({ stage: "rate_limit", outcome: "fail_open" });
    return allowed();
  }

  if (!decision.allowed) {
    // The advertised ceiling must be the one the counter enforced: with a sharded breaker that
    // is one shard's share (`checkBuckets` passes the same `perShardCap`), not the total - a 429
    // naming the whole ceiling would contradict the `remaining` beside it and the bucket that
    // refused the request. At the default single shard the two are the same number.
    const limit = decision.scope === "global"
      ? perShardCap(config.globalMaxRequests, config.globalShards)
      : config.maxRequests;
    log?.({
      stage: "rate_limit",
      scope: decision.scope,
      retry_after: Math.max(1, Math.ceil(decision.retryAfter)),
    });
    return blocked(decision.scope, limit, decision);
  }

  // The allowed path reports the shared breaker's remaining budget, so a client that reads
  // the header can pace itself instead of discovering the cap by being refused.
  return allowed({ "X-RateLimit-Remaining": String(decision.remaining) });
};

