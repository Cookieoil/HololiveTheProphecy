# Ops runbook — telemetry

The metric server's health, in the order a maintainer needs it: verify a deploy, know what
retention does, then act on the four things that actually go wrong. Every query reads a
`v_ops_*` view (migration `012`) with the **service role** — the views revoke SELECT from the
API roles on purpose (`008`/`012`), so a dashboard or `psql` needs the service role (or a
dedicated role), never the shipped anon key.

For a reader that only reads, connect as `analytics_reader` (`024`) instead: SELECT on every
`v_*` view and on the tables behind them, no write privilege anywhere, a read-only transaction
default with a 120 s statement timeout, and a 20-connection cap. It is `nologin` until an
operator sets a password out of band, and `psql` is the route that keeps the secret out of every
log: `\password` hashes it client-side, so neither the shell history nor the server log ever sees
the cleartext.

    psql "host=<direct host> dbname=postgres user=postgres"
    \password analytics_reader
    alter role analytics_reader login;

`\password` and `alter role ... login` both need ADMIN OPTION on the role - `\password` issues
an `ALTER ROLE` too - and `024`'s header states what to do when `postgres` holds none of it. The
Dashboard SQL editor keeps every statement in a query history, so a `password '...'` typed there
is a secret written down - and a `log_statement` of `ddl` copies it into the server log as well.

The repository never holds that password. Ingest, purge and the health verdicts stay service-role
only. Supabase's daily backups deliberately omit custom-role passwords, so set it again after a
restore - and treat a `pg_dumpall` file as a secret in the other direction, because that tool does
carry the password verifier.

`noinherit` (`024`) makes a membership granted later inherit nothing, and the gate asserts the role
holds no membership at all - but nothing a migration writes can stop what PostgreSQL grants to
`PUBLIC`, which every role holds by definition. On a project where the `pg_net` extension is
enabled, any role that can connect - this one included - can read `net.http_request_queue` (queued
request headers, which carry API keys) and queue HTTP requests of its own, and Supabase's guidance
is that those `PUBLIC` grants cannot be revoked without breaking platform services. This project
does not use `pg_net`; if that ever changes, treat every `LOGIN` role it issues as carrying that
exposure. Scope is the other limit to know: an invoker view resolves rows with the caller's
privileges, so this role reads the base tables directly too - every run, developer builds
included, not only what the views show.

The username depends on the route: a direct connection takes the bare `analytics_reader`, while
the shared pooler (Supavisor, the IPv4 address most networks reach) needs
`analytics_reader.<project-ref>` and answers `Tenant or user not found` to the bare name. Pick
the pooler mode for what the client needs: transaction mode (port 6543) drops session state
between transactions and does not support prepared statements - turn them off in the client
(`psql` is fine; for a JDBC driver, Metabase's among them, `prepareThreshold=0`) - while session
mode (port 5432) keeps both and holds one backend for the whole session. The 20-connection cap
counts server backends, and the pooler keeps one pool per user / database / mode it opens, so two
modes in use can press on the same 20 slots: raise the cap in `024` and in its test together if a
reader needs more. A role setting applies when a backend opens, so a pooled connection made
before a change keeps the old value until it is recycled. Percent-encode a password's special
characters before it goes into a connection URI.

## 1. After a deploy

| check | how | expected |
| --- | --- | --- |
| the migrations applied | `supabase db push`, then `supabase migration list --remote` | every local migration has a remote timestamp and no row is remote-only. `Server/supabase/tests/migrations_test.sql` asserts the same chain on a **scratch** database (CI and `Tools/preflight.ps1`), never against the project: it truncates every live table inside its transaction |
| the function is live | `select count(*) from v_ops_ingest_daily;` | rows, not an error |
| the edge limiter is on | look for `{"stage":"rate_limit","outcome":"misconfigured"}` in the function logs | absent — if present, `RATE_LIMIT_SALT` is unset and the limiter is **off** |
| the edge counter is running | look for `{"stage":"edge_rate_limit","outcome":"misconfigured"}` in the Worker logs | absent — if present, `RATE_LIMIT_SALT` is unset, or no `[[ratelimits]]` / KV binding is configured, and the edge counter is **off** (the function and database layers still enforce every limit) |
| the gateway secret is wired | the `Assert a direct hit is refused` step in `.github/workflows/deploy_gateway_environment.yml`, or `curl` the `*.supabase.co` URL directly with the publishable key | `403 gateway required`, the function's own refusal body (only the gateway sends `X-Gateway-Secret`); a `200` fails the gateway deploy, because it means the secret is blank on both sides and the gateway is bypassable, and so does a `403` whose body is not `gateway required` (a WAF or another middlebox answered) and any other `4xx` (a `401` is the key, a `404` the URL, and the gateway probe above got `200` from the same function when it ran). Only `000`/`429`/`5xx` warn, because those are the codes a blip answers with and the secret stays unproven |
| retention is scheduled | `select * from cron.job where jobname = 'telemetry-retention';` | one row, `schedule = '0 * * * *'`. Migration `013` creates it and `016` sets it to hourly, but only where `pg_cron` is enabled (**Dashboard → Database → Extensions**) — enabling the extension afterwards is healed by `028`, which schedules the job by name on the next deploy (it never deletes from `cron.job`, which pg_cron grants `select` only). Where the deploy role cannot insert either, `028`'s notice says so and the job is created once from **Integrations → Cron**, hourly, running `select public.prune_telemetry_data()` |
| the prune is succeeding | `select status, start_time from cron.job_run_details order by start_time desc limit 5;` | the recent rows are `succeeded`. A `failed` row is the store growing while every other check stays green — `check_telemetry_health()` reports it as `retention_ran` (`016`), and `cron.job_run_details.return_message` says why |
| the ingest is fast | the `duration_ms` on the gateway's `forward` line and the function's `stored` line in the logs | comfortably under the client's `REQUEST_TIMEOUT` (20s) and the gateway's `UPSTREAM_TIMEOUT_MS` (25s); a p95 that climbs is the earliest sign of a slowdown, before any request starts timing out. Past 25 s the Worker gives up and answers **`504`**, which is the line between "slow" and "wedged" |
| the deploy actually took | the `Probe the deployed endpoint` step in `.github/workflows/deploy_server_environment.yml` | `HTTP 405` from a **keyed** `GET`. The step sends the publishable key from `project.godot`, so the request passes Supabase's own `verify_jwt` gate and reaches `handler.ts`, which answers `405 POST only` - that is the answer that proves the deployed modules load. An unkeyed `GET` stops at the platform's `401` and only proves DNS, TLS and the route; a `401` *with* the key fails the run, because the client ships the same key. A 5xx is the deploy not taking, and the deploy job then rolls `telemetry-ingest` back to the previous commit's function tree automatically (§8) |
| the edge deploy actually took | the `Probe the deployed gateway` step in `.github/workflows/deploy_gateway_environment.yml` | `HTTP 200` to a `POST {}` at the `telemetry/endpoint` the client uses. The batch has no events, so the function writes nothing and answers `{"stored": {...}}`; the `200` therefore proves the Worker route, the forwarded `X-Gateway-Secret`, the function's boot path and the ingest path in one request. A `403` is a Worker with no (or a stale) `INGEST_GATEWAY_SECRET`; a `401` is a refused publishable key |
| a forward failed, and which way | `{"stage":"forward","outcome":"timeout"}` or `"error"` in the Worker logs | absent. `timeout` is the `504` above (the upstream never answered - retry, then look at latency); `error` is a `502` (the upstream could not be reached at all - check `SUPABASE_INGEST_URL`, DNS and the project's status). Both are retried by the client, so neither loses a run |

## 2. Retention policy

Migration `013` runs `public.prune_telemetry_data()` as the `telemetry-retention` cron job, and
`016` sets its interval to **hourly** — a single daily call retires at most `p_batch_limit` rows,
which a run's 30-40 decisions outrun, so the store would grow while every check stayed green.
Everything below is how to inspect, tune or hand-drive it. The function bounds the store on the
**server clock** (`received_at`), never the client's `t`:

| tier | default | what it removes | why |
| --- | --- | --- | --- |
| noise | 14 days | developer builds, tester-tainted runs, orphan skeletons | debris, not balance data |
| raw context | 60 days | `offered_options` / `immediate_outcome` (decisions) and `intents_json` / `hand_start_json` / `enemy_damage_json` (turns) | the bulk of the bytes; the promoted scalar columns stay, so the balance views keep answering |
| age | 180 days | whole runs, cascading to turns and decisions | a run older than a balance patch has answered its question |
| housekeeping | — | expired `telemetry_rate_limits` buckets (older than two hours), unreferenced `balance_versions` | throwaway state |

The **housekeeping** row is also why the ingest request path contains no `DELETE`: `021` removed
the counter's sampled 1% prune, so this hourly sweep is the only thing that clears buckets — and
only once they are two hours old, which is past any window the counter accepts (`RATE_LIMIT_WINDOW_SECONDS`
defaults to 60). A bucket is therefore always expired by the time it goes, and the table holds a
couple of hours of keys instead of a day of them. Never add the delete back to the counter: it
makes the one request that draws it pay for everyone else's backlog, at exactly the moment a
backlog exists.

A window of `0` turns that tier off. `chosen_payload` is deliberately **never** blanked:
`v_win_loss_presence` reads it.

**Always dry-run first** — it returns the exact counts the real call would act on and changes
nothing:

```sql
select public.prune_telemetry_data(p_dry_run => true);
```

Then commit, and re-check the footprint:

```sql
select public.prune_telemetry_data();
select * from v_ops_storage_footprint;
```

Tune with a smaller batch (a busy database) or a longer age (a longer history):

```sql
select public.prune_telemetry_data(p_batch_limit => 500, p_run_retention_days => 365);
```

A batch limit of `1000` bounds one call's WAL. If `expired_runs` stays high across days the
sweep is not keeping up — the window is too generous, or the schedule is missing.

## 3. Incident playbooks

### 3a. Flood / a spike in 429s

`select * from v_ops_rate_limit_pressure;` lists the buckets still inside their window, keyed
by a salted hash (never an address). Many buckets at once, or a few at the cap, is a script.
The breaker appears as one `global` row whose counts are **summed across its shards** whenever
`RATE_LIMIT_GLOBAL_SHARDS > 1` (022), so `global` near its cap is the whole endpoint throttling
everyone, not one address.

A Worker line with `{"stage":"edge_rate_limit","outcome":"fail_open"}` means the edge counter
itself is down (`reason: limiter_error` on the native binding, `kv_error` on the fallback) —
the function's per-IP window and the database breaker are still enforcing, so this is a
degradation to note, not a gap. A KV `kv_error` under a flood is the known limit of the
fallback counter (one write per second per key); binding Cloudflare's native Rate Limiting API
(`[[ratelimits]]`, plural — a singular `[[ratelimit]]` is ignored and deploys without the
binding) removes it.

1. Tighten the edge first (`wrangler.toml`): lower `EDGE_MAX_REQUESTS`, redeploy the worker.
2. Tighten the function: `supabase secrets set RATE_LIMIT_MAX_REQUESTS=10 RATE_LIMIT_MAX_EVENTS=2000`, then redeploy it.
3. Confirm the client honours it — `Managers/TelemetryUploader.gd` reads `Retry-After`, so a
   throttled player backs off instead of retrying early; a wave of `429`s with no backoff
   means the header is missing, not that the limit is wrong.

If the flood is instead *concurrency* — every ingest serialising on the single `global` row in
`telemetry_rate_limits` (see `v_ops_rate_limit_pressure` staying quiet while latency climbs) —
spread the breaker: `supabase secrets set RATE_LIMIT_GLOBAL_SHARDS=8`, then redeploy. Each shard
is capped at `ceil(max / 8)`, so the total ceiling is unchanged and only the row contention
divides; a request still costs one counter round-trip. Keep it at `1` unless you actually see
that contention, because a shard is picked at random per request and precision drops by up to
one shard.

### 3b. Quota / storage alert

`select * from v_ops_storage_footprint order by total_bytes desc;` shows the table, index and
TOAST bytes per relation. If `telemetry_decisions` (usually its TOAST) dominates:

1. `select public.prune_telemetry_data(p_dry_run => true);` to see what a normal sweep would take.
2. If that is not enough, shorten the raw-context window for one pass:
   `select public.prune_telemetry_data(p_raw_context_days => 14);`
3. `vacuum (verbose, analyze) telemetry_decisions;` lets the pages the delete freed be **reused** by
   later writes and refreshes the planner's statistics. It does **not** return the space to the OS:
   `pg_total_relation_size` — the number `v_ops_storage_footprint` reports and `storage_growth`
   thresholds — stays where it was, so a quota alert that keys on disk will not clear. To actually
   shrink the file, run `vacuum full telemetry_decisions;` (it takes an `access exclusive` lock, so
   pick a maintenance window) or `pg_repack` for the same result without the long lock. The ongoing
   answer is to let the scheduled prune keep the table bounded (§2) rather than reclaim after the
   fact.

### 3c. Rotate a secret (no downtime)

Two secrets are shared: `RATE_LIMIT_SALT` (function + gateway) and `INGEST_GATEWAY_SECRET`
(function + gateway). A rotation is a two-sided change — the gateway stamps what it is
configured with and the function checks the same string — so a half-rotation refuses real
traffic with `403`. `INGEST_GATEWAY_SECRET` has a grace value to make that window safe:

**`INGEST_GATEWAY_SECRET`** — use the previous-secret overlap, so the two sides can be
redeployed one at a time:

1. On Supabase, set the **new** secret and move the old one to the previous slot:
   `supabase secrets set INGEST_GATEWAY_SECRET="<new>" INGEST_GATEWAY_SECRET_PREVIOUS="<old>"`,
   then redeploy the function. It now accepts a request stamped with **either** value, so the
   gateway can still be running the old one.
2. Point the gateway at the new value (`wrangler secret put INGEST_GATEWAY_SECRET`) and
   redeploy the Worker. Traffic is accepted throughout — no `403` window.
3. Once the gateway has been on the new value for a deploy, clear the grace value:
   `supabase secrets unset INGEST_GATEWAY_SECRET_PREVIOUS` and redeploy the function.

Clearing `INGEST_GATEWAY_SECRET` while the grace value is still set is the half-finished version
of that rotation, and it looks finished from the outside: `gatewaySecretOk` answers true for an
empty expected secret, so nothing is refused — including a direct hit on the `*.supabase.co` URL
that skips the gateway. The function serves the traffic and logs
`{"stage":"rate_limit","scope":"gateway","outcome":"misconfigured","reason":"previous_without_current"}`
on every request until the two are reconciled: either set the current value again or clear the
grace value.

**`RATE_LIMIT_SALT`** — a one-sided change per layer (it only keys the counter), so set the
new value on both the function and the gateway; it starts a fresh window for every client (the
bucket keys change), which is expected and harmless.

Confirm either rotation with `select * from v_ops_rate_limit_pressure;` — buckets being written
again means both layers are counting.

### 3d. A bad or stale build

`select * from v_ops_versions order by last_seen_at desc;` is one row per
`(game_version, balance_hash)`. A hash that only ever arrives tainted, or a `game_version`
that stopped appearing days ago, is a tampered or stale client.

1. If one hash is poisoning the balance views, delete its runs:
   `delete from telemetry_runs where balance_hash = '<hash>';` (cascades).
2. If the version is simply old, leave it — `v_ops_versions.last_seen_at` is how you tell
   "nobody ships this any more" from "someone is on a build they should not be".

### 3e. Erase one player on request

A player who withdraws consent, or asks to be forgotten, is erased with
`public.purge_player_data(p_player_anon_id, p_dry_run)` (migration `014`): one player's runs,
and through `on delete cascade` their turns and decisions. Nothing else — a balance fingerprint
(`balance_versions`) is a SHA-256 of the shipped JSON files, identical for every player on that
patch, and a rate-limit bucket holds only a salted hash of an address the game never collects.

**Always dry-run first** — an erasure cannot be undone:

```sql
select public.purge_player_data('<uuid>', p_dry_run => true);
```

It reports `runs`, `turns` and `decisions`. Commit it by calling it again without the dry run:

```sql
select public.purge_player_data('<uuid>');
```

A second call is a no-op (it reports zeroes), so a retried request is safe. A null id is refused
rather than treated as "erase nothing" — a silent no-op on a legal request is the one outcome
worse than an error. A run whose `player_anon_id` is null (the ingest nulls a non-uuid) can never
be matched here; it ages out through §2 instead.

Only the service role can call it — `014` revokes EXECUTE from PUBLIC and the API roles — so an
anon-key holder reaching `/rest/v1/rpc` cannot erase anyone.

## 4. Alerting

Section 1's checks are what a human runs *after* a deploy; this is what tells them to. Migration
`015` adds `public.check_telemetry_health(...)`, which turns the `v_ops_*` numbers into verdicts
against named thresholds, and `Server/check_health.sql` polls it and **exits non-zero on a
critical finding** — so cron, CI or a monitor can key on the process status instead of parsing
text.

```powershell
psql -v ON_ERROR_STOP=1 -d "$DB" -f Server/check_health.sql
```

`.github/workflows/health_check.yml` runs exactly that hourly against the hosted project and
goes red on a critical finding, which is the alert - the run page carries the check lines. It
needs one secret, `SUPABASE_DB_URL`, in the **`monitoring` environment** (Settings -> Environments):
the **Session pooler** connection string from the project's Connect panel, because a GitHub runner
has no IPv6 route and a newer project's direct `db.<ref>.supabase.co` host resolves to IPv6 only.
Keep it out of the repository-level secrets, which every workflow on every branch can read; the
job binds `environment: monitoring`, so that is where it resolves from. An environment without
the secret skips the run with a notice rather than failing. Key a pager on the run status, or run
the command above from any cron that can reach the database.

A **warning** is deliberately not a red run — paging somebody at 3am over a 2 GiB storage line is
how an alerting channel gets muted — so `check_health.sql` prints one

```
telemetry-health-summary critical=N warning=M
```

line on every path (including the failing one) and the workflow reads the counts from it: they go
on the run's summary page, and they are pushed to **`ALERT_WEBHOOK_URL`** — also in the
`monitoring` environment — when that second secret is a Slack or Discord incoming webhook. Unset —
the default — nothing is posted and the job says so. Both payload shapes are sent (`text` for
Slack, `content` for Discord) because each ignores the other's key.

A **failed poll** is pushed there too, as a critical. `psql` that never reaches the database — an
unreachable pooler, a rotated password, an expired project — raises no finding, so every count is
`0` and the store looks exactly as quiet as a healthy one. The workflow therefore reads the poll
step's own outcome, and an alert says *the check could not run* rather than pretending it passed;
without that distinction the one failure that hides all the others is the one nobody hears about.
That is also why the heartbeat below is sent whenever the SQL *ran*, a critical finding included:
one answers "did the poll run", the other "is the store healthy", and folding them together would
make a red store look like a dead poll.

Percent-encode the password inside that URI. A URI has no quoting, so an unencoded `@` in the
password moves the host boundary and psql fails with `could not translate host name` naming a
domain that contains the rest of the password; only `A-Za-z0-9-._~` may appear raw (`@` is
`%40`, `:` is `%3A`, `/` is `%2F`, `#` is `%23`, `?` is `%3F`, `[` is `%5B`, `]` is `%5D`). The
simpler fix is a database password that needs no encoding at all — the deploy reads the same
password through `SUPABASE_DB_PASSWORD`, where no encoding applies. The workflow's
`Validate the connection string` step fails fast on the extra `@` instead of leaving that DNS
error to be decoded by hand.

| check | severity | fires when |
| --- | --- | --- |
| `ingest_stalled` | critical | no run in the window on a store that has ever received one — the pipeline broke, not "nobody played" (a store that never had traffic stays quiet). It stays critical for as long as the outage lasts: `023` removed `015`'s comparison with the previous window, which went quiet after one window. The expectation itself is a parameter — `p_expect_traffic => false` (the poll's `-v expect_traffic=false`) reports `ok` and names the last arrival instead, for a project with no players yet (§4a) |
| `retention_scheduled` | critical | `pg_cron` is installed and there is no `telemetry-retention` job, or the job is **paused** (`active = false`) — the store is unbounded either way (`023`) |
| `retention_ran` | critical | the most recent `telemetry-retention` run **failed**, or started more than two hours ago (the schedule is hourly) — a scheduled-but-throwing or stopped prune leaves the store growing while every other check stays green (`016`, `023`) |
| `clock_skew` | warning | a run's client clock is more than `p_clock_skew_secs` (default 1 day) off the server's |
| `debug_share` | warning | more than `p_debug_share_pct` (default 25%) of the window's runs are a developer build or tester-tainted |
| `storage_growth` | warning | the telemetry relations hold more than `p_storage_bytes` (default 2 GiB) |
| `storage_growth` | critical | they hold more than `p_storage_critical_bytes` (default 6 GiB) — the plan quota is close, and past it every insert fails while the client keeps retrying, so the store silently stops moving (`019`) |
| `retention_backlog` | warning | more than `p_retention_backlog_rows` (default 25 000) rows on runs older than `p_raw_context_days` (default 60) still carry their verbose JSONB — the hourly sweep is **succeeding but not keeping up**, which `retention_ran` cannot see (`020`) |
| `rate_limit_pressure` | warning | the shared breaker reached `p_rate_limit_global_requests` (default 2000, `RATE_LIMIT_GLOBAL_MAX_REQUESTS`) or `p_rate_limit_global_events` (default 400 000, `RATE_LIMIT_GLOBAL_MAX_EVENTS`) — judged **first**, because a flood that trips an address and the breaker together is the whole endpoint being throttled; failing that, a per-IP bucket reached `p_rate_limit_bucket_requests` (default 30, `RATE_LIMIT_MAX_REQUESTS`) or `p_rate_limit_bucket_events` (default 6000, `RATE_LIMIT_MAX_EVENTS`) without reaching the request cap. Four playbooks: endpoint-wide by request, endpoint-wide by batch size, one address throttled, oversized batches (`020`, `023`, `025`) |

Every check returns a row whether or not it fires, so the healthy picture is visible too — a check
that only speaks when it is angry cannot be told apart from one that stopped running. Tune a
threshold for one call without editing anything:

```sql
select * from public.check_telemetry_health(p_window_hours => 6, p_storage_bytes => 1073741824);
```

Only the service role can execute it (`015` revokes EXECUTE from the API roles). The one signal
this cannot see is a client whose `schema_version` outran the server: `rows.ts` drops those events
before a row is written, so that one is the `dropped_*` counters on the function's `stored` log
line, not a query.

### 4a. A quiet store before launch

`ingest_stalled` is a traffic SLA: on a store that has ever received a run, a window with no run
is the signature of a broken pipeline (`023`). A project that has not shipped has no players, so
the same check fires every time play falls quiet — and an hourly red run nobody can act on is how
the channel that has to be believed on launch day gets muted first. Migration `029` gives the
*expectation* its own argument rather than handing the check a blind spot, and the workflow is
where it is set:

| what | where | value |
| --- | --- | --- |
| `EXPECT_LIVE_TRAFFIC` | a **variable** on the `monitoring` environment (Settings → Environments) | `false` while the game is pre-launch; **unset** (or `true`) from the day it ships. The workflow passes it to `check_health.sql` as `-v expect_traffic`; `false` reports `ingest_stalled` as `ok` while still naming the last arrival, so a paused window is visible in the run's own output, and every other verdict keeps its severity. A value that is neither `true` nor `false` fails the step by name instead of surfacing as a PostgreSQL cast error |

What keeps the pipeline watched while the expectation is off is the workflow's `Probe the ingest
path` step: every hour it POSTs an empty batch (`{}`) to the endpoint `project.godot` names. A
`200` carrying a `stored` object is the pass — it proves the Worker, the Edge Function and the
database in one zero-write request, the same probe `deploy_gateway.yml` runs on a merge. A `403`
is the Worker's `INGEST_GATEWAY_SECRET`, a `401` the publishable key, a `5xx` a function that
fails to boot (§1 has the row for each), and the step fails the run rather than leaving the
pipeline unwatched. A project with no `[telemetry] endpoint` gets a notice, not a red hour.

Run the poll by hand in the same posture:

    psql -v ON_ERROR_STOP=1 -v expect_traffic=false -d "$DB" -f Server/check_health.sql

A paused expectation is not a quiet store: the run's summary states the posture next to the
counts (`traffic expected: false`), so an `ok` from `ingest_stalled` is never read as evidence
that anything arrived.

### 4b. The alert that watches the alert

Every route above assumes the poll *ran*. GitHub disables a scheduled workflow after 60 days
without repository activity, and a disabled cron is indistinguishable from a quiet store: both
produce no finding and no red run. So set one more secret in the same `monitoring` environment —
**`HEALTHCHECK_PING_URL`** — a [healthchecks.io](https://healthchecks.io) check, or any URL that
treats "no ping" as an alert — and the workflow pings it whenever the poll *reached the SQL*,
which is a narrower claim than
"the store is healthy": it is sent on a critical finding too, because a red store is not a dead
poll and the two must not be confused. What is *not* pinged is a poll that never reached the
database — that is a red run and an alert already. The period is then monitored from outside
GitHub: no ping for a couple of hours is the alert, whether the cause is a disabled workflow, a
revoked token, or GitHub being down.

That is the only failure mode in this section that no database query can see, which is why it is
the one thing here that is not a SQL check. Unset — the default — the workflow says so and the
run status stays the only alert.

### 4c. Where the log signals go

Everything §4 polls is what reached the **store**. Four signals never do, because they are
written before a row exists — an event the ingest refused, a limiter that was off, a forward
that failed, a request that took too long. Both layers emit them as one JSON line each
(`Server/gateway/worker.ts`, `Server/supabase/functions/telemetry-ingest/handler.ts`):

| line | means | act when |
| --- | --- | --- |
| `stage: "stored"` with any `dropped_*` > 0 | a client is sending events this server cannot use — a newer `schema_version`, a non-uuid id, an unknown `type` | at once: a bumped client against an old server loses telemetry while every answer is `200 OK`, and the store cannot see it (015's header says so) |
| `stage: "edge_rate_limit"`, `outcome: "misconfigured"` | the Worker has no salt, or a salt and no store — the edge counter is **off** | after any Worker deploy (§1 checks it by hand) |
| `outcome: "fail_open"` (`reason: kv_error` / `limiter_error`) | the counter itself is down; the function and the database layers still enforce | under a flood, where the KV fallback's one-write-per-second limit is the cause (§3a) |
| `stage: "forward"`, `outcome: "timeout"` / `"error"`, or a rising `duration_ms` | the upstream is slow (`504`) or unreachable (`502`) | when it repeats; p95 climbing is the earliest sign, well before a client timeout |

**Nothing in this repository ships a log sink**, so today those lines are only readable live
(`wrangler tail --format json` for the Worker, `supabase functions logs telemetry-ingest` for
the function) and by hand. Closing that gap is one decision and one piece of configuration:
point a drain at both emitters (Cloudflare Logpush for the Worker, a log-drain integration for
the project) and alert on the four conditions above by their `stage` and `outcome` values —
the fields are already stable, single-line JSON for exactly that. Until then, treat the
`dropped_*` counter as unmonitored and check it after every client release.

## 5. Capacity

The store's size is bounded by retention (§2), so it reaches a steady state instead of growing
without limit — and the reads stay flat once it does. Measured on a 90-day store at 200 runs/day
(18,000 runs, 540,000 turns, 540,000 decisions, 510 MB): every `v_ops_*` view answers in 1–20 ms,
`check_telemetry_health()` in ~11 ms, a dry-run prune in ~50 ms, and the slowest balance view
(`v_chose_instead`) in ~213 ms.

That is why the three big tables are deliberately **not** partitioned by `received_at`: it would
not be a tuning change but a redesign of the write path, and it would break the ingest's write-once
seal. The reasoning, the measurements and the trigger that would reopen the question are in
[ADR 0006](../../.agents/adr/0006-no-partitioning-of-the-telemetry-tables.md) — read it before
proposing partitions or a rollup table.

Re-measure when that trigger fires, and measure the **real** store: restore a copy and run the
queries above against it. A synthetic fixture only reproduces the JSON shapes its author
remembered, and a view reading a field the fixture shaped wrongly either errors or quietly
answers a different question.

## 6. Backup and restore

Retention (§2) bounds the store; it does not replace a backup. What protects the *current* store
from a bad migration, a mistaken `delete` or a dropped project is the platform's own backup, and
the value of that backup is entirely in whether it has been restored once.

| what | where | why it is written down |
| --- | --- | --- |
| the backup tier | Supabase Dashboard → Database → Backups | record the tier and whether point-in-time recovery is on. "We have backups" is a different promise on each, and the difference is measured in hours |
| the RPO | from the tier above | a daily backup can lose up to 24 h of telemetry; PITR, seconds. Telemetry is not money — a lost day costs a balance question, not a player — so a daily backup is a defensible choice, but it has to be a *chosen* one rather than an assumption nobody wrote down |
| the RTO | measured, not guessed | restore the store once into a scratch project and write the elapsed time here. A runbook that says "a few minutes" without a measurement is a guess |
| the secrets | the platform and the operator, never this repository | `SUPABASE_DB_PASSWORD`, `INGEST_GATEWAY_SECRET`, `RATE_LIMIT_SALT` and `SUPABASE_ACCESS_TOKEN` are in no backup and in no commit. A restore that loses them is a restore followed by a rotation (§3c) |

**The drill** — once a quarter, and after any migration that touches the ingest path:

1. Restore the most recent backup into a **scratch project**. Never over the live one: a restore
   is destructive, and the live project is what clients are posting to while it runs.
2. Apply `Server/supabase/tests/migrations_test.sql` to the restore. It rolls itself back, so a
   backup that is missing a migration, a view or an ACL fails here instead of in production. A
   restored `analytics_reader` that can log in fails its section by design — the drill has no live
   readers, so run `alter role analytics_reader nologin` first and carry on. A restore whose role
   was recreated by `supabase_admin` fails every `alter role` on it with 42501, `nologin` included
   (`024`'s header) - only a superuser can grant the ADMIN OPTION that fixes it, which on hosted
   Supabase is a Support request, so restore into a project where this chain created the role.
3. Run `select * from public.check_telemetry_health();` and `select * from v_ops_ingest_daily;`
   against it — the same calls the hourly poll makes, so a restore that cannot answer them is not
   a usable restore.
4. Delete the scratch project.

A backup that has never been restored is a hypothesis.

The client is the other half of this. A run the server never accepted is still in
`user://telemetry/outbox/` (`Managers/TelemetryUploader.gd` retries it, with backoff, until it is
accepted or refused outright), so a store that is restored within the outbox's retention catches
up on its own as clients reconnect — **provided the restore keeps the same project ref**, because
the client posts to whatever URL `telemetry/endpoint` names. A restore into a different project
is a new endpoint, and only a client that ships with the new URL will ever reach it.

## 7. Staging and the deploy environment

Both deploy entry workflows (`.github/workflows/deploy_server.yml` and `deploy_gateway.yml`) bind
every stage to a GitHub **Environment** (`environment:`, set on the job in the reusable
`deploy_server_environment.yml` / `deploy_gateway_environment.yml` each stage calls), so the
secrets and variables a deploy reads are scoped per target instead of shared at the repository
level. A push to `main` rehearses on `staging` and promotes `production` only when that rehearsal
passed — `production` needs `staging`, and a manual `workflow_dispatch` takes a
`target_environment` input (`staging`, the default, or `production`) that runs just that one
stage.

- **Create the environments** under Settings → Environments. Put a second Supabase project's
  `SUPABASE_PROJECT_REF` / `SUPABASE_ACCESS_TOKEN` / `SUPABASE_DB_PASSWORD` / `SUPABASE_DB_URL`
  / `SUPABASE_PUBLISHABLE_KEY` into `staging`, and the gateway's `CLOUDFLARE_API_TOKEN` /
  `CLOUDFLARE_ACCOUNT_ID` / `SUPABASE_INGEST_URL` (plus any `GATEWAY_*` / `EDGE_*` overrides,
  including `GATEWAY_PROBE_URL` and `GATEWAY_PROBE_KEY`) into `staging` too. Every value may
  live in the Variables or the Secrets tab; the workflow reads whichever is set.
- **A staging rehearsal is strict: it fails rather than promote an unproven deploy.** The keyed
  probe (`SUPABASE_PUBLISHABLE_KEY`), the gateway probe (`GATEWAY_PROBE_URL` +
  `GATEWAY_PROBE_KEY`), and a project ref that agrees with `SUPABASE_DB_URL` (the URL names the
  project it points at) are all required when `target_environment` is `staging`. `production`
  runs only when the staging job passed and its `configured` output is true, so an unconfigured
  `staging` environment blocks the promotion instead of counting as a passed rehearsal.
- **Each stage holds its own deploy lock.** The concurrency group is per stage (`…-staging`,
  `…-production`), one running plus one pending job per group. A manual `workflow_dispatch`
  started while another run is already pending in the same stage group displaces that pending
  run (GitHub keeps one pending slot, and the pinned actionlint rejects the `queue` key that
  would lift it): check the Actions tab after a manual rehearsal and re-run a displaced deploy.
- **Give staging its own Worker name.** A `wrangler deploy` uses `GATEWAY_NAME` (default
  `telemetry-ingest-gateway`); the workflow refuses a staging run whose Worker name is that
  production default, so set `GATEWAY_NAME` in the `staging` environment (e.g.
  `telemetry-ingest-gateway-staging`).
- **Production reviewers gate the auto-deploy.** If the `production` environment has
  *Required reviewers* on, a push-to-`main` deploy now waits for an approval instead of shipping
  immediately. That is deliberate; turn it off if merges should deploy unattended.
- **A workflow-file change triggers its own deploy.** Each deploy's `paths:` filter includes its
  entry and environment workflow files, so editing either fires that deploy on the merge — a
  staging rehearsal, then an idempotent `db push` + `functions deploy` against `production`.
- **The poll is bound to `monitoring`, and that environment has no reviewers.** It must run
  unattended hourly, so `SUPABASE_DB_URL`, `ALERT_WEBHOOK_URL` and `HEALTHCHECK_PING_URL` live in
  `monitoring` (§4) rather than in a reviewed environment: a review gate there would park every
  run until somebody clicked approve, which is the silent-monitoring failure §4b exists to
  prevent.
- **Every environment is restricted to `main`.** A deployment branch policy of `main` on
  `production`, `staging` and `monitoring` is what keeps a rogue branch away from the
  credentials: without it a `workflow_dispatch` run from a feature branch reaches an
  environment's secrets, which is the exposure this layout exists to close.
- **No secret belongs at the repository level.** A repository secret is readable by every
  workflow on every branch, so one added there re-opens in a single line the hole the
  environments close. After the migration, `gh secret list` should print nothing.

## 8. Rollback and promotion

The three layers deploy separately and roll back separately, and the order matters: the
stateless ones first, the one with state last. A Worker or a function rollback costs nothing but
a redeploy; a database rollback costs data, so it is the last resort rather than the first move.

| layer | roll back with | what it costs |
| --- | --- | --- |
| the Worker | `wrangler rollback` (`wrangler deployments list` names the versions), or redeploy the last good commit's `wrangler.toml` | one request window of `502`s at most; no state, no secret touched |
| the Edge Function | check out the last good commit and `supabase functions deploy telemetry-ingest` from `Server/` — `.github/workflows/deploy_server_environment.yml` does this automatically when a probe fails after the function deployed, on either environment (a 401/403 is the key or the platform gate, not the function) | a few seconds of cold starts; no state |
| the schema | a **new** numbered migration that reverses the change — never an edit to an applied file | nothing if the forward change was additive (expand/contract, below); a restore (§6) if it was not |

The Edge Function's rollback unit is therefore the git commit, which is why it is deployed only
from a merge (`.github/workflows/deploy_server.yml`) and never by hand: a hand deploy is a
deployment with no version to return to. The Worker's is the deployment id Wrangler keeps, so a
hand `wrangler deploy` is recoverable.

**Expand, then contract.** `db push` and `functions deploy` are two commands against two
moments in time, and a rollback puts them back out of step — the function can be old while the
schema is new, or the reverse. So a schema change that the function would have to agree with is
written in two steps, and never in one:

1. **Expand** — a migration that only *adds* (a nullable column, a new `insert`-only RPC beside
   the old one) ships and deploys first. The function on `main` keeps working against it.
2. **Switch** — the function is changed to use the new shape and deployed. From here either
   side can be rolled back and the pair still agrees.
3. **Contract** — a later migration drops what nothing reads any more, once no deployed
   function version refers to it.

`009`'s `ingest_telemetry_batch` and `017`'s `check_ingest_rate_limits` are the shape to copy:
`create or replace` a new function beside the old name, switch the caller, then drop the old one
(`017`'s step 2) — which is a rollback that needs no second deploy window.

**A rolled-back server does not stall a newer client.** `rows.ts` drops an event whose
`schema_version` it does not speak and still answers `200`, so a client that shipped ahead of
its server keeps uploading — but those events are discarded, and the only trace is the
`dropped_schema` counter on the function's `stored` line (§4c). Roll a client back with the
server, or expect the newer events to be missing from the store.

**Staging rehearses what the `validate` job cannot.** A push to `main` rehearses on the `staging`
environment (§7) before it promotes `production`, and a schedule, a secret rotation (§3c) and a
backup restore are tried there by hand first. The `validate` job covers the schema half without a
deploy — it applies `001`–`027` to a plain PostgreSQL and asserts every view and ACL
(`Server/supabase/tests/`), and the restore drill in §6 runs the same SQL against a copy of the
real store. Anything that cannot be undone by one `wrangler rollback` or one `functions deploy`
should be rehearsed on `staging` (or in that plain PostgreSQL) before it is merged.
