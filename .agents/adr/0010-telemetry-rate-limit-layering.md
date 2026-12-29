# 0010. The edge gateway owns per-IP rate limiting; Postgres keeps only the backstop

- **Status:** Accepted
- **Decision:** per-IP request limiting lives at the Cloudflare gateway (`Server/gateway/worker.ts`,
  Cloudflare's native Rate Limiting binding); the Edge Function's Postgres counter
  (`check_ingest_rate_limits`, migrations 017/025) remains a backstop for traffic that bypasses
  the edge and is simplified only after the edge is proven on a custom domain.

## Context

`Server/supabase/functions/telemetry-ingest/rate_limit.ts` enforces a per-IP fixed window and a
global circuit breaker through `public.check_ingest_rate_limits()` (017, rewritten in 025): one
extra Postgres RPC and counter write ahead of every non-empty ingest RPC.
`Server/gateway/worker.ts` already sits in front with an approximate per-IP limit (Cloudflare
`[[ratelimits]]`, KV fallback).

Keeping both layers costs a second Postgres round-trip per batch, MVCC churn and row-lock
contention on the global bucket (which led to the `RATE_LIMIT_GLOBAL_SHARDS` shard key), the
`telemetry_rate_limits` table with an hourly cleanup tier, `v_ops_rate_limit_pressure`, and the
`rate_limit_pressure` verdicts in `check_telemetry_health()`.

Removing the Postgres half today is unsafe:
- the function is reachable directly at `*.supabase.co` with the game's public publishable key;
  when `INGEST_GATEWAY_SECRET` is unset or mid-rotation, the Edge Function is the only gate;
- the gateway's `[[ratelimits]]` binding is per-IP only; a distributed flood spread across
  addresses is stopped only by the global breaker in Postgres;
- production has not been observed under real traffic behind a custom domain yet (`workers_dev =
  true` remains the shipped route, which bypasses the zone's WAF and rate-limit rules).

## Decision

Keep both layers unchanged for now and do not grow the Postgres counter surface. Revisit only when
all of these hold: the client posts to a custom domain route, `workers_dev = false`, the zone's
rate-limiting/WAF rules are active, `INGEST_GATEWAY_SECRET` is verified set in production, and the
hourly health poll (`Server/check_health.sql`) has been green for a full week of traffic.

On that trigger, move the global breaker to the edge (Cloudflare rate-limit rule or a Durable
Object) and drop `check_ingest_rate_limits`, `telemetry_rate_limits`, `v_ops_rate_limit_pressure`,
the sharding parameters and the rate-limit health verdicts in one migration with the same psql
parity test.

## Consequences

- The hot path stays two RPCs per non-empty batch and `rate_limit.ts` keeps its salt and
  gateway-secret logic. The shared HTTP contract lives in
  `Server/supabase/functions/_shared/telemetry_http.ts`, so the edge and function layers cannot
  drift on body caps, header token shapes, content-encoding or address hashing.
- A misconfigured gateway cannot silently open the endpoint: the secret check and the Postgres
  window/breaker are still enforced.
- Removing the Postgres limiter later is an additive migration, not a rewrite of the handler.

## Alternatives considered

- **Remove the Postgres limiter now.** Rejected: direct hits with the public key while the gateway
  secret is unset or rotating would be unbounded, and the global breaker has no edge equivalent yet.
- **Move per-IP limiting entirely to Postgres.** Rejected: every rejected request would still cost
  a Supabase invocation, a pooled connection and a counter write; the edge exists to shed that load.
- **Delete the sharding option but keep the counter.** Not worth a migration on its own: the
  default is one shard and the option is inert until traffic requires it.