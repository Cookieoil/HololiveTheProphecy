// Cross-layer contract tests: the edge gateway (./worker.ts) and the Edge Function
// (../supabase/functions/telemetry-ingest/handler.ts) each enforce their own half of the
// ingest contract, and several rules are duplicated between them on purpose - the body cap,
// what a client-version token may look like, the correlation id, the `405 POST only` the
// deploy probes key on, and the client address the gateway forwards for the function to
// bucket on.
//
// Their own suites cannot see those two copies drifting apart: each layer passes alone while
// the pair disagrees, and the symptom is a batch one layer accepts and the other refuses, a
// deploy probe failing on a status nobody changed, or a rate limit that quietly buckets every
// player behind one edge location together. So this suite drives a request through the real
// gateway into the real handler and asserts they answer the same way - offline, like the rest:
//
//   node --test "Server/gateway/*.test.ts"

import assert from "node:assert/strict";
import { test } from "node:test";
import {
  clientVersionOf,
  createGateway,
  MAX_BODY_BYTES as EDGE_BODY_BYTES,
  requestIdOf,
} from "./worker.ts";
import {
  createIngestHandler,
  MAX_BATCH,
  MAX_BODY_BYTES as FUNCTION_BODY_BYTES,
} from "../supabase/functions/telemetry-ingest/handler.ts";
import type { DbClient } from "../supabase/functions/telemetry-ingest/handler.ts";
import { SCHEMA_VERSION } from "../supabase/functions/telemetry-ingest/rows.ts";

const INGEST_URL = "https://project.supabase.co/functions/v1/telemetry-ingest";
const GATEWAY_SECRET = "s3cret";
const CLIENT_ADDRESS = "203.0.113.7";
const RUN_ID = "11111111-2222-3333-4444-555555555555";

/** The function's environment: configured, with a gateway secret and a rate-limit salt. */
const FUNCTION_ENV: Record<string, string | undefined> = {
  SUPABASE_URL: "https://db.invalid",
  SUPABASE_SERVICE_ROLE_KEY: "service-role-key",
  INGEST_GATEWAY_SECRET: GATEWAY_SECRET,
  RATE_LIMIT_SALT: "test-salt",
};

type RpcCall = { fn: string; args: Record<string, unknown> };

/** A database that records the RPCs it is asked for and answers as an accepted batch. */
const recordingDb = (calls: RpcCall[]): DbClient => ({
  rpc: (fn: string, args: Record<string, unknown>) => {
    calls.push({ fn, args });
    return Promise.resolve({ data: {}, error: null });
  },
});

/** The real handler, with a recording database and a captured log sink. */
const handlerFor = (calls: RpcCall[], logs: Record<string, unknown>[]) =>
  createIngestHandler({
    getEnv: (name: string) => FUNCTION_ENV[name],
    createDb: () => recordingDb(calls),
    log: (event: Record<string, unknown>) => logs.push(event),
    now: () => 1_000_000,
  });

/**
 * The real gateway in front of the real handler, wired the way production wires them: the
 * gateway's outbound `fetch` is the function, so a request travels both layers' rules and
 * also proves the stamped headers survive the handoff.
 */
const stackFor = () => {
  const calls: RpcCall[] = [];
  const logs: Record<string, unknown>[] = [];
  const handler = handlerFor(calls, logs);
  const forwarded: Request[] = [];
  const gateway = createGateway(
    {
      SUPABASE_INGEST_URL: INGEST_URL,
      INGEST_GATEWAY_SECRET: GATEWAY_SECRET,
      RATE_LIMIT_SALT: "test-salt",
      RATE_LIMITER: { limit: async () => ({ success: true }) },
    },
    {
      now: () => 1_000_000,
      log: () => {},
      fetch: async (request: Request) => {
        forwarded.push(request);
        return handler(request);
      },
    },
  );
  return { gateway, calls, logs, forwarded };
};

/** A request shaped like the game client's: JSON, from an address, carrying the secret. */
const batchRequest = (body: unknown, headers: Record<string, string> = {}): Request =>
  new Request(INGEST_URL, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "cf-connecting-ip": CLIENT_ADDRESS,
      "x-gateway-secret": GATEWAY_SECRET,
      ...headers,
    },
    body: JSON.stringify(body),
  });

/**
 * One event the ingest accepts, so a request reaches the write path: an empty batch returns
 * early without logging, and the log line is what the version and correlation-id checks read.
 */
const acceptedEvent = () => ({
  type: "decision",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  event_id: "99999999-8888-7777-6666-555555555555",
  turn_number: 0,
  decision_type: "play_card",
  offered: {},
  chosen: {},
  t: 1_700_000_000,
});

test("both layers cap a request body at the same size", async () => {
  // Two independent constants guard one endpoint: if they drift, the more generous layer
  // buffers a payload the stricter one then refuses - or worse, parses it.
  assert.equal(EDGE_BODY_BYTES, FUNCTION_BODY_BYTES);

  const declared = String(FUNCTION_BODY_BYTES + 1);
  const oversized = (): Request =>
    new Request(INGEST_URL, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "content-length": declared,
        "x-gateway-secret": GATEWAY_SECRET,
      },
    });

  const { gateway } = stackFor();
  assert.equal((await gateway(oversized())).status, 413);

  const calls: RpcCall[] = [];
  assert.equal((await handlerFor(calls, [])(oversized())).status, 413);
  assert.equal(calls.length, 0, "an over-large body must not reach the database");
});

test("a batch at the event cap still fits inside the body cap", () => {
  // A client that fills a batch to MAX_BATCH must not then be refused for its size: the two
  // caps bound different things and only together do they define what a batch may carry.
  const decision = {
    type: "decision",
    schema_version: SCHEMA_VERSION,
    run_id: RUN_ID,
    turn_number: 3,
    wave_index: 1,
    event_id: "99999999-8888-7777-6666-555555555555",
    decision_type: "play_card",
    thinking_time_ms: 4200,
    context: { metrics: { ally_hp_pct: 0.72, enemy_hp_pct: 0.41, threat_ratio: 0.33 } },
    offered: {
      playable_skill_ids: ["striker_1", "healer_2"],
      offered_card_keys: ["3", "7", "11"],
      ready_ultimate_skills: ["striker_ult"],
      active_enemy_ids: ["normal_enemy", "elite_enemy"],
      intent_max_roll: 6,
      intent_condition_met: true,
      intent_ultimate_imminent: false,
    },
    chosen: {
      skill_id: "striker_1",
      target_ally_id: "striker",
      card: { key: "7", parity: "odd", effective_value: 11, merge_rank: 2 },
    },
    outcome: { damage_dealt: 14 },
    t: 1_700_000_000,
  };
  const body = JSON.stringify({ events: Array.from({ length: MAX_BATCH }, () => decision) });
  const bytes = new TextEncoder().encode(body).length;

  assert.ok(
    bytes < FUNCTION_BODY_BYTES,
    `a full batch of ${MAX_BATCH} events is ${bytes} bytes, past the ${FUNCTION_BODY_BYTES}-byte cap it must fit in`,
  );
});

test("both layers answer the deploy probes' GET with 405 POST only", async () => {
  // `deploy_server.yml` treats a keyed 405 from the *.supabase.co URL as proof the deployed
  // modules boot, and `deploy_gateway.yml` a 200 from the Worker. A GET must therefore be
  // refused by the handler itself, and never forwarded by the gateway.
  const { gateway, forwarded } = stackFor();
  const edge = await gateway(new Request(INGEST_URL, { method: "GET", headers: { apikey: "publishable" } }));
  assert.equal(edge.status, 405);
  assert.equal(forwarded.length, 0);

  const fn = await handlerFor([], [])(new Request(INGEST_URL, { method: "GET" }));
  assert.equal(fn.status, 405);
  assert.deepEqual(await fn.json(), { error: "POST only" });
});

test("both layers accept and reject the same client-version tokens", async () => {
  // The value is logged by both layers so an incident can be sliced by build; a token one
  // layer keeps and the other drops would make the two log streams disagree on the build.
  // A newline cannot be tested here: `new Request` refuses such a header value outright, so
  // the runtime rejects it long before either layer's pattern does.
  const values = [
    "0.1.0",
    "1.2.3-beta.1+5",
    "a".repeat(32),
    "a".repeat(33), // one past the 32-character cap
    "1.0.0 beta", // a space is not a token
    "1.0.0;drop", // a delimiter that would split a log field
  ];

  for (const value of values) {
    const headers = { "x-client-version": value };
    const atTheEdge = clientVersionOf(batchRequest({ events: [acceptedEvent()] }, headers));

    const logs: Record<string, unknown>[] = [];
    await handlerFor([], logs)(batchRequest({ events: [acceptedEvent()] }, headers));
    const atTheFunction = logs.at(-1)?.client_version ?? "";

    assert.equal(atTheFunction, atTheEdge, `the two layers disagree on the build ${JSON.stringify(value)}`);
  }
});

test("the correlation id the gateway stamps is the one the function logs", async () => {
  const { gateway, forwarded, logs } = stackFor();
  const request = batchRequest({ events: [acceptedEvent()] }, { "x-request-id": "req-abc.123" });
  assert.equal(requestIdOf(request), "req-abc.123");

  const response = await gateway(request);
  assert.equal(response.status, 200);
  assert.equal(forwarded.length, 1);
  assert.equal(forwarded[0].headers.get("x-request-id"), "req-abc.123");
  // One id in both log streams is what lets an operator join the two halves of a request.
  assert.equal(logs.at(-1)?.request_id, "req-abc.123");
});

test("the address the gateway saw reaches the function as a hash, never raw", async () => {
  // Cloudflare rewrites `cf-connecting-ip` on a Worker subrequest, so the gateway forwards
  // the address it saw as `x-client-ip`; the function trusts it only because the gateway
  // secret verified. If that handoff broke, every player would share one bucket.
  const { gateway, calls } = stackFor();
  const response = await gateway(batchRequest({ events: [acceptedEvent()] }));
  assert.equal(response.status, 200);

  const limit = calls.find((call) => call.fn === "check_ingest_rate_limits");
  assert.ok(limit, "the rate limiter must have been consulted");
  const key = String(limit.args.p_ip_key);
  assert.ok(key.startsWith("ip:"), `the per-address bucket must be the salted hash, got "${key}"`);
  assert.ok(!key.includes(CLIENT_ADDRESS), "the raw address must never reach the database");
});
