# Ops runbook — telemetry

The metric server's health, in the order a maintainer needs it: verify a deploy, know what
retention does, then act on the four things that actually go wrong. Every query reads a
`v_ops_*` view (migration `012`) with the **service role** — the views revoke SELECT from the
API roles on purpose (`008`/`012`), so a dashboard or `psql` needs the service role (or a
dedicated role), never the shipped anon key.

## 1. After a deploy

| check | how | expected |
| --- | --- | --- |
| the migrations applied | `supabase db push`, then `psql -f Server/supabase/tests/migrations_test.sql` | the test exits 0 (it rolls itself back) |
| the function is live | `select count(*) from v_ops_ingest_daily;` | rows, not an error |
| the edge limiter is on | look for `{"stage":"rate_limit","outcome":"misconfigured"}` in the function logs | absent — if present, `RATE_LIMIT_SALT` is unset and the limiter is **off** |
| the edge counter is running | look for `{"stage":"edge_rate_limit","outcome":"misconfigured"}` in the Worker logs | absent — if present, `RATE_LIMIT_SALT` is unset, or no `[[ratelimits]]` / KV binding is configured, and the edge counter is **off** (the function and database layers still enforce every limit) |
| the gateway secret is wired | `curl` the `*.supabase.co` URL directly with the publishable key | `403 gateway required` (only the gateway sends `X-Gateway-Secret`) |
| retention is scheduled | `select * from cron.job where jobname = 'telemetry-retention';` | one row, `schedule = '0 * * * *'`. Migration `013` creates it and `016` sets it to hourly, but only where `pg_cron` is enabled (**Dashboard → Database → Extensions**) — a migration applies once, so enabling the extension afterwards will not re-apply either; run the `cron.schedule` snippet in `Server/README.md` instead |
| the prune is succeeding | `select status, start_time from cron.job_run_details order by start_time desc limit 5;` | the recent rows are `succeeded`. A `failed` row is the store growing while every other check stays green — `check_telemetry_health()` reports it as `retention_ran` (`016`), and `cron.job_run_details.return_message` says why |
| the ingest is fast | the `duration_ms` on the gateway's `forward` line and the function's `stored` line in the logs | comfortably under the client's `REQUEST_TIMEOUT` (20s) and the gateway's `UPSTREAM_TIMEOUT_MS` (25s); a p95 that climbs is the earliest sign of a slowdown, before any request starts timing out |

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
| housekeeping | — | expired `telemetry_rate_limits` buckets, unreferenced `balance_versions` | throwaway state |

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

### 3f. Rollback and recovery

The two halves of the deploy revert differently, and a migration is **forward-only**, so the
one thing never to do is edit an already-applied migration file in place - `supabase db push`
records each version it applied, and rewriting the file leaves the hosted schema and the local
chain describing different things.

**A bad Edge Function deploy.** The function holds no state, so a rollback is a redeploy of the
previous code:

1. `git revert <merge-sha>` on a branch, open the PR, let `validate` go green, merge it -
   `.github/workflows/deploy_server.yml` redeploys `telemetry-ingest` from `main` on that
   merge. (A hand-run `supabase functions deploy telemetry-ingest` from the known-good commit
   does the same when the pipeline is unavailable.)
2. Nothing is lost while it is broken: a client that cannot sync keeps spooling to
   `user://telemetry/outbox/` and drains the backlog once the endpoint answers `2xx` again, so
   a short rollback window is a delay, not data loss.

**A bad or half-applied migration.** `supabase db push` cannot go backwards, so there are two
honest options - pick by whether data was damaged:

1. **Data intact, schema wrong** - write a *new*, higher-numbered migration that undoes or
   fixes the change, and push it through the normal PR path. This is the default: the chain
   stays linear and the fix is reviewed by the same gate that applied `001`-`018`.
2. **Data damaged** - restore, do not patch. Restore the project to a point *before* the bad
   migration from **Dashboard → Database → Backups** (daily backups on Pro; Point-in-time
   Recovery recovers to an arbitrary second on the PITR add-on), then re-apply the good chain
   with `supabase db push`. Telemetry is regenerable game data, so losing the minutes between
   the last recovery point and the incident costs nothing that the retention windows did not
   already intend to discard.

**The edge gateway.** Cloudflare keeps recent Worker versions, so `wrangler rollback` restores
the previous one immediately, or `git revert` + the `Deploy Edge Gateway` workflow redeploys the
prior `worker.ts` from `main`. Because the gateway fails **open** on a counter error and the two
layers beneath it stay authoritative, a gateway rollback never refuses real traffic - the worst
case is a brief loss of the outermost filter.

**Restore drill (do this quarterly).** A backup nobody has restored is a hope, not a backup:

1. Confirm backups (and PITR, if used) are enabled under Dashboard → Database → Backups, and
   that `v_ops_ingest_daily` shows the traffic you expect the backup to hold.
2. Restore into a *scratch* project (never over production), run
   `psql -d "<scratch-db>" -f Server/supabase/tests/migrations_test.sql` and
   `psql -d "<scratch-db>" -f Server/check_health.sql` against it.
3. Record the measured **RPO** (how far back the newest recoverable point is) and **RTO** (how
   long the restore took) next to this section, so the next incident has a number instead of a
   guess.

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
needs one repository secret, `SUPABASE_DB_URL`: the **Session pooler** connection string from
the project's Connect panel, because a GitHub runner has no IPv6 route and a newer project's
direct `db.<ref>.supabase.co` host resolves to IPv6 only. A repository without the secret
skips the run with a notice rather than failing. Key a pager on the run status, or run the
command above from any cron that can reach the database.

A red run is easy to miss and cannot reach a pager, so set one more optional secret,
`ALERT_WEBHOOK_URL` - a Discord or Slack incoming webhook - and the workflow also posts the
failing checks to it on a critical finding (one payload carries both `content` and `text`, so it
is valid for either). It is additive: unset, the run behaves exactly as before, and a webhook
that cannot be reached only logs a warning, never masking the health-check exit code.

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
| `ingest_stalled` | critical | no run in the window while the window before it had some — the pipeline broke, not "nobody played" (a store that never had traffic stays quiet) |
| `retention_scheduled` | critical | `pg_cron` is installed and there is no `telemetry-retention` job — the store is unbounded |
| `retention_ran` | critical | the most recent `telemetry-retention` run **failed** — a scheduled-but-throwing prune leaves the store growing while every other check stays green (`016`) |
| `clock_skew` | warning | a run's client clock is more than `p_clock_skew_secs` (default 1 day) off the server's |
| `debug_share` | warning | more than `p_debug_share_pct` (default 25%) of the window's runs are a developer build or tester-tainted |
| `storage_growth` | warning | the telemetry relations hold more than `p_storage_bytes` (default 2 GiB) |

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

### 4b. Runtime log alerts (the signals the schema cannot see)

`check_telemetry_health()` reads the *schema*. The failures it cannot see are runtime-only, and
they live on the structured logs the gateway and the Edge Function emit
(`console.log(JSON.stringify(...))`). They read as a healthy `200 OK` unless something parses
them, so connect a log drain - Supabase **Log Drains** for the function, Cloudflare **Logpush**
for the Worker - to a sink that can alert, and key these rules on the JSON fields:

| field(s) | meant when | alert on |
| --- | --- | --- |
| `stage:"rpc"` / `value:"error"` | the whole batch failed to write (the real Postgres error is here and nowhere else) | any occurrence, or a rate above baseline |
| `outcome:"misconfigured"` | `RATE_LIMIT_SALT` is unset - the limiter (or the edge counter) is **off** | any occurrence |
| `outcome:"fail_open"` (with `stage:"rate_limit"` / `stage:"edge_rate_limit"`) | a counter blipped and let a request through - a degradation, not a gap | a sustained spike |
| `dropped_schema` / `dropped_run_id` / `dropped_event_id` / `dropped_unknown_type` present on a `stored` line | a client is sending events the server cannot use (a stale or tampered build) - otherwise a healthy `200` | any non-zero |
| `duration_ms` on `stored` (function) and `forward` (gateway) | ingest latency | p95 approaching `REQUEST_TIMEOUT` (20s) / `UPSTREAM_TIMEOUT_MS` (25s) |
| `status` on a `forward` line | what the function answered the gateway | a rising share of `5xx` |

A `was_debug_tainted` run, an unknown `game_version`/`balance_hash`, and a burst of `429`s are
the same story: each is a specific field on a line, not a column a view can aggregate. Set the
rules on the fields above rather than grepping text - the drain delivers them as JSON, and a
rule that keys on a field survives a message-wording change that a text match would not.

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

