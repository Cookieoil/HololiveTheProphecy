-- A server-side receive stamp, so operational queries never trust the client clock.
--
-- Every timestamp the ingest stores so far - `started_at`, `ended_at`, `recorded_at` -
-- comes from the client's own `t` field (`Time.get_unix_time_from_system()`), which a
-- player can set to anything. A machine with a wrong clock (or a deliberately altered
-- one) puts runs in the future or the distant past, and nothing in the schema can tell
-- the difference. `received_at` is filled by the database itself, so "how many runs this
-- week", a retention window and any future pruning job rest on a clock the player does
-- not control.
--
-- Additive and idempotent, like the rest of the chain: a row that already exists when
-- this runs gets the time the column was added, which is the best available estimate of
-- when it arrived. The ingest never writes this column, so an upsert on conflict leaves
-- the original stamp in place.

alter table telemetry_runs
    add column if not exists received_at timestamptz not null default now();

alter table telemetry_turns
    add column if not exists received_at timestamptz not null default now();

alter table telemetry_decisions
    add column if not exists received_at timestamptz not null default now();

-- Retention ("drop raw context older than N days") and "runs received lately" both
-- scan by receive time rather than the untrusted client clock.
create index if not exists telemetry_runs_received_idx on telemetry_runs (received_at);
