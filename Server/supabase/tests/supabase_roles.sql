-- The three API roles a hosted Supabase project already has, for the migration gate.
--
-- Why this file exists: migrations 008-021 state their privilege boundary inside
-- `if exists (select 1 from pg_roles where rolname = 'anon')` guards (and the same for
-- `authenticated` and `service_role`). On a plain PostgreSQL - which is exactly what the CI
-- migration gate and Tools/preflight.ps1 create - those guards are all false, so every
-- REVOKE and GRANT in the chain is a silent no-op and the gate can never see the boundary
-- it is supposed to protect.
--
-- That is not hypothetical: 018 exists because `service_role` was never granted anything on
-- the four tables from 001, so `ingest_telemetry_batch` (security invoker) failed every
-- batch with `42501 permission denied for table balance_versions`. It failed in production,
-- never in CI, because CI had no `service_role` to grant to.
--
-- Apply it **before** the migrations, so their guarded ACL blocks actually execute:
--   psql -v ON_ERROR_STOP=1 -d <scratch-db> -f Server/supabase/tests/supabase_roles.sql
-- then the migration chain, then Server/supabase/tests/migrations_test.sql, whose section 12
-- asserts the boundary these roles make visible.
--
-- Idempotent and never destructive: roles are cluster-level, so an existing one (a
-- developer's local `supabase start` cluster, say) is left exactly as it is and nothing is
-- ever dropped. `service_role` gets `bypassrls` to mirror production, where it is the role
-- the Edge Function connects as; `anon` and `authenticated` deliberately do not, because in
-- production RLS is what stops them.

do $$
declare
    role_name text;
begin
    foreach role_name in array array['anon', 'authenticated', 'service_role'] loop
        if exists (select 1 from pg_roles where rolname = role_name) then
            raise notice 'supabase_roles: % already exists, left as it is', role_name;
        elsif role_name = 'service_role' then
            execute 'create role service_role nologin bypassrls';
        else
            execute format('create role %I nologin', role_name);
        end if;
    end loop;
end $$;
