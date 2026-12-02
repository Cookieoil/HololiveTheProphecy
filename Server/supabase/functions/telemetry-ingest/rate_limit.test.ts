// Behaviour tests for the telemetry-ingest rate limiter (./rate_limit.ts).
//
// They drive the real `enforceRateLimit` path against a stateful in-memory stand-in for
// `public.check_ingest_rate_limit` (migration 010), so the whole limiter contract is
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
  DEFAULT_MAX_EVENTS,
  DEFAULT_MAX_REQUESTS,
  DEFAULT_WINDOW_SECONDS,
  enforceRateLimit,
  GLOBAL_BUCKET,
  gatewaySecretOk,
  hashedClientKey,
  loadRateLimitConfig,
  RATE_LIMIT_RPC,
  type RateLimitDb,
} from "./rate_limit.ts";

type Bucket = { windowStart: number; requests: number; events: number };

/**
 * An in-memory stand-in for `public.check_ingest_rate_limit`, reproducing the two
 * behaviours the limiter relies on: a fixed window that resets when it expires, and an
 * atomic increment so a request over the limit comes back `allowed: false`.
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
      rpc: async (fn: string, args: Record<string, unknown>) => {
        this.calls.push({ fn, ...args });
        if (this.fail) return { error: { message: "database down" } };
        const key = String(args.p_bucket_key);
        const windowMs = Number(args.p_window_seconds) * 1000;
        const cost = Number(args.p_event_cost);
        const maxReq = Number(args.p_max_requests);
        const maxEvt = Number(args.p_max_events);
        const existing = this.buckets.get(key);
        const fresh = !existing || existing.windowStart + windowMs <= this.now;
        const bucket: Bucket = fresh
          ? { windowStart: this.now, requests: 1, events: cost }
          : { windowStart: existing.windowStart, requests: existing.requests + 1, events: existing.events + cost };
        this.buckets.set(key, bucket);
        const allowed = (maxReq === 0 || bucket.requests <= maxReq)
          && (maxEvt === 0 || bucket.events <= maxEvt);
        const retry = allowed ? 0 : Math.max(1, Math.ceil((bucket.windowStart + windowMs - this.now) / 1000));
        return {
          data: {
            allowed,
            remaining_requests: Math.max(maxReq - bucket.requests, 0),
            remaining_events: Math.max(maxEvt - bucket.events, 0),
            retry_after_seconds: retry,
          },
          error: null,
        };
      },
    };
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
  assert.deepEqual(logged, [{ stage: "rate_limit", scope: "global", outcome: "fail_open" }]);
});

test("the limiter asks the atomic counter for its own limits", async () => {
  const db = new FakeLimitDb();
  const config = configWith({
    RATE_LIMIT_SALT: "pepper",
    RATE_LIMIT_MAX_REQUESTS: "7",
    RATE_LIMIT_MAX_EVENTS: "300",
    RATE_LIMIT_WINDOW_SECONDS: "30",
  });

  await enforceRateLimit(db.asClient(), "203.0.113.7", 42, config);

  const first = db.calls[0];
  assert.equal(first.fn, RATE_LIMIT_RPC);
  assert.equal(first.p_event_cost, 42);
  assert.equal(first.p_max_requests, 7);
  assert.equal(first.p_max_events, 300);
  assert.equal(first.p_window_seconds, 30);
  // The key sent to the database is the hash, never the address.
  assert.equal(String(first.p_bucket_key).startsWith("ip:"), true);
  assert.equal(String(first.p_bucket_key).includes("203.0.113.7"), false);
});

