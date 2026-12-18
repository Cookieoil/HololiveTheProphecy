// Rate limiting for the telemetry-ingest Edge Function.
//
// The anon key ships inside the game client, so the endpoint is reachable by anyone who
// extracts it. handler.ts already bounds the *size* of a request; this module bounds the
// *volume* of them, before the (much heavier) ingest RPC is called:
//
//   * a per-IP fixed window (`RATE_LIMIT_MAX_REQUESTS` requests / `RATE_LIMIT_MAX_EVENTS`
//     events per `RATE_LIMIT_WINDOW_SECONDS`), so one abusive client is stopped first;
//   * a global circuit breaker, so a distributed flood still cannot burn database quota.
//
// The counting itself is atomic and lives in the database (migration 017,
// `public.check_ingest_rate_limits`), so two concurrent requests cannot both read "under
// the limit" - and both windows are decided in one round-trip, not two. This file only
// decides *what* to count and *how* to answer, which keeps it pure and testable with
// `node --test`, exactly like rows.ts:
//
//   node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"
//
// Privacy: the game never collects an IP address (Server/README.md, "Privacy"). The raw
// address never reaches the database or a log line - it is salted and hashed here, and
// only the hash is ever sent or recorded.
//
// The layer above this one is the edge gateway (Server/gateway/), which stops the bulk of
// a flood before it reaches Supabase at all and stamps `X-Gateway-Secret`. When
// `INGEST_GATEWAY_SECRET` is set, a request that does not carry the matching header is
// refused, so traffic cannot bypass the gateway by hitting the *.supabase.co URL directly.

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

/**
 * How many buckets the global circuit breaker is spread across.
 *
 * One (the default) keeps every request contending on the single `global` row in
 * `telemetry_rate_limits`, which is correct and cheap at indie traffic but serialises every
 * concurrent ingest on one Postgres row under a burst that gets past the edge. Raising this
 * shards the breaker across N keys (`global`, `global:1` … `global:N-1`), each capped at
 * `ceil(max / N)`, so the total ceiling is unchanged while the row contention divides by N.
 * The cost is precision: a shard is picked at random per request, so the effective limit can
 * sit up to about one shard below the ceiling rather than exactly on it.
 */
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
  /**
   * The gateway secret being rotated *out*, still accepted while it is set.
   *
   * A rotation is a two-sided change - the gateway stamps one value and the function checks
   * it - so without a grace value every request in the window between the two deploys is
   * refused `403`. Set the new value as `INGEST_GATEWAY_SECRET`, move the old one here,
   * redeploy the gateway and the function, then clear it. See Server/OPS_RUNBOOK.md §3c.
   */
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

/**
 * The bucket key for a client address: a salted SHA-256 of the normalised address, so the
 * stored key never reveals the address and two launches of the same address still bucket
 * together for the retention window. An empty address hashes to a fixed key rather than
 * throwing - the caller decides whether to use it.
 */
export const hashedClientKey = async (ip: string, salt: string): Promise<string> => {
  const material = `${salt}:${ip.trim().toLowerCase()}`;
  const bytes = new TextEncoder().encode(material);
  const digest = await globalThis.crypto.subtle.digest("SHA-256", bytes);
  const hex = Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
  return `ip:${hex}`;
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

/**
 * Whether the request carries the gateway secret the function expects.
 *
 * `previous` is the secret being rotated out: while it is set, a request matching either
 * value is accepted, so the gateway and the function can be redeployed one side at a time
 * without a window of `403`s. An unset `expected` means "no gateway configured", so nothing
 * is checked at all.
 */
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

/**
 * One atomic check of both windows, or null when the database could not be reached.
 *
 * The per-IP key is empty for a caller that presented no address, and the RPC then skips
 * that bucket and lets the breaker alone decide; `GLOBAL_BUCKET` names the one bucket every
 * caller shares.
 */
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
 * Checks a request against the per-IP window and the global breaker, in one round-trip.
 *
 * The database decides both windows in a single transaction, in this order: the per-IP
 * bucket first (the tighter limit, and the one that identifies an abusive client), and the
 * shared breaker only once that bucket is under its cap - so a request already over its own
 * window never advances the breaker. With no client header there is no address to bucket
 * on, so an empty key is passed and the breaker alone bounds the request rather than
 * penalising every header-less caller through one shared per-IP key.
 *
 * A database error fails *open* (logged, then allowed): a transient counter failure must
 * not reject real telemetry, and the ingest RPC it guards would fail on the same blip, so
 * failing closed would only convert a database blip into data loss.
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

