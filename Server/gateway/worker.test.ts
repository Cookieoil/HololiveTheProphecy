// Behaviour tests for the edge gateway (./worker.ts).
//
// They drive the real `createGateway` handler with a fake KV namespace, a fake `fetch` and
// a fake clock, so the whole edge contract is executable offline with no Cloudflare
// runtime, no network and no KV:
//
// - a non-POST and an oversized body are refused before anything is forwarded;
// - a request over the edge window is answered 429 with a `Retry-After`, without spending
//   a Supabase invocation;
// - a request under the window is forwarded with the `X-Gateway-Secret` stamped on it.
// - the KV counter is keyed by a hash, so the client address is never stored, and a
//   caller-supplied `X-Gateway-Secret` / `Host` is replaced or dropped on the way through.
// - the client build is forwarded as a sanitised `X-Client-Version` (from that header or the
//   `User-Agent`) and recorded on the forward log line, so an incident can be sliced by build.
// - with no `RATE_LIMIT_SALT` the counter is skipped rather than keyed by a bare hash, and
//   the misconfiguration is logged instead of being passed over silently.
//
// Run with:  node --test "Server/gateway/*.test.ts"

import assert from "node:assert/strict";
import { test } from "node:test";
import { gzipSync } from "node:zlib";
import {
  createGateway,
  MAX_BODY_BYTES,
  UpstreamTimeout,
  type EdgeRateLimiter,
  type EdgeStore,
  type GatewayEnv,
} from "./worker.ts";

const INGEST_URL = "https://project.supabase.co/functions/v1/telemetry-ingest";

/** A minimal stand-in for a Cloudflare KV namespace. */
class FakeKv implements EdgeStore {
  store: Map<string, string> = new Map();
  get(key: string): Promise<string | null> {
    return Promise.resolve(this.store.get(key) ?? null);
  }
  put(key: string, value: string, options?: { expirationTtl?: number }): Promise<void> {
    // The real KV rejects an expirationTtl below 60s, so this one does too: a gateway that
    // forgets to floor its TTL fails here instead of throwing on every request in production.
    if (options?.expirationTtl !== undefined && options.expirationTtl < 60) {
      return Promise.reject(
        new Error(`KV expirationTtl must be at least 60 seconds, got ${options.expirationTtl}`),
      );
    }
    this.store.set(key, value);
    return Promise.resolve();
  }
}

/** A KV namespace whose every call rejects, to exercise the fail-open path. */
class ThrowingKv implements EdgeStore {
  get(): Promise<string | null> {
    return Promise.reject(new Error("KV is down"));
  }
  put(): Promise<void> {
    return Promise.reject(new Error("KV is down"));
  }
}

/** A minimal stand-in for Cloudflare's native Rate Limiting binding. */
class FakeRateLimiter implements EdgeRateLimiter {
  /** The keys it has seen, so a test can assert the counter is keyed by a hash. */
  keys: string[] = [];
  /** How many calls are admitted before it starts refusing (Infinity admits everything). */
  allow: number = Number.POSITIVE_INFINITY;
  /** When true, every call rejects, to exercise the fail-open path. */
  fail: boolean = false;
  private seen: Map<string, number> = new Map();

  limit(options: { key: string }): Promise<{ success: boolean }> {
    if (this.fail) return Promise.reject(new Error("limiter down"));
    this.keys.push(options.key);
    const count = (this.seen.get(options.key) ?? 0) + 1;
    this.seen.set(options.key, count);
    return Promise.resolve({ success: count <= this.allow });
  }
}

type Outbound = {
  url: string;
  secret: string | null;
  host: string | null;
  requestId: string | null;
  clientIp: string | null;
  connectingIp: string | null;
  clientVersion: string | null;
  encoding: string | null;
  /** Every header the gateway forwarded, so the allowlist can be asserted as a whole. */
  headers: Record<string, string>;
  /** The body exactly as forwarded, undecoded, so a gzip passthrough can be compared. */
  bytes: Uint8Array;
  body: string;
};

type LogEvent = Record<string, unknown>;

/** A gateway whose clock, log sink and outbound fetch are driven by the test. */
const gatewayFor = (
  options: { env?: Partial<GatewayEnv>; kv?: EdgeStore; outbound?: Outbound[]; now?: number } = {},
) => {
  const forwarded: Outbound[] = options.outbound ?? [];
  const kv = options.kv ?? new FakeKv();
  const logs: LogEvent[] = [];
  const env: GatewayEnv = {
    SUPABASE_INGEST_URL: INGEST_URL,
    INGEST_GATEWAY_SECRET: "s3cret",
    // A salt by default, because a gateway without one does not count at all: the tests
    // that cover the unconfigured case pass `RATE_LIMIT_SALT: undefined` themselves.
    RATE_LIMIT_SALT: "test-salt",
    RATE_LIMIT: kv,
    ...options.env,
  };
  const handler = createGateway(env, {
    now: () => options.now ?? 1_000_000,
    log: (event: LogEvent) => logs.push(event),
    fetch: async (request: Request) => {
      const bytes = new Uint8Array(await request.arrayBuffer());
      const headers: Record<string, string> = {};
      request.headers.forEach((value, name) => {
        headers[name] = value;
      });
      forwarded.push({
        url: request.url,
        secret: request.headers.get("x-gateway-secret"),
        host: request.headers.get("host"),
        requestId: request.headers.get("x-request-id"),
        clientIp: request.headers.get("x-client-ip"),
        connectingIp: request.headers.get("cf-connecting-ip"),
        clientVersion: request.headers.get("x-client-version"),
        encoding: request.headers.get("content-encoding"),
        headers,
        bytes,
        body: new TextDecoder().decode(bytes),
      });
      return new Response(JSON.stringify({ stored: { decisions: 0 } }), { status: 200 });
    },
  });
  return { handler, kv, forwarded, logs };
};

const post = (body: unknown, headers: Record<string, string> = {}): Request =>
  new Request(INGEST_URL, {
    method: "POST",
    headers: { "content-type": "application/json", "cf-connecting-ip": "203.0.113.7", ...headers },
    body: JSON.stringify(body),
  });

test("a non-POST request is refused without forwarding", async () => {
  const { handler, forwarded } = gatewayFor();
  const response = await handler(new Request(INGEST_URL, { method: "GET" }));

  assert.equal(response.status, 405);
  assert.equal(forwarded.length, 0);
});

test("a body that declares itself over-large is refused without being read", async () => {
  const { handler, forwarded } = gatewayFor();
  // A header-only probe: the body is absent, so only the declared size can refuse it.
  const response = await handler(new Request(INGEST_URL, {
    method: "POST",
    headers: { "content-type": "application/json", "content-length": String(MAX_BODY_BYTES + 1) },
  }));

  assert.equal(response.status, 413);
  assert.equal(forwarded.length, 0);
});

test("a request under the window is forwarded with the gateway secret stamped on it", async () => {
  const { handler, forwarded } = gatewayFor();
  const response = await handler(post({ events: [{ type: "run_started" }] }));

  assert.equal(response.status, 200);
  assert.equal(forwarded.length, 1);
  assert.equal(forwarded[0].url, INGEST_URL);
  // The secret is what the Edge Function checks to tell gateway traffic from a direct hit.
  assert.equal(forwarded[0].secret, "s3cret");
  assert.equal(forwarded[0].body, JSON.stringify({ events: [{ type: "run_started" }] }));
});

test("a gzip body is forwarded byte-for-byte with its content-encoding preserved", async () => {
  const { handler, forwarded } = gatewayFor();
  const compressed = gzipSync(
    new TextEncoder().encode(JSON.stringify({ events: [{ type: "run_started" }] })),
  );
  const response = await handler(new Request(INGEST_URL, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "content-encoding": "gzip",
      "cf-connecting-ip": "203.0.113.7",
    },
    body: compressed,
  }));

  assert.equal(response.status, 200);
  assert.equal(forwarded.length, 1);
  // The gateway forwards the compressed bytes it received, not their UTF-8 decode, and keeps
  // the encoding header - so the function can decompress a body the proxy never corrupted.
  assert.equal(forwarded[0].encoding, "gzip");
  assert.deepEqual(forwarded[0].bytes, new Uint8Array(compressed));
});

test("a request over the edge window is throttled without spending an invocation", async () => {
  const { handler, forwarded } = gatewayFor({ env: { EDGE_MAX_REQUESTS: "2" } });

  assert.equal((await handler(post({ events: [] }))).status, 200);
  assert.equal((await handler(post({ events: [] }))).status, 200);

  const third = await handler(post({ events: [] }));
  assert.equal(third.status, 429);
  // The wait is the remainder of the current window: a positive number of seconds.
  const retry = Number(third.headers.get("retry-after"));
  assert.ok(Number.isInteger(retry) && retry >= 1 && retry <= 60);
  // Only the two accepted requests ever reached the upstream function.
  assert.equal(forwarded.length, 2);
});

test("the window rolls over so a client is not throttled forever", async () => {
  // One shared KV, so the second gateway sees the counter the first one wrote.
  const kv = new FakeKv();
  const now = gatewayFor({ env: { EDGE_MAX_REQUESTS: "1" }, kv, now: 1_000_000 });
  assert.equal((await now.handler(post({ events: [] }))).status, 200);
  assert.equal((await now.handler(post({ events: [] }))).status, 429);

  // 61 seconds later the fixed window has moved on: the same KV admits the next request.
  const later = gatewayFor({ env: { EDGE_MAX_REQUESTS: "1" }, kv, now: 1_061_000 });
  assert.equal((await later.handler(post({ events: [] }))).status, 200);
});

test("no secret configured means no header is invented", async () => {
  const { handler, forwarded } = gatewayFor({ env: { INGEST_GATEWAY_SECRET: undefined } });
  await handler(post({ events: [] }));

  assert.equal(forwarded.length, 1);
  assert.equal(forwarded[0].secret, null);
});

test("the counter is keyed by a hash, so KV never holds the client address", async () => {
  const kv = new FakeKv();
  const { handler } = gatewayFor({ kv });
  await handler(post({ events: [] }));

  const keys = [...kv.store.keys()];
  assert.equal(keys.length, 1);
  // The address the request came from never appears in the store: the key is `rl:<hash>`.
  assert.ok(!keys[0].includes("203.0.113.7"), `the raw address leaked into the KV key: ${keys[0]}`);
  assert.match(keys[0], /^rl:[0-9a-f]{64}:\d+$/);
});

test("the salt is what makes the stored key one-way", async () => {
  const pepper = new FakeKv();
  await gatewayFor({ kv: pepper, env: { RATE_LIMIT_SALT: "pepper" } })
    .handler(post({ events: [] }));
  const paprika = new FakeKv();
  await gatewayFor({ kv: paprika, env: { RATE_LIMIT_SALT: "paprika" } })
    .handler(post({ events: [] }));

  // Same address, same window: a different salt has to produce a different bucket, or the
  // salt would not be part of the hash at all.
  assert.notEqual([...pepper.store.keys()][0], [...paprika.store.keys()][0]);
});

test("no salt means no KV counter, not a counter keyed by a bare hash", async () => {
  const kv = new FakeKv();
  const { handler, forwarded, logs } = gatewayFor({ kv, env: { RATE_LIMIT_SALT: undefined } });

  // Far past any window: not one of these is counted, because a key without the salt is a
  // hash of an address the whole IPv4 space is small enough to enumerate.
  for (let i = 0; i < 10; i++) {
    assert.equal((await handler(post({ events: [] }, { "cf-ray": "ray-123" }))).status, 200);
  }

  assert.equal(forwarded.length, 10);
  assert.equal(kv.store.size, 0);
  // The stateless part of the edge is unaffected: a gateway with no salt is still a proxy,
  // and the function's own window and the database counter still enforce every limit.
  assert.equal(forwarded[0].secret, "s3cret");
  // The misconfiguration is logged with this request's own correlation id, so the line can
  // be joined to the Edge Function's line for the same request.
  assert.deepEqual(logs[0], {
    stage: "edge_rate_limit",
    outcome: "misconfigured",
    reason: "missing_salt",
    request_id: "ray-123",
  });
});

test("a whitespace-only salt counts as no salt", async () => {
  const kv = new FakeKv();
  const { handler, logs } = gatewayFor({ kv, env: { RATE_LIMIT_SALT: "   " } });

  assert.equal((await handler(post({ events: [] }))).status, 200);
  assert.equal(kv.store.size, 0);
  // The misconfiguration is logged and the request is still forwarded - only the counter is
  // skipped - so the line to look for is the warning, not the absence of any log at all.
  assert.equal(logs.filter((event) => event.outcome === "misconfigured").length, 1);
});

test("a caller-supplied gateway secret cannot be smuggled through", async () => {
  const { handler, forwarded } = gatewayFor();
  await handler(post({ events: [] }, { "x-gateway-secret": "forged" }));

  // The header is rebuilt from this deployment's own configuration, never passed through.
  assert.equal(forwarded[0].secret, "s3cret");
});

test("with no secret configured a spoofed gateway header is dropped, not forwarded", async () => {
  const { handler, forwarded } = gatewayFor({ env: { INGEST_GATEWAY_SECRET: undefined } });
  await handler(post({ events: [] }, { "x-gateway-secret": "forged" }));

  assert.equal(forwarded[0].secret, null);
});

test("the inbound Host is not carried to the upstream function", async () => {
  const { handler, forwarded } = gatewayFor();
  const inbound = post({ events: [] }, { host: "metrics.example.com" });
  // The fixture really did carry the gateway's own hostname, so the assertion below is
  // about the forward, not about a header the test forgot to set.
  assert.equal(inbound.headers.get("host"), "metrics.example.com");

  await handler(inbound);

  assert.equal(forwarded[0].host, null);
});

test("a window shorter than KV's TTL floor still counts and forwards", async () => {
  // 10s * 2 is under the 60s the KV put accepts, so the gateway has to floor the TTL; the
  // fake throws if it does not, which is exactly what production would do.
  const { handler, forwarded } = gatewayFor({ env: { EDGE_WINDOW_SECONDS: "10" } });

  assert.equal((await handler(post({ events: [] }))).status, 200);
  assert.equal(forwarded.length, 1);
});

test("a chunked body over the cap is refused while it is read, not buffered whole", async () => {
  const { handler, forwarded } = gatewayFor();
  // No `content-length` header, so the only guard is the byte counter as the stream is read -
  // `request.text()` would have buffered the whole hostile payload first.
  const request = new Request(INGEST_URL, {
    method: "POST",
    headers: { "content-type": "application/json", "cf-connecting-ip": "203.0.113.7" },
    body: new ReadableStream({
      start(controller) {
        controller.enqueue(new Uint8Array(MAX_BODY_BYTES + 10));
        controller.close();
      },
    }),
    duplex: "half",
  });
  const response = await handler(request);

  assert.equal(response.status, 413);
  assert.equal(forwarded.length, 0);
});

test("a KV failure fails open and is logged, not answered as a 500", async () => {
  // The counter is a network hop and can blip; the authoritative limits live in the function
  // and the database, so an edge miss must forward the request rather than drop it.
  const { handler, forwarded, logs } = gatewayFor({ kv: new ThrowingKv() });
  const response = await handler(post({ events: [] }));

  assert.equal(response.status, 200);
  assert.equal(forwarded.length, 1);
  assert.equal(forwarded[0].secret, "s3cret");
  assert.equal(logs[0].outcome, "fail_open");
  assert.equal(logs[0].reason, "kv_error");
});

test("a failing upstream is answered 502 instead of hanging the client", async () => {
  const logs: LogEvent[] = [];
  const handler = createGateway(
    { SUPABASE_INGEST_URL: INGEST_URL, RATE_LIMIT_SALT: "test-salt", RATE_LIMIT: new FakeKv() },
    {
      now: () => 1_000_000,
      log: (event: LogEvent) => logs.push(event),
      fetch: () => Promise.reject(new Error("upstream down")),
    },
  );

  const response = await handler(post({ events: [] }));
  assert.equal(response.status, 502);
  // The gateway also logs a `gateway_secret` misconfiguration for this deployment (it has no
  // secret configured), so the forward line is found rather than assumed to be the first.
  const forward = logs.find((event) => event.stage === "forward");
  assert.ok(forward !== undefined);
  assert.equal(forward.outcome, "error");
});

test("an upstream that never answers is answered 504, not 502", async () => {
  const logs: LogEvent[] = [];
  const handler = createGateway(
    { SUPABASE_INGEST_URL: INGEST_URL, RATE_LIMIT_SALT: "test-salt", RATE_LIMIT: new FakeKv() },
    {
      now: () => 1_000_000,
      log: (event: LogEvent) => logs.push(event),
      // What the default export's `timeoutAwareFetch` raises once `UPSTREAM_TIMEOUT_MS`
      // expires: a wedged Supabase invocation, not an unreachable one.
      fetch: () => Promise.reject(new UpstreamTimeout()),
    },
  );

  const response = await handler(post({ events: [] }));
  // The pair is the point: both are 5xx and the client retries either, so the only thing that
  // separates them is what they tell an operator. A timeout means "try again in a minute"; a
  // 502 means the deployment is wrong and retrying will not help.
  assert.equal(response.status, 504);
  const forward = logs.find((event) => event.stage === "forward");
  assert.ok(forward !== undefined);
  assert.equal(forward.outcome, "timeout");
});

test("the gateway stamps the upstream request with its correlation id", async () => {
  const { handler, forwarded } = gatewayFor();
  await handler(post({ events: [] }, { "cf-ray": "ray-abc" }));

  // The Edge Function reads this back so its own log line carries the same id.
  assert.equal(forwarded[0].requestId, "ray-abc");
});

test("with no cf-ray a fresh correlation id is generated for the forward", async () => {
  const { handler, forwarded } = gatewayFor();
  await handler(post({ events: [] }));

  assert.match(String(forwarded[0].requestId), /^[0-9a-f-]{36}$/);
});

test("an unsafe x-request-id is not forwarded verbatim", async () => {
  const { handler, forwarded } = gatewayFor();
  await handler(post({ events: [] }, { "x-request-id": "not a token" }));

  // A value outside the safe shape is replaced by a fresh uuid rather than forwarded, so a
  // hostile header cannot bloat or forge the log line it becomes.
  assert.match(String(forwarded[0].requestId), /^[0-9a-f-]{36}$/);
});

test("the edge forwards the client address as x-client-ip and drops the spoofable ones", async () => {
  const { handler, forwarded } = gatewayFor();
  await handler(post({ events: [] }, { "x-client-ip": "1.2.3.4", "x-forwarded-for": "9.9.9.9" }));

  // The address the edge actually saw (cf-connecting-ip, set by `post`) is re-stamped, and a
  // caller-supplied x-client-ip is discarded so a client cannot choose its own bucket.
  assert.equal(forwarded[0].clientIp, "203.0.113.7");
  // cf-connecting-ip is not carried: Cloudflare would rewrite it on the subrequest anyway,
  // and the function reads x-client-ip.
  assert.equal(forwarded[0].connectingIp, null);
});

test("a request with no client address forwards no x-client-ip", async () => {
  const { handler, forwarded } = gatewayFor();
  const request = new Request(INGEST_URL, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ events: [] }),
  });
  await handler(request);

  // An absent address must not become a shared literal bucket the function would throttle.
  assert.equal(forwarded[0].clientIp, null);
});

test("the native limiter is preferred over KV and keyed by a hash", async () => {
  const limiter = new FakeRateLimiter();
  limiter.allow = 2;
  const { handler, forwarded, kv } = gatewayFor({ env: { RATE_LIMITER: limiter } });

  assert.equal((await handler(post({ events: [] }))).status, 200);
  assert.equal((await handler(post({ events: [] }))).status, 200);
  const third = await handler(post({ events: [] }));

  assert.equal(third.status, 429);
  assert.equal(third.headers.get("retry-after"), "60");
  // The KV fallback was never consulted: the native binding is the primary counter.
  assert.equal(kv.store.size, 0);
  // The key the limiter saw is a hash, so it never holds the client address.
  assert.ok(limiter.keys.length > 0);
  assert.match(limiter.keys[0], /^rl:[0-9a-f]{64}$/);
  assert.ok(!limiter.keys[0].includes("203.0.113.7"));
  // Only the two admitted requests reached the upstream function.
  assert.equal(forwarded.length, 2);
});

test("a native limiter error fails open and is logged", async () => {
  const limiter = new FakeRateLimiter();
  limiter.fail = true;
  const { handler, forwarded, logs } = gatewayFor({ env: { RATE_LIMITER: limiter } });

  const response = await handler(post({ events: [] }));

  // The native binding is a network call too, so a blip must forward rather than 500; the
  // authoritative limits live in the function and the database.
  assert.equal(response.status, 200);
  assert.equal(forwarded.length, 1);
  assert.equal(logs[0].outcome, "fail_open");
  assert.equal(logs[0].reason, "limiter_error");
});

test("a salt with no counter store is logged, not passed over silently", async () => {
  const { handler, forwarded, logs } = gatewayFor({
    env: { RATE_LIMIT: undefined, RATE_LIMITER: undefined },
  });

  assert.equal((await handler(post({ events: [] }))).status, 200);
  // The request is still forwarded (the layers below enforce the real limits), but a
  // deployment that bound no counter should see why its edge limiter is doing nothing.
  assert.equal(forwarded.length, 1);
  assert.equal(logs[0].outcome, "misconfigured");
  assert.equal(logs[0].reason, "no_store");
});

test("a body that is not JSON is refused before it is forwarded", async () => {
  const { handler, forwarded } = gatewayFor();
  const request = new Request(INGEST_URL, {
    method: "POST",
    headers: { "content-type": "text/plain", "cf-connecting-ip": "203.0.113.7" },
    body: "not json at all",
  });

  const response = await handler(request);
  assert.equal(response.status, 415);
  // Nothing was spent on it: the refusal happens before the upstream call and before the
  // (stateful) rate-limit counter, exactly like the 405 and the size cap.
  assert.equal(forwarded.length, 0);
});

test("a POST with no content type is refused", async () => {
  const { handler, forwarded } = gatewayFor();
  const request = new Request(INGEST_URL, {
    method: "POST",
    headers: { "cf-connecting-ip": "203.0.113.7" },
    body: JSON.stringify({ events: [] }),
  });

  const response = await handler(request);
  assert.equal(response.status, 415);
  assert.equal(forwarded.length, 0);
});

test("a JSON content type with a charset parameter is accepted", async () => {
  const { handler, forwarded } = gatewayFor();
  const response = await handler(
    post({ events: [] }, { "content-type": "application/json; charset=utf-8" }),
  );

  assert.equal(response.status, 200);
  assert.equal(forwarded.length, 1);
});

test("a forwarded request is logged with its status and how long it took", async () => {
  const logs: LogEvent[] = [];
  let tick = 0;
  const handler = createGateway(
    { SUPABASE_INGEST_URL: INGEST_URL, RATE_LIMIT_SALT: "test-salt", RATE_LIMIT: new FakeKv() },
    {
      now: () => (tick += 5),
      log: (event: LogEvent) => logs.push(event),
      fetch: () => Promise.resolve(new Response(JSON.stringify({ stored: {} }), { status: 200 })),
    },
  );

  const response = await handler(post({ events: [] }));
  assert.equal(response.status, 200);

  const forward = logs.find((event) => event.stage === "forward");
  assert.ok(forward !== undefined, "the gateway logs one line per forward");
  assert.equal(forward.outcome, "ok");
  assert.equal(forward.status, 200);
  // Measured across the upstream call, so a slow Supabase is visible here rather than only
  // as a client-side timeout.
  assert.equal(typeof forward.duration_ms, "number");
  assert.ok(Number(forward.duration_ms) > 0);
});

test("a response the gateway builds itself is uncacheable and cannot be sniffed", async () => {
  const { handler } = gatewayFor();
  // A 405 is a response the gateway builds itself (a forwarded response carries whatever the
  // function set), so it is the one that shows the shared JSON shape.
  const response = await handler(new Request(INGEST_URL, { method: "GET" }));

  assert.equal(response.status, 405);
  assert.equal(response.headers.get("cache-control"), "no-store");
  assert.equal(response.headers.get("x-content-type-options"), "nosniff");
  assert.equal(response.headers.get("content-type"), "application/json");
});

test("the build that sent a batch is forwarded and lands on the log line", async () => {
  const { handler, forwarded, logs } = gatewayFor();
  await handler(post({ events: [] }, { "x-client-version": "0.1.0" }));

  // Forwarded so the function's own `stored` line carries it, and logged here so an incident
  // can be sliced by build without parsing an event body.
  assert.equal(forwarded[0].clientVersion, "0.1.0");
  const forward = logs.find((event) => event.stage === "forward");
  assert.ok(forward !== undefined);
  assert.equal(forward.client_version, "0.1.0");
});

test("a User-Agent naming the game resolves to its version when the header is absent", async () => {
  const { handler, forwarded } = gatewayFor();
  // What Managers/TelemetryUploader.gd sets; Godot's own `GodotEngine/4.x (stable; ...)` default
  // resolves the same way, which is why the pattern accepts both prefixes.
  await handler(post({ events: [] }, { "user-agent": "HololiveTheProphecy/0.2.0" }));

  assert.equal(forwarded[0].clientVersion, "0.2.0");
});

test("an unsafe client version is dropped rather than forwarded", async () => {
  const { handler, forwarded } = gatewayFor();
  // A header value is valid HTTP here but not a token, so it is replaced by nothing at all: the
  // header is a diagnostic and must never be the reason a batch is refused.
  const response = await handler(
    post({ events: [] }, { "x-client-version": "version with spaces", "user-agent": "curl/8.0" }),
  );

  assert.equal(response.status, 200);
  assert.equal(forwarded.length, 1);
  assert.equal(forwarded[0].clientVersion, null);
});

test("an unsupported content-encoding is refused before it is forwarded", async () => {
  const { handler, forwarded } = gatewayFor();
  const request = new Request(INGEST_URL, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "content-encoding": "br",
      "cf-connecting-ip": "203.0.113.7",
    },
    body: "{not-gzip}",
  });

  const response = await handler(request);
  assert.equal(response.status, 415);
  // The function would refuse it too, but only after a Supabase invocation was spent on it.
  assert.equal(forwarded.length, 0);
});

test("the JWT headers survive the allowlist while a forged one does not", async () => {
  const { handler, forwarded } = gatewayFor();
  await handler(post(
    { events: [] },
    {
      authorization: "Bearer anon-key",
      apikey: "anon-key",
      "x-custom-header": "smuggled",
      "x-client-ip": "1.2.3.4",
    },
  ));

  const headers = forwarded[0].headers;
  // The two the Supabase gateway verifies the JWT with must survive, or production answers
  // every batch with a 401 (`verify_jwt = true`).
  assert.equal(headers.authorization, "Bearer anon-key");
  assert.equal(headers.apikey, "anon-key");
  // Everything outside the allowlist is dropped, and the address is re-stamped from the edge.
  assert.equal(headers["x-custom-header"], undefined);
  assert.equal(headers["x-client-ip"], "203.0.113.7");
});

test("a gateway with no secret logs the misconfiguration instead of failing silently", async () => {
  const { handler, logs } = gatewayFor({ env: { INGEST_GATEWAY_SECRET: undefined } });
  await handler(post({ events: [] }, { "cf-ray": "ray-secret" }));

  // Without its secret the gateway forwards nothing the function can authenticate, so a
  // deployment that set one on the function refuses every request with a 403.
  const line = logs.find((event) => event.stage === "gateway_secret");
  assert.ok(line !== undefined);
  assert.equal(line.outcome, "misconfigured");
  assert.equal(line.reason, "missing_secret");
  assert.equal(line.request_id, "ray-secret");
});

