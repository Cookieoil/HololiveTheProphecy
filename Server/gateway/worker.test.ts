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
//
// Run with:  node --test "Server/gateway/*.test.ts"

import assert from "node:assert/strict";
import { test } from "node:test";
import {
  createGateway,
  MAX_BODY_BYTES,
  type EdgeStore,
  type GatewayEnv,
} from "./worker.ts";

const INGEST_URL = "https://project.supabase.co/functions/v1/telemetry-ingest";

/** A minimal stand-in for a Cloudflare KV namespace. */
class FakeKv implements EdgeStore {
  store: Map<string, string> = new Map();
  async get(key: string): Promise<string | null> {
    return this.store.get(key) ?? null;
  }
  async put(key: string, value: string): Promise<void> {
    this.store.set(key, value);
  }
}

type Outbound = { url: string; secret: string | null; body: string };

/** A gateway whose clock and outbound fetch are driven by the test. */
const gatewayFor = (
  options: { env?: Partial<GatewayEnv>; kv?: EdgeStore; outbound?: Outbound[]; now?: number } = {},
) => {
  const forwarded: Outbound[] = options.outbound ?? [];
  const kv = options.kv ?? new FakeKv();
  const env: GatewayEnv = {
    SUPABASE_INGEST_URL: INGEST_URL,
    INGEST_GATEWAY_SECRET: "s3cret",
    RATE_LIMIT: kv,
    ...options.env,
  };
  const handler = createGateway(env, {
    now: () => options.now ?? 1_000_000,
    fetch: async (request: Request) => {
      forwarded.push({
        url: request.url,
        secret: request.headers.get("x-gateway-secret"),
        body: await request.text(),
      });
      return new Response(JSON.stringify({ stored: { decisions: 0 } }), { status: 200 });
    },
  });
  return { handler, kv, forwarded };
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
