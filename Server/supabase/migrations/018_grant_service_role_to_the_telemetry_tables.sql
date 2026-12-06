-- The ingest role's privileges on the telemetry tables and views.
--
-- 001 created the four telemetry tables and enabled RLS on them; 008 and 012 locked the
-- analytics and ops views down to the API roles; 009 gave the write path a single
-- transactional RPC. What no migration stated was the *positive* half of that pair: that
-- `service_role` - the role the Edge Function connects as - may actually write those
-- tables. On a project where the migration role's default privileges do not reach
-- `service_role`, the tables are owned by the migration role and `service_role` holds
-- nothing on them, so `public.ingest_telemetry_batch` (009, `security invoker`) fails
-- every batch with:
--
--   42501  permission denied for table balance_versions
--
-- The Edge Function turns that into its generic 500, `Managers/TelemetryUploader.gd` reads
-- a 5xx as transient and keeps the run queued, so nothing is lost but nothing is ever
-- ingested either - and every other signal stays green, because the one table this gap
-- never touched is the one the rate-limit RPC writes.
--
-- Why 010 did not already cover it: 010 grants `service_role` on the one table *it*
-- created (`telemetry_rate_limits`), which is exactly why the rate-limit RPC succeeds on
-- the same request whose ingest RPC fails. The four tables from 001 predate that and were
-- never granted.
--
-- Stating the grant here rather than leaning on a platform default is deliberate: a
-- migration that depends on default privileges it does not set is one that works on the
-- project it was written against and silently breaks on the next. `service_role` already
-- bypasses RLS, so this adds table access, not a policy - and the same block revokes the
-- API roles, so the tables stay unreachable with the shipped anon key even if a future
-- Supabase default granted them (belt and braces on top of the RLS 001 enables).
--
-- Apply with: supabase db push   (or psql -f 018_grant_service_role_to_the_telemetry_tables.sql)

-- ---------------------------------------------------------------------------
-- 1. The four base tables (001), written by the ingest RPC.
--
-- INSERT and UPDATE are what the RPC needs (it inserts every section, then updates the run
-- and turn start/end halves); SELECT is what a service-role dashboard reads them with.
-- Guarded rather than unconditional, exactly like 008-020: the migration test applies this
-- chain to a plain PostgreSQL that has neither `anon` nor `authenticated` nor
-- `service_role`, and each step is a no-op where the role does not exist.
-- ---------------------------------------------------------------------------
do $$
declare
    tbl text;
begin
    foreach tbl in array array[
        'balance_versions', 'telemetry_runs', 'telemetry_turns', 'telemetry_decisions'
    ] loop
        execute format('revoke all on table public.%I from public', tbl);
        if exists (select 1 from pg_roles where rolname = 'service_role') then
            execute format('grant all on table public.%I to service_role', tbl);
        end if;
        if exists (select 1 from pg_roles where rolname = 'anon') then
            execute format('revoke all on table public.%I from anon', tbl);
        end if;
        if exists (select 1 from pg_roles where rolname = 'authenticated') then
            execute format('revoke all on table public.%I from authenticated', tbl);
        end if;
    end loop;
end $$;


-- ---------------------------------------------------------------------------
-- 2. The analytics and ops views (002-006, 012), for a service-role dashboard.
--
-- 008/012 revoke SELECT from the API roles and make each view run `security_invoker`, so a
-- reader needs SELECT granted *and* whatever the base tables grant. The runbook tells an
-- operator to connect Metabase / Grafana / Studio with the service role, so the role needs
-- SELECT on the views themselves - and the base-table grant above is what makes an
-- invoker view resolve its rows for that role.
--
-- Listed by name rather than `grant ... on all views in schema public`, so a view added
-- later is opted in deliberately instead of silently exposed; the migration test asserts
-- every name below resolves, so a rename cannot quietly skip one.
-- ---------------------------------------------------------------------------
do $$
declare
    view_name text;
begin
    if not exists (select 1 from pg_roles where rolname = 'service_role') then
        raise notice '018: no service_role on this server; skipping the view grants';
        return;
    end if;

    foreach view_name in array array[
        'v_skill_pick_rates', 'v_ultimate_rates', 'v_card_rates', 'v_chose_instead',
        'v_win_loss_presence', 'v_run_overview', 'v_situational_matchup',
        'v_enemy_strategy', 'v_target_priority', 'v_roster_coverage',
        'v_wasted_resources', 'v_cohort_pick_rates', 'v_defeat_causes',
        'v_replayable_runs', 'v_flag_cohorts',
        'v_ops_ingest_daily', 'v_ops_versions', 'v_ops_storage_footprint',
        'v_ops_rate_limit_pressure'
    ] loop
        execute format('grant select on public.%I to service_role', view_name);
    end loop;
end $$;
