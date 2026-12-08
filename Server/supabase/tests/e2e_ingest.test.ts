// End-to-end ingest test against a *real* local Supabase stack.
//
// This is the one test that boots Postgres, PostgREST and the Edge Runtime together and POSTs
// a batch through the deployed function into a real database - the only place the migrations,
// the `ingest_telemetry_batch` RPC, the local secrets wiring and gzip decompression are
// exercised as one path. It is deliberately NOT part of the offline suites the `validate` job
// runs (those import the modules with a fake DB and no network); it lives here and is driven
// only by `.github/workflows/server_e2e.yml`, which starts the stack first.
//
//   supabase start
//   supabase functions serve telemetry-ingest --no-verify-jwt --env-file <env>
//   node --test Server/supabase/tests/e2e_ingest.test.ts
//
// Every case skips (rather than fails) when E2E_GATEWAY_SECRET is unset, so running this file
// without a live function is a no-op instead of a red test.

import assert from "node:assert/strict";
import { test } from "node:test";
import { gzipSync } from "node:zlib";
import { SCHEMA_VERSION } from "../functions/telemetry-ingest/rows.ts";

const URL = process.env.E2E_INGEST_URL ?? "http://127.0.0.1:54321/functions/v1/telemetry-ingest";
const SECRET = process.env.E2E_GATEWAY_SECRET ?? "";
/** A fixed uuid: the stack is fresh per run, so two cases on one run never collide with another. */
const RUN_ID = "11111111-2222-3333-4444-555555555555";
/** Skip everything unless the workflow wired up a live function and its gateway secret. */
const skip = SECRET === "" ? "E2E_GATEWAY_SECRET not set (no live function to test)" : false;

const runStarted = (): Record<string, unknown> => ({
  type: "run_started",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  player_anon_id: "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
  balance_hash: "e2e-balance",
  game_version: "0.1.0",
  is_debug_build: false,
  ally_lineup: ["striker", "healer", "buff"],
  decklist: [[2, 7]],
  config: { hand_size: 7 },
  flags: { exp: true },
  run_seed: 4242,
  player_run_number: 1,
  t: 100,
});

const runEnded = (): Record<string, unknown> => ({
  type: "run_ended",
  schema_version: SCHEMA_VERSION,
  run_id: RUN_ID,
  victory: true,
  abandoned: false,
  was_debug_tainted: false,
  end_reason: "final_wave_cleared",
  final_wave: 1,
  total_turns: 0,
  total_decisions: 0,
  killed_by: null,
  t: 200,
});

const batch = (): Record<string, unknown>[] => [runStarted(), runEnded()];

/** POSTs a body to the function with (or without) the gateway secret and an optional encoding. */
const call = async (
  body: Uint8Array | string,
  options: { gatewaySecret?: string; encoding?: string } = {},
): Promise<Response> => {
  const headers: Record<string, string> = { "content-type": "application/json" };
  if (options.encoding) headers["content-encoding"] = options.encoding;
  const secret = options.gatewaySecret === undefined ? SECRET : options.gatewaySecret;
  if (secret !== "") headers["x-gateway-secret"] = secret;
  return fetch(URL, { method: "POST", headers, body });
};

/** The `stored` counts a successful response carries (the RPC's real ROW_COUNTs). */
const storedOf = async (response: Response): Promise<Record<string, number>> => {
  const body = (await response.json()) as { stored?: Record<string, number> };
  return body.stored ?? {};
};

test("a direct hit without the gateway secret is refused", { skip }, async () => {
  const response = await call(JSON.stringify({ events: batch() }), { gatewaySecret: "" });
  assert.equal(response.status, 403);
});

test("a plain JSON batch is written to the real database", { skip }, async () => {
  const response = await call(JSON.stringify({ events: batch() }));
  assert.equal(response.status, 200);
  const stored = await storedOf(response);
  // The RPC's own row counts are the proof the rows reached Postgres: both halves of the run.
  assert.equal(stored.run_starts, 1);
  assert.equal(stored.run_ends, 1);
});

test("the same batch replayed as gzip is accepted and writes nothing new", { skip }, async () => {
  // Gzip exercises the decompression path; the replay exercises write-once (the second write
  // updates no column, so the RPC reports zero rows written) - both against the real RPC.
  const compressed = gzipSync(new TextEncoder().encode(JSON.stringify({ events: batch() })));
  const response = await call(compressed, { encoding: "gzip" });
  assert.equal(response.status, 200);
  const stored = await storedOf(response);
  assert.equal(stored.run_starts, 0);
  assert.equal(stored.run_ends, 0);
});

test("a gzip body that expands past the cap is refused", { skip }, async () => {
  // 2 MiB of one repeated byte compresses to a few KB but expands past MAX_BODY_BYTES.
  const huge = "a".repeat(2 * 1024 * 1024);
  const compressed = gzipSync(new TextEncoder().encode(JSON.stringify({ events: [], pad: huge })));
  const response = await call(compressed, { encoding: "gzip" });
  assert.equal(response.status, 413);
});

test("an unsupported content-encoding is refused", { skip }, async () => {
  const response = await call("{}", { encoding: "br" });
  assert.equal(response.status, 415);
});
