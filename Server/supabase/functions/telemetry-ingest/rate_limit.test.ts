// Behaviour tests for the telemetry-ingest rate limiter (./rate_limit.ts).
//
// They drive the real `enforceRateLimit` path against a stateful in-memory stand-in for
// `public.check_ingest_rate_limits` (migration 017), so the whole limiter contract is
// executable offline with no Deno, no network and no database:
//
// - the client address is read from the proxy headers, most trustworthy first;
// - the bucket key is a salted hash, so the raw address is never sent or logged;
// - a request over the per-IP window, or over the global breaker, is answered 429 with a
//   `Retry-After` the client can honour;
// - a counter that cannot be reached fails *open*, so a database blip never drops runs;
// - the gateway secret is compared, so a request that bypasses the gateway is refused.
//
// Run with:  node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"

import assert from "node:assert/strict";
import { test } from "node:test";
import {
  clientIpFrom,
  DEFAULT_GLOBAL_MAX_EVENTS,
  DEFAULT_GLOBAL_MAX_REQUESTS,
  DEFAULT_GLOBAL_SHARDS,
  DEFAULT_MAX_EVENTS,
  DEFAULT_MAX_REQUESTS,
  DEFAULT_WINDOW_SECONDS,
  enforceRateLimit,
  GLOBAL_BUCKET,
  globalBucketKey,
  gatewaySecretOk,
  hashedClientKey,
  loadRateLimitConfig,
  MAX_GLOBAL_SHARDS,
  RATE_LIMIT_RPC,
  type RateLimitDb,
} from "./rate_limit.ts";

type Bucket = { windowStart: number; requests: number; events: number };

/** One bucket's post-increment state, and whether it is still under its caps. */
type Counted = { allowed: boolean; requests: number; events: number; retry: number };

/** The refusal the SQL function returns, in the shape `decisionOf` reads. */
const refusal = (
  scope: "ip" | "global",
  bucket: Counted,
  maxReq: number,
  maxEvt: number,
): Record<string, unknown> => ({
  allowed: false,
  scope,
  remaining_requests: Math.max(maxReq - bucket.requests, 0),
  remaining_events: Math.max(maxEvt - bucket.events, 0),
  retry_after_seconds: bucket.retry,
});

/**
 * An in-memory stand-in for `public.check_ingest_rate_limits` (migration 017), reproducing
 * the behaviours the limiter relies on: a fixed window per bucket that resets when it
 * expires, an atomic increment, and the ordering that makes a request already over its own
 * per-IP window leave the shared breaker untouched.
 */
class FakeLimitDb {
  buckets: Map<string, Bucket> = new Map();
  calls: Record<string, unknown>[] = [];
  /** Milliseconds the fake clock sits at; a window expires by advancing it. */
  now = 1_000_000;
  /** When true, the RPC answers an error, to exercise the fail-open path. */
  fail = false;

  asClient(): RateLimitDb {
    return {
      rpc: (fn: string, args: Record<string, unknown>) => {
        this.calls.push({ fn, ...args });
        if (this.fail) return Promise.resolve({ error: { message: "database down" } });
        return Promise.resolve({ data: this.decide(args), error: null });
      },
    };
  }

  /** The combined decision the SQL function would return for these arguments. */
  private decide(args: Record<string, unknown>): Record<string, unknown> {
    const windowMs = Number(args.p_window_seconds) * 1000;
    const cost = Number(args.p_event_cost);

    // The per-IP bucket first, returned from early when it is over, so the breaker below is
    // never advanced for a request that was already refused.
    const ipKey = String(args.p_ip_key ?? "");
    if (ipKey !== "") {
      const ip = this.count(ipKey, windowMs, cost, Number(args.p_max_requests), Number(args.p_max_events));
      if (!ip.allowed) {
        return refusal("ip", ip, Number(args.p_max_requests), Number(args.p_max_events));
      }
    }

    const globalKey = String(args.p_global_key ?? "");
    if (globalKey !== "") {
      const global = this.count(
        globalKey, windowMs, cost,
        Number(args.p_global_max_requests), Number(args.p_global_max_events),
      );
      if (!global.allowed) {
        return refusal("global", global, Number(args.p_global_max_requests), Number(args.p_global_max_events));
      }
      return {
        allowed: true,
        scope: null,
        remaining_requests: Math.max(Number(args.p_global_max_requests) - global.requests, 0),
        remaining_events: Math.max(Number(args.p_global_max_events) - global.events, 0),
        retry_after_seconds: 0,
      };
    }
    return { allowed: true, scope: null, remaining_requests: 0, remaining_events: 0, retry_after_seconds: 0 };
  }

  /** Advances one bucket's fixed window and reports whether it is still under its caps. */
  private count(key: string, windowMs: number, cost: number, maxReq: number, maxEvt: number): Counted {
    const existing = this.buckets.get(key);
    const fresh = !existing || existing.windowStart + windowMs <= this.now;
    const bucket: Bucket = fresh
      ? { windowStart: this.now, requests: 1, events: cost }
      : { windowStart: existing.windowStart, requests: existing.requests + 1, events: existing.events + cost };
    this.buckets.set(key, bucket);
    const allowed = (maxReq === 0 || bucket.requests <= maxReq)
      && (maxEvt === 0 || bucket.events <= maxEvt);
    const retry = allowed ? 0 : Math.max(1, Math.ceil((bucket.windowStart + windowMs - this.now) / 1000));
    return { allowed, requests: bucket.requests, events: bucket.events, retry };
  }
}

const getEnvFrom = (values: Record<string, string>): ((name: string) => string | undefined) =>
  (name: string) => values[name];

const configWith = (values: Record<string, string>) => loadRateLimitConfig(getEnvFrom(values));

const headers = (pairs: Record<string, string>): Headers => new Headers(pairs);

test("the client address is read from the most trustworthy proxy header first", () => {
  assert.equal(clientIpFrom(headers({ "cf-connecting-ip": "203.0.113.7" })), "203.0.113.7");
  assert.equal(clientIpFrom(headers({ "x-real-ip": "198.51.100.4" })), "198.51.100.4");
  // The edge stamp wins over a forwarded chain, which a client could have prefixed itself.
  assert.equal(
    clientIpFrom(headers({ "cf-connecting-ip": "203.0.113.7", "x-forwarded-for": "10.0.0.1" })),
    "203.0.113.7",
  );
  // `x-forwarded-for` is a chain: the first entry is the client, the rest are proxies.
  assert.equal(
    clientIpFrom(headers({ "x-forwarded-for": "203.0.113.9, 70.41.3.18, 150.172.238.178" })),
    "203.0.113.9",
  );
  assert.equal(clientIpFrom(headers({})), "");
});

test("a trusted gateway stamp is the only source once the gateway secret verified", () => {
  // The gateway forwards the address it saw in `x-client-ip` (Cloudflare rewrites
  // `cf-connecting-ip` on a subrequest, so the function cannot read the original from it).
  assert.equal(
    clientIpFrom(headers({ "x-client-ip": "203.0.113.7", "cf-connecting-ip": "10.0.0.1" }), true),
    "203.0.113.7",
  );
  // With the stamp absent, a client-supplied chain must NOT be used: it would let a caller
  // pick its own bucket.
  assert.equal(clientIpFrom(headers({ "x-forwarded-for": "10.0.0.1" }), true), "");
  // Without the gateway the stamp is client-supplied, so it is ignored.
  assert.equal(clientIpFrom(headers({ "x-client-ip": "203.0.113.7" }), false), "");
});

test("the bucket key is a salted hash that never contains the raw address", async () => {
  const hashed = await hashedClientKey("203.0.113.7", "salt-a");

  assert.ok(hashed.startsWith("ip:"));
  assert.equal(hashed.includes("203.0.113.7"), false, "the address must not survive into the key");
  // Stable for the same (address, salt), so the same client buckets together...
  assert.equal(hashed, await hashedClientKey("203.0.113.7", "salt-a"));
  assert.equal(hashed, await hashedClientKey("  203.0.113.7 ", "salt-a"), "normalised before hashing");
  // ...and different for a different salt, so the hash is not reversible by a guesser
  // holding every address but not the secret.
  assert.notEqual(hashed, await hashedClientKey("203.0.113.7", "salt-b"));
});

test("the gateway secret is compared, and an unset secret means no gateway", () => {
  assert.equal(gatewaySecretOk(headers({}), ""), true, "no secret configured: nothing to check");
  const good = headers({ "x-gateway-secret": "s3cret" });
  assert.equal(gatewaySecretOk(good, "s3cret"), true);
  assert.equal(gatewaySecretOk(headers({ "x-gateway-secret": "wrong" }), "s3cret"), false);
  assert.equal(gatewaySecretOk(headers({}), "s3cret"), false, "a direct hit carries no secret");
});

test("a rotating gateway secret accepts the previous value during the overlap", () => {
  const newSecret = headers({ "x-gateway-secret": "new" });
  const oldSecret = headers({ "x-gateway-secret": "old" });
  const wrong = headers({ "x-gateway-secret": "wrong" });

  // Mid-rotation both sides of the change are accepted, so redeploying the gateway and the
  // function one at a time never opens a window of 403s for real players.
  assert.equal(gatewaySecretOk(newSecret, "new", "old"), true);
  assert.equal(gatewaySecretOk(oldSecret, "new", "old"), true);
  assert.equal(gatewaySecretOk(wrong, "new", "old"), false);

  // Once the previous value is cleared, only the new one is accepted.
  assert.equal(gatewaySecretOk(newSecret, "new"), true);
  assert.equal(gatewaySecretOk(oldSecret, "new"), false);
  // An empty previous value must never become a wildcard that accepts anything.
  assert.equal(gatewaySecretOk(headers({}), "new", ""), false);
});

test("the previous gateway secret is read from the environment", () => {
  const config = configWith({
    INGEST_GATEWAY_SECRET: "new",
    INGEST_GATEWAY_SECRET_PREVIOUS: "old",
  });
  assert.equal(config.gatewaySecret, "new");
  assert.equal(config.gatewaySecretPrevious, "old");
  // Unset means "", so the extra check is skipped entirely.
  assert.equal(configWith({ INGEST_GATEWAY_SECRET: "new" }).gatewaySecretPrevious, "");
});

test("the limiter is off until a salt makes hashing privacy-preserving", () => {
  const off = configWith({});
  assert.equal(off.enabled, false);
  assert.equal(off.wanted, false);

  // A salt alone turns it on, with the documented defaults.
  const auto = configWith({ RATE_LIMIT_SALT: "pepper" });
  assert.equal(auto.enabled, true);
  assert.equal(auto.windowSeconds, DEFAULT_WINDOW_SECONDS);
  assert.equal(auto.maxRequests, DEFAULT_MAX_REQUESTS);
  assert.equal(auto.maxEvents, DEFAULT_MAX_EVENTS);

  // Asked for but unusable: enabled *requested* with no salt must stay off (and be logged
  // by the caller), rather than hash an address with a guessable constant.
  const wanted = configWith({ RATE_LIMIT_ENABLED: "true" });
  assert.equal(wanted.wanted, true);
  assert.equal(wanted.enabled, false);

  // An explicit off wins even with a salt present.
  const disabled = configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_ENABLED: "false" });
  assert.equal(disabled.enabled, false);

  // Numeric overrides are honoured, and a non-number falls back instead of becoming NaN.
  const custom = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_WINDOW_SECONDS: "120",
    RATE_LIMIT_MAX_REQUESTS: "5",
    RATE_LIMIT_MAX_EVENTS: "not-a-number",
  });
  assert.equal(custom.windowSeconds, 120);
  assert.equal(custom.maxRequests, 5);
  assert.equal(custom.maxEvents, DEFAULT_MAX_EVENTS);
});

test("a non-positive window falls back to the default instead of becoming a second", () => {
  // 0 has no meaning for a fixed window: the SQL counter would clamp it to 1s
  // (`greatest(coalesce(p_window_seconds, 60), 1)`), silently turning the per-IP limit into a
  // per-second one. A blank or non-numeric value is no better.
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_WINDOW_SECONDS: "0" }).windowSeconds, DEFAULT_WINDOW_SECONDS);
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_WINDOW_SECONDS: "-5" }).windowSeconds, DEFAULT_WINDOW_SECONDS);
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_WINDOW_SECONDS: "abc" }).windowSeconds, DEFAULT_WINDOW_SECONDS);
  // One second is still a legitimate (if aggressive) window.
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_WINDOW_SECONDS: "1" }).windowSeconds, 1);
});


test("a disabled limiter allows the batch without touching a counter", async () => {
  const db = new FakeLimitDb();
  const outcome = await enforceRateLimit(db.asClient(), "203.0.113.7", 10, configWith({}));

  assert.equal(outcome.ok, true);
  assert.equal(db.calls.length, 0, "no counter is consulted when the limiter is off");
});

test("a request over the per-IP window is throttled with a Retry-After", async () => {
  const db = new FakeLimitDb();
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_MAX_REQUESTS: "2",
    RATE_LIMIT_WINDOW_SECONDS: "60",
  });
  const client = db.asClient();
  const client2 = db.asClient();
  const client3 = db.asClient();

  assert.equal((await enforceRateLimit(client, "203.0.113.7", 10, config)).ok, true);
  assert.equal((await enforceRateLimit(client2, "203.0.113.7", 10, config)).ok, true);

  const third = await enforceRateLimit(client3, "203.0.113.7", 10, config);
  assert.equal(third.ok, false);
  if (third.ok) return;
  assert.equal(third.scope, "ip");
  assert.equal(third.retryAfterSeconds, 60);
  assert.equal(third.headers["Retry-After"], "60");
  assert.equal(third.headers["X-RateLimit-Limit"], "2");
});

test("the global breaker throttles a fresh client too", async () => {
  const db = new FakeLimitDb();
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_GLOBAL_MAX_REQUESTS: "2",
  });

  assert.equal((await enforceRateLimit(db.asClient(), "203.0.113.1", 1, config)).ok, true);
  assert.equal((await enforceRateLimit(db.asClient(), "203.0.113.2", 1, config)).ok, true);

  // A brand-new address, under its own per-IP window: only the shared breaker can stop it.
  const third = await enforceRateLimit(db.asClient(), "203.0.113.3", 1, config);
  assert.equal(third.ok, false);
  if (third.ok) return;
  assert.equal(third.scope, "global");
  assert.ok(third.retryAfterSeconds >= 1);
});

test("a sharded breaker advertises the per-shard ceiling it actually enforced", async () => {
  // Each shard holds `ceil(total / shards)` (`perShardCap`), and `checkBuckets` passes that
  // share as the cap, so a 429 that named the whole ceiling would disagree with the
  // `remaining` printed beside it. Math.random is pinned to shard 0 so all three requests
  // land on one bucket instead of spreading across four.
  const db = new FakeLimitDb();
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_GLOBAL_MAX_REQUESTS: "8",
    RATE_LIMIT_GLOBAL_SHARDS: "4",
  });
  const random = Math.random;
  Math.random = () => 0;
  try {
    assert.equal((await enforceRateLimit(db.asClient(), "203.0.113.1", 1, config)).ok, true);
    assert.equal((await enforceRateLimit(db.asClient(), "203.0.113.2", 1, config)).ok, true);

    const third = await enforceRateLimit(db.asClient(), "203.0.113.3", 1, config);
    assert.equal(third.ok, false);
    if (third.ok) return;
    assert.equal(third.scope, "global");
    assert.equal(third.headers["X-RateLimit-Limit"], "2", "8 requests over 4 shards is 2 per shard");
    assert.equal(third.headers["X-RateLimit-Remaining"], "0");
    assert.equal(third.headers["Retry-After"], String(third.retryAfterSeconds));
  } finally {
    Math.random = random;
  }
});

test("a header-less caller is bounded by the breaker, not a shared per-IP bucket", async () => {
  const db = new FakeLimitDb();
  const config = configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_GLOBAL_MAX_REQUESTS: "2" });

  await enforceRateLimit(db.asClient(), "", 1, config);
  const second = await enforceRateLimit(db.asClient(), "", 1, config);
  assert.equal(second.ok, true);

  const third = await enforceRateLimit(db.asClient(), "", 1, config);
  assert.equal(third.ok, false);
  if (third.ok) return;
  assert.equal(third.scope, "global");
  // No address means no per-IP bucket: the global breaker alone decided, so one player's
  // missing header cannot throttle every other header-less caller through one shared key.
  assert.deepEqual([...db.buckets.keys()], [GLOBAL_BUCKET]);
});

test("the window resets once it has expired", async () => {
  const db = new FakeLimitDb();
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_MAX_REQUESTS: "1",
    RATE_LIMIT_WINDOW_SECONDS: "60",
  });

  assert.equal((await enforceRateLimit(db.asClient(), "203.0.113.7", 1, config)).ok, true);
  assert.equal((await enforceRateLimit(db.asClient(), "203.0.113.7", 1, config)).ok, false);

  db.now += 60_000; // the fixed window has elapsed
  assert.equal((await enforceRateLimit(db.asClient(), "203.0.113.7", 1, config)).ok, true);
});

test("a counter that cannot be reached fails open and is logged", async () => {
  const db = new FakeLimitDb();
  db.fail = true;
  const logged: Record<string, unknown>[] = [];
  const config = configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_MAX_REQUESTS: "1" });

  const outcome = await enforceRateLimit(
    db.asClient(),
    "203.0.113.7",
    10,
    config,
    (event) => logged.push(event),
  );

  // A record must not be lost because the counter blipped; the ingest RPC it guards would
  // fail on the same blip, so failing open here loses nothing that would have survived.
  assert.equal(outcome.ok, true);
  // One call now covers both windows, so the fail-open line carries no scope to get wrong.
  assert.deepEqual(logged, [{ stage: "rate_limit", outcome: "fail_open" }]);
});

test("the limiter decides both windows in a single call, keyed by a hash", async () => {
  const db = new FakeLimitDb();
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_MAX_REQUESTS: "7",
    RATE_LIMIT_MAX_EVENTS: "300",
    RATE_LIMIT_WINDOW_SECONDS: "30",
  });

  await enforceRateLimit(db.asClient(), "203.0.113.7", 42, config);

  // One round-trip, not the two 010 needed: the per-IP window and the breaker are decided
  // together, so a burst cannot queue twice on the connection pool for one batch.
  assert.equal(db.calls.length, 1);
  const call = db.calls[0];
  assert.equal(call.fn, RATE_LIMIT_RPC);
  assert.equal(call.p_event_cost, 42);
  assert.equal(call.p_max_requests, 7);
  assert.equal(call.p_max_events, 300);
  assert.equal(call.p_window_seconds, 30);
  // The breaker's own bucket key and caps travel in the same call.
  assert.equal(call.p_global_key, GLOBAL_BUCKET);
  assert.equal(call.p_global_max_requests, DEFAULT_GLOBAL_MAX_REQUESTS);
  assert.equal(call.p_global_max_events, DEFAULT_GLOBAL_MAX_EVENTS);
  // The per-IP key sent to the database is the hash, never the address.
  assert.equal(String(call.p_ip_key).startsWith("ip:"), true);
  assert.equal(String(call.p_ip_key).includes("203.0.113.7"), false);
});

test("the global breaker's bucket key only shards above a single shard", () => {
  // Shard 0 is the plain name, so the default deployment's key is byte-for-byte unchanged.
  assert.equal(globalBucketKey(0), GLOBAL_BUCKET);
  assert.equal(globalBucketKey(-1), GLOBAL_BUCKET);
  assert.equal(globalBucketKey(1), `${GLOBAL_BUCKET}:1`);
  assert.equal(globalBucketKey(3), `${GLOBAL_BUCKET}:3`);
});

test("the global shard count is read and clamped from the environment", () => {
  // Unset stays at the default, which keeps the exact `global` key.
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper" }).globalShards, DEFAULT_GLOBAL_SHARDS);

  // A valid value is honoured; 0 and a non-number fall back to the default (0 is not a shard
  // count), and an over-large value is clamped to the documented ceiling.
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_GLOBAL_SHARDS: "4" }).globalShards, 4);
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_GLOBAL_SHARDS: "0" }).globalShards, DEFAULT_GLOBAL_SHARDS);
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_GLOBAL_SHARDS: "abc" }).globalShards, DEFAULT_GLOBAL_SHARDS);
  assert.equal(configWith({ RATE_LIMIT_SALT: "pepper", RATE_LIMIT_GLOBAL_SHARDS: "9999" }).globalShards, MAX_GLOBAL_SHARDS);
});

test("a sharded breaker spreads the ceiling across keys without widening it", async () => {
  const db = new FakeLimitDb();
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_GLOBAL_MAX_REQUESTS: "8",
    RATE_LIMIT_GLOBAL_SHARDS: "4",
  });

  await enforceRateLimit(db.asClient(), "203.0.113.1", 1, config);

  // One request now carries a sharded bucket key and one shard's share of the ceiling
  // (ceil(8 / 4) = 2), rather than the whole `global` key at the full limit. Shard 0 keeps the
  // plain `global` name, so the set of keys is `global`, `global:1`, `global:2`, `global:3`.
  const call = db.calls[0];
  assert.match(String(call.p_global_key), /^global(:[1-3])?$/);
  assert.equal(call.p_global_max_requests, 2);
  assert.equal(call.p_global_max_events, Math.ceil(DEFAULT_GLOBAL_MAX_EVENTS / 4));
});

test("sharding does not multiply the global limit", async () => {
  const db = new FakeLimitDb();
  // Four shards, each capped at one request: at most four requests can pass in total, not the
  // sixteen a per-shard copy of the whole ceiling would have allowed.
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_GLOBAL_MAX_REQUESTS: "4",
    RATE_LIMIT_GLOBAL_SHARDS: "4",
  });

  let allowed = 0;
  for (let i = 0; i < 48; i += 1) {
    // A fresh address each time, so only the shared breaker can refuse a request.
    const outcome = await enforceRateLimit(db.asClient(), `203.0.113.${i + 1}`, 1, config);
    if (outcome.ok) allowed += 1;
  }

  assert.ok(allowed >= 1, "at least one shard should have admitted a request");
  assert.ok(allowed <= 4, `four shards of cap 1 must admit at most 4 requests, got ${allowed}`);
});

test("a disabled global cap stays disabled when the breaker is sharded", async () => {
  const db = new FakeLimitDb();
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_GLOBAL_MAX_REQUESTS: "0",
    RATE_LIMIT_GLOBAL_MAX_EVENTS: "0",
    RATE_LIMIT_GLOBAL_SHARDS: "4",
  });

  const outcome = await enforceRateLimit(db.asClient(), "203.0.113.1", 1, config);

  // 0 means "do not enforce the global breaker"; splitting it across shards must not turn it
  // into one-request-per-shard and start refusing traffic nobody asked to bound.
  assert.equal(outcome.ok, true);
  const call = db.calls[0];
  assert.equal(call.p_global_max_requests, 0);
  assert.equal(call.p_global_max_events, 0);
});



