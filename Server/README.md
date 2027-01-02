# Telemetry — metric server

Human-centric gameplay analytics for *Hololive: The Prophecy*, in the spirit of
Mega Crit's Slay the Spire metric server: collect what **real players** decide,
not what a bot would, so balancing reflects human behaviour while still being
immune to selection bias (the "Madness" trap below).

## The four questions this answers

1. **Pick rate** — when a player is offered a choice (a hand, a merge, a ready
   Ultimate), what do they actually pick? Every decision event carries the full
   *offered* set — the skills that were legally castable, the cards in hand, the
   ready Ultimates — so the denominator is real: `picked / offered`.
2. **What players chose instead** — the opportunity cost. For every offer that was
   passed over, what did they do: attack with another skill, merge, convert an
   action, hold the Ultimate, or end the turn with actions left?
3. **Winning vs losing matches, de-biased** — how often each skill / Ultimate /
   card tier appeared in a *win* and in a *loss*, next to an
   **advantage-adjusted lift**. Each decision is bucketed by the board state
   *before* it happened (`winning` / `even` / `desperate`), and the lift subtracts
   that bucket's baseline win rate. A play that only ever shows up in
   already-winning games scores near zero instead of looking overpowered — the
   exact trap that made *Madness* look broken in Slay the Spire.
4. **Strategy against specific enemies** — what players do while facing a given
   enemy and under a threatening intent (action mix, preferred skills, focus
   fire), and how much HP that enemy's skill actually takes off them, joined with
   the strategy used that turn.

## Two stages

### Stage 1 — local spool + offline report (works today)

The game writes every event to a per-run JSONL file under
`user://telemetry/spool/` (`Core/Telemetry/JsonlFileSink.gd`). Nothing leaves the
machine, and each line is flushed as it is written, so a crash loses at most the
event being written.

```powershell
# auto-detects the Godot user:// spool, or pass a directory of *.jsonl files
python Tools/analyze_telemetry.py
python Tools/analyze_telemetry.py path\to\spool --json report.json
python Tools/analyze_telemetry.py --include-debug   # include tainted runs
```

The report prints run outcomes (including abandoned runs), true pick rates for
skills / Ultimates / cards, the prompt pick rates, the "chose instead" table, the
win/loss presence + de-biased lift table, the enemy strategy breakdown, the
situational damage matrix, plus:

- **Roster coverage** — was each ally ever used at all? (healer and buff sat at
  **0%** in the first real session while striker was used in every run)
- **Wasted resources** — turns ended with actions unspent while skills were still
  playable, and how often `convert` was used at all
- **Experience cohorts** — the same pick rates for a player's first 3 runs vs run 4
  onward, which separates "this kit is weak" from "nobody has found it yet"
- **Defeat causes** — which enemy skill or status actually killed an ally / ended
  the run
- **Replayable seeds** — every run records its `run_seed`, so a flagged outlier
  can be reloaded and reproduced exactly

Standard library only.

```powershell
python Tools/analyze_telemetry.py --production-only   # real players only
```

`--production-only` drops developer-build runs (`is_debug_build`), which is the
default the hosted views use: an editor playtest must never land in a player
balance number.

### Stage 2 — hosted ingest (Supabase / PostgreSQL)

```
Server/supabase/
  config.toml                            # the CLI project config: `supabase db push` and
                                         # `functions deploy` read it, and it states the Edge
                                         # Function's verify_jwt = true
  migrations/001_telemetry_tables.sql    # tables + indexes + RLS
  migrations/002_analytics_views.sql     # v_skill_pick_rates, v_ultimate_rates,
                                         # v_card_rates, v_chose_instead,
                                         # v_win_loss_presence, v_enemy_strategy,
                                         # v_situational_matchup, v_target_priority,
                                         # v_roster_coverage, v_wasted_resources,
                                         # v_cohort_pick_rates, v_defeat_causes,
                                         # v_replayable_runs, v_run_overview
  migrations/003_run_flags.sql           # telemetry_runs.flags + v_flag_cohorts
  migrations/004_flag_cohorts_by_balance.sql  # v_flag_cohorts scoped per balance patch
  migrations/005_exclude_abandoned_from_flag_cohorts.sql  # ... and never counting an
                                         # abandoned run as a loss
  migrations/006_view_parity_with_the_local_report.sql  # v_replayable_runs production
                                         # only, and the missing-metrics stratum
  migrations/007_received_at.sql         # telemetry_runs/turns/decisions.received_at, a
                                         # server-side stamp a client clock cannot fake
  migrations/008_lock_down_analytics_views.sql  # views run security_invoker + SELECT
                                         # revoked from anon/authenticated
  migrations/009_ingest_telemetry_batch.sql  # one write-once, transactional RPC replaces
                                         # the seven per-table upserts
  migrations/010_ingest_rate_limits.sql  # an UNLOGGED counter table + the atomic
                                         # check_ingest_rate_limit (superseded by 017)
  migrations/011_telemetry_retention.sql  # the batched, dry-runnable prune_telemetry_data
                                         # (noise / raw-context / age) + its partial index
  migrations/012_ops_views.sql           # v_ops_ingest_daily, v_ops_versions,
                                         # v_ops_storage_footprint, v_ops_rate_limit_pressure
  migrations/013_schedule_telemetry_retention.sql  # the pg_cron job that runs the prune daily;
                                         # a no-op where pg_cron is not installed
  migrations/014_purge_player_data.sql   # the revocable, dry-runnable erase of one player's
                                         # telemetry, and the cascade the test proves
  migrations/015_ops_health_check.sql    # check_telemetry_health(): the v_ops_* numbers turned
                                         # into ok / warning / critical verdicts
  migrations/016_retention_scaling.sql   # the prune rescheduled hourly (a single daily call
                                         # retires fewer rows than a run's decisions produce),
                                         # + the partial indexes the compaction scans need
                                         # + the `retention_ran` health check
  migrations/017_combined_rate_limit.sql  # one atomic check of the per-IP window and the
                                         # global breaker, so the Edge Function's two counter
                                         # calls collapse to one round-trip; drops 010's
                                         # single-bucket check_ingest_rate_limit
  migrations/018_grant_service_role_to_the_telemetry_tables.sql  # explicit service_role
                                         # privileges on the 001 tables (and SELECT on the
                                         # views): the ingest RPC runs security invoker, so
                                         # without them every batch is a 42501 the client
                                         # retries forever
  migrations/019_health_check_storage_critical.sql  # a second, higher storage threshold, so
                                         # the quota is a critical (paging) finding before the
                                         # database fills instead of a warning nobody reads
  migrations/020_health_check_retention_backlog.sql  # the two failures every other check calls
                                         # healthy: retention succeeding but falling behind,
                                         # and clients being throttled
  migrations/021_rate_limit_cleanup_off_the_hot_path.sql  # the counter stops sampling a
                                         # DELETE on the request path; the hourly sweep owns
                                         # bucket cleanup, on a two-hour window
  migrations/022_sharded_global_breaker_in_ops_view.sql  # v_ops_rate_limit_pressure folds
                                         # the `global`/`global:*` shards into one summed
                                         # breaker row, so the health check stays correct
                                         # when RATE_LIMIT_GLOBAL_SHARDS > 1
  migrations/023_health_verdicts_that_cannot_go_quiet.sql  # ingest_stalled that stays critical,
                                         # a paused/stale retention job, the event-cap and
                                         # breaker throttling verdicts, a batched bucket sweep,
                                         # and overflow-safe ops-view sums
  migrations/024_analytics_reader_role.sql  # the dedicated read-only role 008 anticipated:
                                         # SELECT on the tables an invoker view reads and on
                                         # every v_* view, read-only by default, nologin until
                                         # an operator sets a password
  migrations/025_rate_limit_overflow_and_bounded_cleanup.sql  # the ops view's total_activity
                                         # summed in int4 (22003 during a flood), a counter that
                                         # could overflow into fail_open, a breaker verdict the
                                         # per-IP checks masked, and a sweep unbounded per call
  migrations/026_unfinished_runs_are_not_losses.sql  # a run whose run_ended never arrived has
                                         # victory = null, which both win views scored as 0.0
  migrations/027_views_that_survive_a_malformed_row.sql  # a JSONB field whose inner type is
                                         # wrong (`"applied": "oops"`, a scalar where an array
                                         # belongs) failed the view that read it, forever
  migrations/028_ensure_telemetry_retention_is_scheduled.sql  # pg_cron enabled *after* 013/016
                                         # ran left no telemetry-retention job at all; schedules
                                         # it by name, because pg_cron grants select - not delete
                                         # - on cron.job to the deploy role
  migrations/029_ingest_stalled_expects_traffic.sql  # `ingest_stalled` is a traffic SLA at
                                         # launch: `p_expect_traffic` lets a pre-launch project
                                         # turn the expectation off, naming the last arrival,
                                         # without blinding any other verdict
  functions/_shared/telemetry_http.ts    # body cap, header token shapes and response envelope
                                         # shared by the gateway and the Edge Function
  functions/telemetry-ingest/index.ts    # validated, idempotent batch ingest
  functions/telemetry-ingest/deno.lock   # the pinned esm.sh dependency graph, enforced
                                         # with `deno check --frozen-lockfile`
  functions/telemetry-ingest/rate_limit.ts  # per-IP window + global circuit breaker
  gateway/worker.ts                      # Cloudflare edge proxy: per-IP limit + secret
  gateway/wrangler.toml.example          # how to deploy the edge gateway
  tests/supabase_roles.sql               # creates anon / authenticated / service_role, so the
                                         # guarded ACL blocks in 008-029 actually execute in the
                                         # gate; apply it BEFORE the migrations
  tests/migrations_test.sql              # 001-029 applied to a real PostgreSQL, then the
                                         # views, the RPC, the counter, the prune and the API
                                         # role boundary asserted
```

`telemetry_runs.flags` holds the staged flags that were ON for a run (see
`Core/FeatureFlags.gd` and `Data/json/features.json`), and `v_flag_cohorts` reports
each flag's win rate next to the runs that never had it — scoped to the **same
`balance_hash`**, so a balance patch is never read as a flag effect — so an
experiment is read before it is rolled out to everyone. Flags do not enter
`balance_hash`: they are recorded per run, so raising a rollout does not
re-partition earlier balance data.

Every view is **production only**: runs from a developer build or touched by a
tester tool are excluded.

Deploy:

```powershell
cd Server
supabase link --project-ref <ref>
supabase db push                                     # applies every migration in order
supabase functions deploy telemetry-ingest           # settings from config.toml
```

`supabase/config.toml` is committed, so the function's settings are the ones the repository
declares rather than flags on the command line: `[functions.telemetry-ingest]` with
`verify_jwt = true` is the CLI's default stated explicitly.

It is worth being precise about what that check does here, because the shipped key is a
Supabase **publishable** key (`sb_publishable_...`): publishable keys are not JWTs, so the
platform check accepts one for migration compatibility and passes the caller through
**unverified** (Supabase, *API keys* → Known limitations). A request still needs *a* key —
without one the gateway answers `401 UNAUTHORIZED_NO_AUTH_HEADER` — but the key ships inside
the game, so it identifies nobody. What actually bounds this endpoint is the function's own:
the 1 MiB body cap and the envelope validation (`handler.ts`), the per-IP window and the
global breaker (`rate_limit.ts`), and the `X-Gateway-Secret` check that only a deployed edge
gateway can satisfy. The body cap is enforced on the *decompressed* size: a request may send
`Content-Encoding: gzip`, which the function gunzips through the same 1 MiB bound, so
compression cannot smuggle a larger payload past it (any other coding is a `415`, and a corrupt
or over-expanding stream a `400`/`413`). The client sends the key as **both** `apikey` and
`Authorization: Bearer`
(`Managers/TelemetryUploader.gd`), which is what makes it work with a publishable key and with
a legacy anon JWT alike.

That deploy also runs on its own: `.github/workflows/deploy_server.yml` applies the pending
migrations and redeploys the function on every merge to `main` that touches `Server/supabase/`,
rehearsing on the `staging` environment before promoting `production` (the job itself is the
reusable `.github/workflows/deploy_server_environment.yml`). It prints a notice instead of
failing on a repository with no project
configured; its header lists the project ref and the two secrets it reads, all of them
per-environment and none of them in the repository. The ref is read from the Variables tab
or the Secrets tab, whichever it was filed under, and every command runs from `Server/` —
where the CLI finds `./supabase/`.

It then **probes the deployed endpoint**, because `db push` and `functions deploy` both exit
`0` for a function that fails to boot. The probe sends the publishable key out of
`project.godot` — public by design, so it needs no new secret — which carries it past
Supabase's own `401` and into `handler.ts`, whose `405 POST only` is the only answer that
proves the deployed modules loaded. A `401` there is a failure, not a pass: it means the
key the client ships would be refused too.

`.github/workflows/deploy_gateway.yml` is the same story for the edge (rehearse on `staging`,
then promote `production`): a merge that touches
`Server/gateway/` renders `wrangler.toml` from repository variables (the file names one
environment and stays uncommitted), deploys the Worker with a pinned `wrangler`, then posts a
batch with no events to the `telemetry/endpoint` `project.godot` names. A `200` is the only
answer that proves the route, the gateway secret, the function's boot path and the ingest
path together — none of which the database's own health checks can see. It never writes the
Worker's two secrets, which are set once and rotated as a pair (`OPS_RUNBOOK.md` §3c); both
deploy workflows skip loudly on a repository that has not been given the credentials.

`workers_dev` is rendered from `GATEWAY_WORKERS_DEV`, with an optional `routes` entry from
`GATEWAY_ROUTE_PATTERN` + `GATEWAY_ZONE_NAME`. It defaults to `true` because the shipped client
posts to the `*.workers.dev` hostname — which sits outside the zone's WAF, rate-limit and Access
rules, so anything guarding the custom route does not guard that one. Set a route first, repoint
`project.godot`'s `[telemetry] endpoint` at it, then turn `workers_dev` off; the workflow refuses
`false` without a route, because that Worker would answer on no hostname at all.

The offline suites above run with a fake DB and no network. `.github/workflows/server_e2e.yml`
is the one job that boots the real stack (`supabase start` + `supabase functions serve`) and
POSTs a batch through the deployed function into a real Postgres, proving the migrations, the
`ingest_telemetry_batch` RPC, the local secrets wiring and gzip decompression all work
together. It is path-filtered on `Server/**` so it never slows a gameplay or UI pull request,
and it is not a required check.

The Edge function no longer writes tables one at a time: it hands the whole batch to
`public.ingest_telemetry_batch` (migration `009`), which writes the sections inside **one
transaction** — so a batch commits or rolls back as a unit, instead of leaving the first
few tables written when a later write fails. Each half of a record (a run's start vs its
end, a turn's start vs its end) is **write-once**: a server-side seal (`start_received_at`
/ `end_received_at`) is set the first time that half lands, and a replayed or hostile
second copy is ignored rather than overwriting it. The function runs `security invoker`
and EXECUTE is revoked from `public` / `anon` / `authenticated` (like `008`), because an
anon-key holder reaching `/rest/v1/rpc` directly would skip the Edge function's body cap,
its event cap and every `rows.ts` bound. `018` states the matching **positive** half of
that pair: because the RPC is `security invoker`, `service_role` must actually hold
INSERT/UPDATE on the four tables `001` created (and SELECT on the views), or every batch
fails `42501 permission denied for table balance_versions` — which the Edge function turns
into a generic `500` that `Managers/TelemetryUploader.gd` reads as transient and retries
forever. That is a failure no diff shows and no other gate catches, so `018` grants the
privileges explicitly rather than leaning on a platform default it does not set.

Point the client at it by setting the project settings `telemetry/endpoint` and
`telemetry/anon_key` (the `[telemetry]` section of `project.godot`) - the value is the
project's **publishable** key, which is public and safe to commit (`.gitleaks.toml` records
why the secret scan allows that one prefix and nothing else). With an
endpoint set, runs spool into `user://telemetry/outbox/` via
`Core/Telemetry/HttpBatchSink.gd` and `Managers/TelemetryUploader.gd` drains
them in background batches; with no endpoint the game stays entirely local.
Connect Metabase / Grafana / Supabase Studio straight to the views above — with the
service role or a dedicated role, because `008` revokes SELECT on the views from the
`anon` / `authenticated` API roles and makes them run with the caller's privileges.

## Testing the ingest

The function is four modules, and that split is what makes it testable:

| file | what it owns | verified by |
| --- | --- | --- |
| `functions/telemetry-ingest/rows.ts` | the event → database row shapes, the input bounds (id caps, JSONB size cap, uuid check), the unix → ISO timestamp coercion, and the per-batch drop counters a schema drift shows up in | `node --test` (46 tests) |
| `functions/telemetry-ingest/handler.ts` | the status codes, the body cap, the envelope validation, the rate-limit and gateway-secret checks, the trusted-client-IP and correlation-id handling it logs, the `duration_ms` on its completion line, and the single `ingest_telemetry_batch` RPC the whole batch is handed to | `node --test` (39 tests) |
| `functions/telemetry-ingest/rate_limit.ts` | the per-IP window and the global circuit breaker: how a client address is hashed (and trusted from the gateway's stamp), how a request is counted, the rotating gateway secret, the global-bucket sharding, and the `429` it answers with | `node --test` (19 tests) |
| `functions/telemetry-ingest/index.ts` | the Deno entrypoint: the pinned `esm.sh` import, the `Deno.serve` call and the log sink | `deno check --frozen-lockfile` (against `deno.lock`) |
| `gateway/worker.ts` | the edge proxy in front of Supabase: the per-IP edge limit (native Rate Limiting binding, KV fallback), the streamed size guard, the JSON content-type guard, the bounded upstream wait, the correlation id, the `duration_ms` on its forward line, and the `X-Gateway-Secret` + `X-Client-IP` it stamps | `node --test` (30 tests) |
| `gateway/parity.test.ts` | the contract the two layers must *agree* on, driven through the real gateway into the real handler: the body cap, the client-version token, the correlation id, the `405 POST only` both deploy probes key on, and the `X-Client-IP` → salted-hash handoff a rate-limit bucket depends on | `node --test` (6 tests) |

```powershell
node --test "Server/supabase/functions/telemetry-ingest/*.test.ts"   # behaviour
node --test "Server/gateway/*.test.ts"                              # edge gateway
# types, against the committed lockfile (--frozen-lockfile fails a stale lock):
deno check --lock=Server/supabase/functions/telemetry-ingest/deno.lock `
  --frozen-lockfile Server/supabase/functions/telemetry-ingest/index.ts `
  Server/gateway/worker.ts
```

`handler.ts` takes its environment through a three-method seam (`getEnv`, `createDb`, and an
optional `log`), so the suite drives the real `Request`/`Response` path against a stateful
in-memory database that reproduces `ON CONFLICT DO NOTHING`, the write-once seal each half
obeys, the foreign keys Postgres enforces and a transaction rollback. That is what lets it
assert the rules this pipeline exists to protect:

- The whole batch is a single `ingest_telemetry_batch` RPC, so the seven writes and the
  write-once rule execute in one transaction: a failure rolls every one of them back, and a
  replayed run or turn keeps the values that landed first.
- A run's events are POSTed in batches of at most `MAX_EVENTS` (500), so one batch can
  carry only the `run_started` part of a run while a later one carries only its
  `run_ended` part. Each part writes only the columns it owns, so neither can blank the
  other, and each half is sealed the first time it lands. (Before this, a full-row upsert
  from an end-only batch blanked the run's `balance_hash`, `run_seed`, `flags` and
  `player_anon_id`, detaching it from its balance patch, while a start-only batch recorded
  a battle that was still being played as `victory = false` — the flag `v_flag_cohorts`
  and `v_run_overview` use to tell a finished run from an abandoned one.)
- A run whose `run_ended` part *never* arrived (a crash, or an end batch still in the
  outbox) keeps `victory = null`, which is neither a win nor a loss: `v_win_loss_presence`
  and `v_run_overview` exclude it (`026`), so a crash rate cannot read as a losing streak.
- A batch that carries only turns or decisions — a run longer than 500 events, or a file
  whose first line was truncated and skipped — inserts a bare `{ run_id }` parent first,
  so `telemetry_turns.run_id` and `telemetry_decisions.run_id` resolve. Without it the
  write fails its foreign key, and a 500 is *transient* to the client, so that file would
  retry forever and starve every run queued behind it. A start part arriving later updates
  the row's own columns, so a healing batch still fills the metadata in.
- The endpoint is reachable by anyone holding the client's public anon key, so untrusted
  input is bounded before it reaches a column: a body past `MAX_BODY_BYTES` (1 MiB) is
  refused *before* it is parsed, id-like strings are capped, a JSONB field that serialises
  past `MAX_JSON_CHARS` is dropped, and an event whose `run_id` / `event_id` is not a uuid
  is skipped at the door (Postgres answers `22P02`, which reaches the client as a retryable
  500). A database error is answered with a generic `500` while the real message is logged
  server-side, so a schema or constraint name is never reflected back to a key holder.

All of those commands are gates: `Tools/preflight.ps1` runs them locally (they need `node`
and `deno`, and the script prints the Deno install command when it is missing), and the CI
`validate` job runs them on every pull request with a pinned `actions/setup-node` and a
checksum-verified Deno download.

### Abuse limits

The client ships the public anon key, so the endpoint is reachable by anyone and has to
defend itself. What the function already enforces:

| limit | value | where |
| --- | --- | --- |
| events per POST | `MAX_EVENTS` (500) | `handler.ts` |
| content type | `application/json` only (a charset parameter is fine); anything else is `415` before the body is read | `gateway/worker.ts` |
| request body | `MAX_BODY_BYTES` (1 MiB), counted **as the stream is read**, so a chunked body with no `Content-Length` is refused without being buffered | `handler.ts`, `gateway/worker.ts` |
| upstream wait | `UPSTREAM_TIMEOUT_MS` (25s), then a `502` the client retries | `gateway/worker.ts` |
| id-like string length | `MAX_ID_LENGTH` (128) | `rows.ts` |
| one JSONB field | `MAX_JSON_CHARS` (64 KiB), dropped if larger | `rows.ts` |
| id shape | `run_id` / `event_id` must be a uuid, else the event is skipped | `rows.ts` |

**Rate limiting** is the one limit a single request cannot express, so it is **three
layers**, each catching what the one above it lets through:

| layer | what it does | where | configured by |
| --- | --- | --- | --- |
| edge gateway | an approximate per-IP fixed window (Cloudflare's native Rate Limiting binding, or KV as a fallback), a JSON content-type guard, a streamed size guard, a bounded upstream wait, and the `X-Gateway-Secret` + `X-Client-IP` + `X-Request-Id` stamps; refuses the bulk of a flood before a Supabase invocation is spent, and fails **open** if its counter blips | `gateway/worker.ts` (Cloudflare Worker) | `wrangler.toml` (`[[ratelimits]]`, or `[[kv_namespaces]]` as a fallback), `EDGE_*` vars |
| function | a per-IP window **and** a global circuit breaker, checked before the ingest RPC; accepts either the current or the previous `INGEST_GATEWAY_SECRET` so it can be rotated without downtime | `rate_limit.ts` + migration `017` | `RATE_LIMIT_*` vars, `INGEST_GATEWAY_SECRET`, `INGEST_GATEWAY_SECRET_PREVIOUS` |
| database | the atomic fixed-window counter `check_ingest_rate_limits`, which decides both windows in one transaction so two concurrent requests cannot both read "under the limit"; it counts and decides and nothing else — expired buckets are the hourly retention sweep's job (`021`), not a sampled `DELETE` on the request path | `017_combined_rate_limit.sql`, `021_rate_limit_cleanup_off_the_hot_path.sql` | the limits the function passes per call |

The edge layer prefers Cloudflare's native Rate Limiting binding (`[[ratelimits]]`) and falls
back to a KV namespace when one is not bound: KV allows roughly one write per second per key,
so a flood can make its `put` throw and the edge counter then fails open, whereas the native
binding is atomic and has no per-key write limit. Either way the edge is an approximate outer
filter and the two layers below it are authoritative.

Because Cloudflare rewrites `cf-connecting-ip` on a Worker's subrequest, the gateway cannot
pass the original address through that header. It re-stamps the address it saw as
`X-Client-IP`, and the function trusts that header **only** when the request also carried the
gateway secret (so it provably came through the gateway) - on a direct hit the header is
client-supplied and ignored, or a caller could pick its own rate-limit bucket.

Set the secrets before the endpoint takes real traffic:

```powershell
# A random salt is what turns the limiter on; without it the limiter stays off, because a
# hash of an address salted with a guessable constant is a privacy leak, not a defence.
supabase secrets set RATE_LIMIT_SALT="<random 32+ bytes>"
# The shared secret the edge gateway stamps and the function checks; both must match.
supabase secrets set INGEST_GATEWAY_SECRET="<random 32+ bytes>"
```

Rotating `INGEST_GATEWAY_SECRET` is a two-sided change, so it needs a grace value to stay
zero-downtime: set the new value as `INGEST_GATEWAY_SECRET`, move the old one to
`INGEST_GATEWAY_SECRET_PREVIOUS`, redeploy both the gateway and the function (in either
order — the function accepts both while the previous value is set), then clear the previous
one. Clearing the current value while leaving the previous one set is a half-finished rotation:
the function serves traffic and logs
`{"stage":"rate_limit","scope":"gateway","outcome":"misconfigured","reason":"previous_without_current"}`
rather than pretend the gateway is still enforced. `RATE_LIMIT_SALT` rotates the same way but
has no previous-secret counterpart: it only resets every client's window, which is harmless. The
step-by-step is in `Server/OPS_RUNBOOK.md` §3c.

The defaults (`RATE_LIMIT_WINDOW_SECONDS` 60, `RATE_LIMIT_MAX_REQUESTS` 30,
`RATE_LIMIT_MAX_EVENTS` 6000, and the looser `RATE_LIMIT_GLOBAL_*` circuit breaker) let a
legitimate player sync a backlog of offline runs while stopping a script. A throttled
request is answered `429` with a `Retry-After`, which `Managers/TelemetryUploader.gd`
honours, so the client backs off exactly as told instead of hammering the endpoint. Because
the salt is what enables the limiter, a deployment that forgets it logs
`{"stage":"rate_limit","outcome":"misconfigured"}` and passes traffic through unchanged -
so check the function logs right after enabling it.

`RATE_LIMIT_GLOBAL_SHARDS` (default `1`) spreads the global circuit breaker across that many
counter buckets (`global`, `global:1` …), each capped at `ceil(max / N)`, so the total ceiling
is unchanged while the row contention on the single `global` key in `telemetry_rate_limits`
divides by N. One request still costs one counter round-trip; the cost of sharding is up to
about one shard of precision, because a shard is picked at random per request. The default of a
single shard keeps the exact key and behaviour this pipeline has always used, so raise it only
under a burst that gets past the edge and would otherwise serialise every ingest on one row.

Both counter columns are `int`, and the counter under a flood is the one thing that may exceed
one: `025` saturates each increment at the `int` ceiling, because an overflow was worse than a
wrong number - `rate_limit.ts` reads any RPC error as a transient database blip and fails
**open**, so a flood that overflowed the counter would have been a flood the limiter stopped
counting. A bucket pinned at the ceiling compares as "over every cap", which is the answer the
check wants anyway.

**Privacy:** the game never collects an IP address, and no counter keeps one — the function
salts and hashes the address into a bucket key (`hashedClientKey`), and the gateway keys its
counter by `rl:<sha-256 of the address + RATE_LIMIT_SALT>` (plus the window index for the KV
fallback), so the counter table, the native limiter, the KV namespace and every log line hold
only a hash. Set `RATE_LIMIT_SALT` on both (the same value is fine): it is what switches the
limiter on in each layer, and on the gateway it is also what makes the key one-way. A
deployment that omits it does **not** fall back to a bare SHA-256 of an address — the edge
counter is skipped and the gateway logs `misconfigured`, the same line the function logs,
which leaves the volume filtering to the layers below.

Both the gateway and the secret are optional: with no gateway, requests reach the function
directly and the function/database layers still enforce every limit. With a gateway, a
request aimed straight at the `*.supabase.co` URL cannot present the secret and is refused
`403`, so the edge limit cannot be sidestepped. The gateway rebuilds that header from its own
configuration and drops the caller's `Host` on the way through, so neither a spoofed
`X-Gateway-Secret` nor the gateway's own hostname reaches the function.

Also worth an alert: a spike in `429` responses, a spike in `was_debug_tainted` runs,
unknown `game_version` / `balance_hash` values (a tampered or stale build), the
`misconfigured` log line above, `ingest failed` log lines (the one place a real error is
visible), and a `stored` line carrying any `dropped_schema` / `dropped_run_id` /
`dropped_event_id` / `dropped_unknown_type` field — a client whose events the server cannot
use, which otherwise reads as a perfectly healthy `200 OK`.

Latency is on the same lines: the gateway's `forward` line carries `status` and
`duration_ms`, and the function's `stored` line carries `duration_ms`. A p95 that climbs
toward the client's own `REQUEST_TIMEOUT` (20s) or the gateway's `UPSTREAM_TIMEOUT_MS`
(25s) is the earliest sign of an ingest slowdown — before any request starts timing out.

Those are the signals the *schema* cannot see. The ones it can are answered by
`public.check_telemetry_health()` (`015`) — see **Health checks** under "Retention and
operations" below.

## Retention and operations

The store grows forever unless something bounds it, so `011_telemetry_retention.sql` adds
`public.prune_telemetry_data(...)`: one call that (1) drops developer builds, tester-tainted
runs and orphan skeletons older than 14 days, (2) blanks the verbose JSONB context on runs
older than 60 days while keeping every promoted scalar column, and (3) deletes whole runs
past 180 days. Every delete is bounded by a batch limit, and a `p_dry_run` call reports the
same counts without touching anything, so a scheduler can log one line and commit the next.

`013_schedule_telemetry_retention.sql` creates that job for you, so a fresh deploy is bounded
without a manual step — but only where `pg_cron` is enabled (**Dashboard → Database →
Extensions → pg_cron**); on a plain PostgreSQL, or before the extension is turned on, the
migration is a deliberate no-op. `016_retention_scaling.sql` then moves it to an **hourly**
interval, because one call a day retires at most `p_batch_limit` rows and a run's 30-40 decisions
outrun that: the hourly schedule raises the daily ceiling 24-fold without raising the per-call
bound the WAL safety rests on. Because a migration applies once, enabling `pg_cron` *after* `013`
has run does not re-apply it — `028_ensure_telemetry_retention_is_scheduled.sql` exists for exactly
that case, so the next deploy re-establishes the hourly job and the health poll goes quiet on its
own. That migration schedules by name and never touches `cron.job` directly, because pg_cron grants
`select` on that table and nothing else — a deploy role that is not the job's owner gets
`permission denied for table job` (42501) from a `delete`, which is how `013`/`016`'s clearing step
would fail on a project whose extension was enabled late. If the deploy role turns out to lack
`insert` too, `028` prints that in its notice instead of failing the chain, and the job is created
once from the Dashboard's **Integrations → Cron** page (hourly, running
`select public.prune_telemetry_data()`), or in the SQL editor with the same statement:

```sql
select cron.schedule('telemetry-retention', '0 * * * *',
                     $$select public.prune_telemetry_data()$$);
```

`012_ops_views.sql` adds the four views that make the store's health legible -
`v_ops_ingest_daily`, `v_ops_versions`, `v_ops_storage_footprint` and
`v_ops_rate_limit_pressure` - and `Server/OPS_RUNBOOK.md` is the deploy checklist, the
retention policy and the incident playbooks (flood, quota, secret rotation, bad build) that
read them.

`021_rate_limit_cleanup_off_the_hot_path.sql` finishes the same job for the rate-limit counter.
`010` and `017` both sampled `random() < 0.01` inside `check_ingest_rate_limits` and deleted
expired buckets from there, so roughly one ingest request in a hundred paid for the entire
expired-bucket backlog - on the request path, and worst exactly when a backlog exists. `021`
removes the branch (the counter is now only the two fixed-window upserts it was designed to be)
and hands cleanup to this hourly sweep alone, on a two-hour window rather than `011`'s day.

`014_purge_player_data.sql` is the other half of the store's lifecycle. `011` bounds it by
*age*, which can never answer "whose is this?", so `014` adds
`public.purge_player_data(player_anon_id, dry_run)` for the player who asks to be forgotten: it
deletes that player's runs and - through `on delete cascade` - their turns and decisions, and
nothing else. A balance fingerprint is a hash of the shipped JSON and names nobody, and a
rate-limit bucket holds only a salted hash of an address the game never collects, so neither is
touched. `Server/OPS_RUNBOOK.md` §3e is the step-by-step.

The store's size is bounded by those retention windows, so it reaches a steady state rather than
growing without limit: measured on a 90-day store at 200 runs/day (18,000 runs, 540,000 turns,
540,000 decisions, 510 MB) every `v_ops_*` view answers in 1-20 ms and the slowest balance view in
~213 ms. That is why the three big tables are deliberately **not** partitioned by `received_at` -
a partition key has to appear in every unique index, which would force
`on conflict (run_id, received_at)` and silently break the write-once seal, because `received_at`
is a server stamp that differs on a replay. The full reasoning, the numbers and the trigger to
revisit are in `.agents/adr/0006-no-partitioning-of-the-telemetry-tables.md`; `Server/OPS_RUNBOOK.md`
§5 is the operational half.

### Health checks

`015_ops_health_check.sql` is the other half of `012`: the views answer the operational
questions, and `public.check_telemetry_health(...)` says whether any of the answers is bad. It
returns one row per check — `check_name`, `severity` (`ok` / `warning` / `critical`), `observed`,
`threshold`, `advice` — whether or not it fires, so a quiet report is visible too: a check that
only speaks when it is angry cannot be told apart from one that stopped running.

| check | severity | fires when |
| --- | --- | --- |
| `ingest_stalled` | critical | no run in the window on a store that has ever received one — the pipeline broke, not "nobody played", and it stays critical for as long as the outage lasts (`023`). `p_expect_traffic => false` says this deployment is pre-launch, so the check reports `ok` while still naming the last arrival; every other verdict keeps its severity (`029`) |
| `retention_scheduled` | critical | `pg_cron` is installed and there is no `telemetry-retention` job, so the store is unbounded |
| `retention_ran` | critical | the most recent `telemetry-retention` run **failed** — the store grows while every other check stays green (`016`) |
| `clock_skew` | warning | a run's client clock is more than a day off the server's |
| `debug_share` | warning | more than 25% of the window's runs are a developer build or tester-tainted |
| `storage_growth` | warning | the telemetry relations hold more than 2 GiB |
| `storage_growth` | critical | they hold more than 6 GiB — the plan quota is close, and past it every insert fails while the client keeps retrying (`019`) |
| `retention_backlog` | warning | more than 25 000 rows on runs past the raw-context window still carry their verbose JSONB — the hourly sweep is **succeeding but falling behind**, which `retention_ran` cannot see (`020`) |
| `rate_limit_pressure` | warning | one of four throttling states, the shared breaker judged **first**: the breaker at its `p_rate_limit_global_requests` cap, the breaker at its `p_rate_limit_global_events` cap (800 full batches, well under 2000 requests), a per-IP bucket at its request cap, or a per-IP bucket at its event cap — a dip `ingest_stalled` (which looks for zero) cannot see (`020`, `023`, `025`) |

`Server/check_health.sql` polls it and **exits non-zero on a critical finding**, which is what
makes it usable from cron, CI or a monitor: the alert keys on the process status rather than on
parsing text. The thresholds are parameters with defaults, exactly like
`prune_telemetry_data`'s windows, so an operator can tighten one call without a migration. See
`Server/OPS_RUNBOOK.md` §4.

`.github/workflows/health_check.yml` is that cron, so nobody has to remember it: it runs the
same file hourly against the project and goes red on a critical finding, which is the alert.
It reads one secret, `SUPABASE_DB_URL` - the **Session pooler** connection string from the
project's Connect panel - and prints a notice instead of failing where it is not set.

A quiet store has two different meanings and the workflow separates them, because a monitor that
cries wolf before launch is muted by launch:

- **`EXPECT_LIVE_TRAFFIC`** (a **variable** on the `monitoring` environment; unset = `true`) is
  passed to `check_health.sql` as `-v expect_traffic`. `false` records that no players are
  expected yet, so `ingest_stalled` reports `ok` instead of going red on every quiet day (`029`);
  anything but `true`/`false` fails the step by name rather than surfacing as a PostgreSQL cast
  error. Leave it unset the day the game ships and the window becomes a traffic SLA again, with
  no migration, no redeploy and no edit here.
- **`Probe the ingest path`** proves the pipeline itself, every hour, with an empty batch: a
  `POST {}` at the endpoint `project.godot` ships travels Worker → Edge Function → database and
  must answer `200` *and* a `stored` object, writing nothing. It is the probe
  `deploy_gateway.yml` runs on a merge, on a schedule instead - so a pipeline that broke after
  the last deploy is caught inside the hour on a project with no players at all, which is the
  coverage turning the expectation off would otherwise cost.

## Testing the migrations

The views are the other half of the report, and they used to be the half nobody ran.
`tests/migrations_test.sql` applies `001`–`027` in order and then asserts what each view
answers, using the fixtures `Tools/analyze_telemetry_test.py` already covers: the
lopsided-stratum lift (0.125, not 0.25), a decision with no board snapshot (bucketed
`desperate`, never `winning`), the abandoned run that must not count as a loss, the run
whose `run_ended` never arrived (`026`: no row, and no move in the baseline), the
`sub_prompts` a target-picking skill wrote into `offered_options`, and the
server-set `received_at` that `007` adds — on all three tables, with the index the
retention sweep needs, and left untouched by an upsert that names other columns.
`009` is asserted the same way, because its two promises are invisible in a diff: a
replayed run or turn keeps the values that landed first (the write-once seals), and a
batch whose second write fails — or whose turn points at a missing run — rolls the whole
call back so nothing partial is ever committed. It also pins that the function runs
`security invoker` and that `PUBLIC` cannot execute it.
`010`/`017` are asserted the same way: the counter table is `UNLOGGED` with RLS on, the
combined function runs `security invoker` with no `PUBLIC` grant (and 010's single-bucket
name is gone), and the counter really counts — a first request under the limit is allowed
and reports its budget, a request over the per-IP cap and a batch over the event cap are
refused with scope `ip`, a request over the global cap with scope `global`, a limit of `0`
means "not enforced", an empty per-IP key is bounded by the breaker alone, and a window that
has already closed resets instead of blocking forever. It also pins the ordering 017 exists
for: a request already over its per-IP cap never advances the global breaker.
`021` is asserted against the function's own source and from the outside, because the thing it
removes is a 1%-sampled `DELETE` that no fixture can reliably trigger: the counter's body must
contain no delete of `telemetry_rate_limits` at all (a re-added branch fails the test instead of
passing one run in seven), an expired bucket a request drives past fifty times is still there
afterwards, the counter still refuses past its cap, and the hourly sweep still clears expired
buckets — including one only six hours old, which is what proves 021 tightened the sweep's
window from a day to the two hours the request path no longer spends.
`013` is asserted conditionally in the same spirit: the `telemetry-retention` job and its
schedule are checked wherever `pg_cron` is installed, and the section reports that it has
nothing to check on a plain PostgreSQL instead of passing as though it had.
`014` is asserted by *executing* it, because that is the only way to see a cascade: the erase
really removes the player's runs **and** their turns and decisions, the other player's rows are
untouched to the row, a dry run and a refused null change nothing, and a second call is a no-op.
`015` is asserted by making each check fire on a crafted window and then silencing it through its
own threshold, so the thresholds are proven live rather than decorative.
`020` is asserted the same way, for the two failures that read as healthy to every check above:
an old run still carrying its verbose JSONB is a backlog only once the row limit is lowered past
it (and not at all while it sits inside the raw-context window, or when that tier is off), and a
per-IP bucket at its cap is a warning that the cap parameter silences — while the shared
`global` breaker is reported but never counted as a throttled client.
`018` is asserted by reading the ACL the failure hid behind: wherever `service_role` exists it
must hold INSERT and UPDATE on the four tables `001` created (the privileges a `security
invoker` ingest needs), the four tables must keep RLS on, and on a plain PostgreSQL — which has
no `service_role` — the section says it skipped rather than passing as though it had checked.
`024` is asserted in both halves a privilege role has: the ACL it should carry (SELECT on the
five tables the views read and on every `v_*` view, no write and no unexpected SELECT anywhere
in `public`, no EXECUTE on any routine the chain defines, no membership, `noinherit`, the cap,
the settings and the pinned `search_path`), and the behaviour behind it (every base table
answers a positive count from the role's own seat with a row seeded in each, every `v_*` view
executes, and a write is refused with `42501`).
Everything runs in one transaction that is rolled back, so the database is left as the
migrations made it.

It found the reason it was worth writing the first time it ran: `004` adds
`balance_hash` as the *second* column of `v_flag_cohorts`, and `create or replace view`
may only *append* columns —

```
ERROR:  cannot change name of view column "runs_on" to "balance_hash"
```

— so `supabase db push` stopped at `004`, on every fresh database, before `005` or `006`
ever ran. Reading the migrations would not have surfaced it. `004` now drops and
re-creates the view, which is the supported way to change its shape.

```powershell
# the CI `validate` job runs exactly this, against the runner's own PostgreSQL
psql -v ON_ERROR_STOP=1 -d postgres -c 'drop database if exists telemetry_test with (force)'
psql -v ON_ERROR_STOP=1 -d postgres -c 'create database telemetry_test'
for f in Server/supabase/migrations/*.sql; do
  psql -v ON_ERROR_STOP=1 -d telemetry_test -q -f "$f"
done
psql -v ON_ERROR_STOP=1 -d telemetry_test -f Server/supabase/tests/migrations_test.sql
```

`Tools/preflight.ps1` runs the same gate whenever `psql` is on `PATH` (connection details
come from libpq's own `PGHOST` / `PGUSER` / `PGPASSWORD`) and otherwise prints a
`SKIPPED` line, so the gate is never silently green. A local server also needs
PostgreSQL 13 or newer, because the scratch database is dropped `with (force)` and
`gen_random_uuid()` is core from 13 on.

## Privacy

- Collection is **opt-in only**. Every launch shows
  `Scenes/HUD/TelemetryConsentPopup.gd` before the first battle; nothing is
  recorded — no run id, no player id, no file, no request — until the player
  presses **Allow**. "Play Again" (a scene reload in the same launch) is not asked
  again.
- The answer is recorded in `user://telemetry_consent.json` and re-read when a
  battle starts, so the answer given this launch is the one that applies.
  `TelemetryConsent.CONSENT_VERSION` marks which disclosure wording the stored
  answer belongs to.
- The only identifier is a random local UUID in `user://telemetry/player_id.txt`.
  No name, email, account, IP address or device identifier is ever collected.
- That identifier can be erased on request: `public.purge_player_data(player_anon_id, dry_run)`
  (migration `014`) deletes one player's runs and — through `on delete cascade` — their turns
  and decisions, and nothing else. It is not reachable with the shipped anon key (`014` revokes
  EXECUTE from the API roles), and `Server/OPS_RUNBOOK.md` §3e is the step-by-step.
- Headless runs never collect, and any run touched by the tester debug tools is
  flagged `was_debug_tainted` and excluded from every balance view by default.
- A run the player restarts or quits mid-battle is closed as `abandoned` and
  reported separately, so quitting does not look like a loss.

## Event schema (v1)

`Core/Telemetry/TelemetrySchema.gd` is the single source of truth for the shape.
Every event carries: `type`, `schema_version`, `event_id`, `run_id`,
`player_anon_id`, `balance_hash`, `t`.

| type           | carries                                                                    |
| -------------- | -------------------------------------------------------------------------- |
| `run_started`  | game/balance version, **run seed**, player run number, ally lineup, decklist, config |
| `wave_started` | wave index, enemy and ally snapshots                                       |
| `turn_started` | dice, intents, hand, board, battlefield metrics, **active enemy ids**       |
| `decision`     | decision type, thinking time, before-context, **offered** (playable skills,
|                | in-hand card keys, ready Ultimates, legal merges, active enemies), **chosen**, outcome |
| `turn_ended`   | unused actions/merges, board, the turn's strategy (skills / Ultimates used,
|                | merges, converts) and **enemy damage rows tagged with the enemy + skill**, plus
|                | directional totals (`ally_hp_lost` / `enemy_hp_lost`)                       |
| `run_ended`    | victory, `abandoned`, end reason, final wave, survivors, `was_debug_tainted`,
|                | **`killed_by`** and every ally death with its cause                         |

Ids are always stable (`unit_id` / `skill_id`), never display names, so renaming
or localising content cannot break a historical metric. `balance_hash` is a
SHA-256 of the five JSON data files, so metrics split per balance patch with no
manual version bump.

