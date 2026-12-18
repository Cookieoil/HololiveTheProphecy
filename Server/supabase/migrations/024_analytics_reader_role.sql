-- A dedicated read-only role for analytics: what an automated reader or a dashboard connects
-- as, instead of the service role.
--
-- Why it exists: 008 makes every view run `security_invoker` and revokes SELECT from the API
-- roles, and its header says a dashboard connects "with the service role (which bypasses RLS)
-- or a dedicated role" - the dedicated role was never created, so every reader so far had to
-- share `service_role`. That role bypasses RLS and holds INSERT/UPDATE on the four tables the
-- ingest writes, which is far more than a query needs: one wrong statement from a tool
-- holding it corrupts the store. This role holds SELECT and nothing else, so a write is
-- refused by the missing grant; `default_transaction_read_only = on` is a second, softer guard
-- against an accidental write, not a boundary - a session can `set` it back to `off`.
--
-- The cost, stated plainly: an invoker view resolves its rows with the caller's privileges, so
-- reading `v_*` requires SELECT on the tables behind them too (018 records the same for the
-- service role). The role can therefore read individual runs, including the developer-build
-- rows the views filter out. Three things bound that: it is `nologin` until an operator sets a
-- credential, the only widening on the tables is the named SELECT policy below (visible in
-- `pg_policies`), and row level security stays enabled on every table it grants - a role with
-- no policy there would read nothing through a view at all.
--
-- Idempotent: re-running refreshes the settings, drops and recreates each policy (so a tampered
-- `using` clause heals instead of surviving), and revokes every granted object from the role
-- before granting SELECT again - a stray write grant on a view is stripped, not inherited.
-- `noinherit` keeps it a leaf: PostgreSQL grants a membership INHERIT by default, so a later
-- `grant some_role to analytics_reader` would hand it that role's privileges with no `set role`.
--
-- Rollback is `alter role analytics_reader nologin` (which alone closes the door), plus
-- `revoke all on all tables in schema public from analytics_reader` (views included),
-- `revoke usage on schema public from analytics_reader` and
-- `drop policy if exists analytics_reader_select on <each of the five tables>`; nothing else in
-- the chain depends on it.
--
-- These `alter role` lines need ADMIN OPTION on the role. The create above gives it to the
-- migrating role; a role created by someone else (a superuser, or a platform restore running as
-- `supabase_admin`) leaves 42501 on every line here, and `drop role` needs the same option, so it
-- is not a way out. A superuser restores it with `grant analytics_reader to postgres with admin
-- option`; on hosted Supabase only Support can, and a fresh scratch project is the cheaper route.

-- ---------------------------------------------------------------------------
-- 1. The role itself.
--
-- `nologin` and no password: creating the role grants nobody access. An operator turns it into
-- a usable credential deliberately, out of band, so the repository never holds a secret
-- (gitleaks walks every commit):
--
--   psql "host=<direct host> dbname=postgres user=postgres"
--   \password analytics_reader
--   alter role analytics_reader login;
--
-- `psql`'s `\password` hashes the secret client-side, so neither a shell history nor the
-- server log sees the cleartext - a `password '...'` typed into the Dashboard's SQL editor
-- lands in its query history and, under `log_statement = ddl`, in the server log too.
-- Server/OPS_RUNBOOK.md is the operator procedure: the host and pooler username to use, and
-- what to do when another role created this one and the migrating role holds no ADMIN OPTION.
--
-- `noinherit` is set too: INHERIT is PostgreSQL's default, and it is what makes a later
-- membership grant hand the role another role's privileges without an explicit `set role`.
--
-- The limits bound what an automated reader exhausts more readily than a person at a prompt: a
-- view over `telemetry_decisions` is a full scan, and a client that retries on a timeout stacks
-- scans - or connections - on the production database. The 20-slot cap sits above a BI tool's
-- usual 15-connection pool and below a small instance's ~60, so a retry loop cannot take every
-- slot the ingest role needs.
-- ---------------------------------------------------------------------------
do $$
begin
    if exists (select 1 from pg_roles where rolname = 'analytics_reader') then
        raise notice '024: analytics_reader already exists; refreshing its settings and grants';
    else
        execute 'create role analytics_reader nologin noinherit';
    end if;
end $$;

alter role analytics_reader set default_transaction_read_only = on;
alter role analytics_reader set statement_timeout = '120s';
alter role analytics_reader set idle_in_transaction_session_timeout = '60s';
alter role analytics_reader connection limit 20;

-- Stated for an existing role too: a fresh create above carries it, a role made elsewhere
-- (Dashboard, restore) may have been left INHERIT.
alter role analytics_reader noinherit;

-- Pinned, so a schema named `analytics_reader` can never shadow an unqualified relation the way
-- the default `"$user", public` search path would look there first. `pg_temp` is named *last* on
-- purpose: a `pg_temp` left out of the path entirely is searched first, which is the shadowing
-- order a temp table can exploit; listing it puts the temp schema where it belongs.
alter role analytics_reader set search_path = public, pg_temp;

-- ---------------------------------------------------------------------------
-- 2. The four ingest tables (001) and the rate-limit counter (010): SELECT, and a
--    policy that lets the role read at all.
--
-- RLS is enabled on each of them and no policy names this role, so a plain grant would answer
-- every query with zero rows - the shape of a broken dashboard nobody can explain. The policy
-- is named so the grant is auditable in `pg_policies` rather than implied.
--
-- `telemetry_rate_limits` is in the list because `v_ops_rate_limit_pressure` (012/023) reads
-- it: the view list below is every `v_*`, so the table behind one of them needs the same pair.
-- It holds salted bucket hashes and counters (010), never an address or a player id.
-- ---------------------------------------------------------------------------
do $$
declare
    tbl text;
begin
    execute 'grant usage on schema public to analytics_reader';

    foreach tbl in array array[
        'balance_versions', 'telemetry_runs', 'telemetry_turns', 'telemetry_decisions',
        'telemetry_rate_limits'
    ] loop
        execute format('revoke all on table public.%I from public', tbl);
        execute format('revoke all on table public.%I from analytics_reader', tbl);
        execute format('grant select on table public.%I to analytics_reader', tbl);

        -- Dropped and recreated rather than created-if-absent: a same-named policy a later
        -- hand edit broke (`using (false)`, another role, a different command) heals here
        -- instead of surviving every re-run while the grant read green.
        execute format('drop policy if exists analytics_reader_select on public.%I', tbl);
        execute format(
            'create policy analytics_reader_select on public.%I for select to analytics_reader using (true)',
            tbl
        );
    end loop;
end $$;

-- ---------------------------------------------------------------------------
-- 3. The views (002-006, 012): SELECT, listed by name.
--
-- Listed rather than `grant ... on all views in schema public`, the rule 018 states: a view
-- added later is opted in deliberately instead of silently readable by a role that was scoped
-- to the surface it shipped with. The migration test walks every `v_%` view and fails on one
-- that is not granted here, so a new view cannot be forgotten quietly. Each view is revoked from
-- the role before the grant: a view is a write target too (an updatable one takes
-- INSERT/UPDATE/DELETE through it), so `revoke ... from public` alone would leave a stray write
-- grant a hand edit or an older revision left behind alive on every re-run.
-- ---------------------------------------------------------------------------
do $$
declare
    view_name text;
begin
    foreach view_name in array array[
        'v_skill_pick_rates', 'v_ultimate_rates', 'v_card_rates', 'v_chose_instead',
        'v_win_loss_presence', 'v_run_overview', 'v_situational_matchup',
        'v_enemy_strategy', 'v_target_priority', 'v_roster_coverage',
        'v_wasted_resources', 'v_cohort_pick_rates', 'v_defeat_causes',
        'v_replayable_runs', 'v_flag_cohorts',
        'v_ops_ingest_daily', 'v_ops_versions', 'v_ops_storage_footprint',
        'v_ops_rate_limit_pressure'
    ] loop
        execute format('revoke all on public.%I from public', view_name);
        execute format('revoke all on public.%I from analytics_reader', view_name);
        execute format('grant select on public.%I to analytics_reader', view_name);
    end loop;
end $$;
