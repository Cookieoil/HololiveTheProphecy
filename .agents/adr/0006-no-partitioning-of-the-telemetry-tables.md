# 0006. The telemetry tables are not partitioned by `received_at`

- **Status:** Accepted
- **Decision:** the store is bounded by the batched `prune_telemetry_data` sweep, not by
  range partitioning; the three big tables keep their single-column primary keys and the
  ingest's `on conflict` targets, and the partition question is re-opened only against the
  trigger recorded below.

## Context

Growth is the one thing about this store that is unbounded by design: a run is a
`telemetry_runs` row plus a `telemetry_turns` row and a `telemetry_decisions` row per turn
(30-40 each), and `011`/`016` bound it by *deleting* — a batched sweep on the server clock,
scheduled hourly. The obvious alternative is to partition the three tables by `received_at`
into monthly ranges, which turns the age tier of retention into a `drop partition` and keeps
every index small.

Measured on a synthetic 90-day store at 200 runs/day — 18,000 runs, 540,000 turns,
540,000 decisions, 510 MB — the reads are not the constraint:

| read | time |
| --- | --- |
| `v_ops_rate_limit_pressure` | 1.2 ms |
| `v_replayable_runs` | 1.4 ms |
| `v_defeat_causes` | 1.9 ms |
| `v_roster_coverage` | 2.7 ms |
| `v_run_overview` | 3.0 ms |
| `v_ops_versions` | 3.2 ms |
| `v_ops_ingest_daily` | 3.9 ms |
| `v_flag_cohorts` | 7.2 ms |
| `check_telemetry_health()` | 11.4 ms |
| `v_ops_storage_footprint` | 20.1 ms |
| `prune_telemetry_data(p_dry_run => true)` | 49.6 ms |
| `v_enemy_strategy` | 92.1 ms |
| `v_card_rates` | 126.4 ms |
| `v_cohort_pick_rates` | 158.5 ms |
| `v_chose_instead` | 213.5 ms |

Retention caps the *steady state* rather than letting it grow, so those numbers plateau: the
store holds 180 days whether the game is one year old or five. The slowest thing here is a
human-facing balance query answered in a fifth of a second, and the ops path — the hourly
health check and the runbook's queries — is two orders of magnitude faster than it needs to
be.

## Decision

Do not partition. Keep `telemetry_runs.run_id`, `telemetry_turns (run_id, turn_number)` and
`telemetry_decisions.event_id` as the primary keys, and keep the ingest's
`on conflict (run_id)` / `(run_id, turn_number)` / `(event_id)` targets exactly as they are.

Re-open this only when the trigger below fires, and then against measurements of the real
store — not against the intuition that a big table wants partitions.

## Consequences

- Retention stays a `delete` bounded by `p_batch_limit`, so a large sweep writes WAL and
  depends on the hourly schedule `016` gives it. A partition drop would be cheaper, and that
  cost is accepted knowingly.
- Store size is bounded by the retention windows, not by a partition count, so an operator
  who lengthens `p_run_retention_days` lengthens the slowest query in proportion.
- **Trigger to revisit** — any one of: a `v_ops_*` query over ~1 s; `prune_telemetry_data`
  reporting `expired_runs` high across several days (`Server/OPS_RUNBOOK.md` §2); or the
  store past the 2 GiB `storage_growth` threshold with retention already tightened.

## Alternatives considered

- **Partition by `received_at`.** Rejected: this is not a tuning change, it is a redesign of
  the write path. PostgreSQL requires the partition key in *every* unique index on a
  partitioned table —
  `ERROR: PRIMARY KEY constraint on partitioned table must include all partitioning columns`
  — so `telemetry_runs`'s primary key would become `(run_id, received_at)`, and
  `telemetry_turns`'s foreign key to it would have to carry `received_at` as well. The
  ingest's `on conflict (run_id)` would become `on conflict (run_id, received_at)`, and
  `received_at` is a **server** stamp: a replayed batch computes a *different* one, so the
  conflict would not match and `009`'s write-once seal would silently stop sealing. A
  replayed or hostile batch could then overwrite an already-recorded run — the exact failure
  `009` exists to prevent. Partitioning by a client-supplied column is no escape either:
  `007` exists because the client clock is untrusted.
- **A daily rollup table for the analytics views.** Rejected as speculative. The views it
  would accelerate already answer in 3-213 ms at a steady-state size, and a rollup adds a
  second source of truth that has to be kept in step with the tables it summarises.
- **Measure with a synthetic fixture.** Rejected, and worth recording: a synthetic seeder
  only reproduces the JSON shapes its author remembered, and a view that reads a field the
  fixture got wrong either fails or silently answers a different question —
  `v_situational_matchup` raised `cannot extract elements from an object` against a
  synthetic `offered_options` that was not the shape `rows.ts` writes. Measure against a
  restored copy of the real store, or against the faithful fixtures in
  `Server/supabase/tests/migrations_test.sql`.
