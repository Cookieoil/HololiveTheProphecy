-- Lock down the analytics views.
--
-- 001 enables row level security on the four base tables and the ingest function writes
-- them with the service role, so nothing reaches a player through a table. The views in
-- 002-006 were the way around that, in two independent ways:
--
--   1. A PostgreSQL view runs with its *owner's* privileges unless `security_invoker` is
--      set, and the owner (the migration role) bypasses row level security. So the RLS
--      that protects the base tables provides no protection through a view: a caller who
--      may select a view sees every row the owner sees.
--   2. Supabase grants `anon` / `authenticated` SELECT on everything in the exposed
--      `public` schema by default, and PostgREST publishes every view there. A client
--      holding the shipped anon key could therefore read all fifteen views - and, because
--      each one is a full-table scan over `telemetry_decisions`, drive the database to run
--      them in a loop.
--
-- This migration closes both: every view runs with the caller's privileges (PostgreSQL
-- 15+, where `security_invoker` was introduced), so RLS on the base tables applies through
-- it, and SELECT is revoked from the API roles. A dashboard connects with the service role
-- (which bypasses RLS) or a dedicated role, and keeps reading the views; nothing in the
-- ingest path reads them at all.
--
-- Guarded rather than unconditional: the migration test applies this chain to a plain
-- PostgreSQL that has neither `anon` nor `authenticated`, and `security_invoker` only
-- exists from PostgreSQL 15, so each step is a no-op where it does not apply.

do $$
declare
    view_name  text;
    has_anon   boolean := exists (select 1 from pg_roles where rolname = 'anon');
    has_auth   boolean := exists (select 1 from pg_roles where rolname = 'authenticated');
    invoker_ok boolean := current_setting('server_version_num')::int >= 150000;
begin
    foreach view_name in array array[
        'v_skill_pick_rates', 'v_ultimate_rates', 'v_card_rates', 'v_chose_instead',
        'v_win_loss_presence', 'v_run_overview', 'v_situational_matchup',
        'v_enemy_strategy', 'v_target_priority', 'v_roster_coverage',
        'v_wasted_resources', 'v_cohort_pick_rates', 'v_defeat_causes',
        'v_replayable_runs', 'v_flag_cohorts'
    ] loop
        if invoker_ok then
            execute format('alter view public.%I set (security_invoker = true)', view_name);
        end if;
        if has_anon then
            execute format('revoke all on public.%I from anon', view_name);
        end if;
        if has_auth then
            execute format('revoke all on public.%I from authenticated', view_name);
        end if;
    end loop;
end $$;
