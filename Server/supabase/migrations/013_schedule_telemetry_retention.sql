-- Schedule the retention sweep.
--
-- 011 built the prune and left it unscheduled, and the runbook told a maintainer to create the
-- job by hand in the SQL editor. A schedule that lives only in a runbook is one nobody applies:
-- the store then grows unbounded and silently until the quota alert fires, and nothing in the
-- repository records whether it was ever done. This migration is the missing half - it creates
-- the `telemetry-retention` job that runs `prune_telemetry_data` daily, so a fresh deploy is
-- bounded without anyone remembering to.
--
-- pg_cron is a Supabase-managed extension and has to be enabled for the project first
-- (Dashboard -> Database -> Extensions -> pg_cron). A plain PostgreSQL - the migration test, a
-- self-hosted deploy - has neither the extension nor the `cron` schema, so this file is then a
-- no-op that prints a notice instead of failing the whole chain, the same way 008/009/010 guard
-- the API roles that need not exist. Enabling pg_cron *after* this migration has run does not
-- re-run it (a migration applies once), so Server/OPS_RUNBOOK.md section 1 carries the
-- one-liner for that case.
--
-- The job runs as the role that created it - the role `supabase db push` connects as, which on
-- Supabase is `postgres`, the owner of the telemetry tables. `prune_telemetry_data` is
-- `security invoker` (011), so it acts with exactly that role's privileges and no more.
--
-- Apply with: supabase db push   (or psql -f 013_schedule_telemetry_retention.sql)

do $do$
declare
    v_job_id bigint;
begin
    if not exists (select 1 from pg_extension where extname = 'pg_cron') then
        raise notice 'pg_cron is not installed: telemetry retention is NOT scheduled (enable pg_cron, then see Server/OPS_RUNBOOK.md section 1)';
        return;
    end if;

    -- Idempotent, so re-applying this file cannot leave two sweeps racing over the same
    -- tables: clear any job of this name first (the one the runbook used to have a maintainer
    -- create by hand, or an earlier application of this file). Deleting from `cron.job` is the
    -- documented way to remove a job, and the table's own trigger invalidates the background
    -- worker's cache, so the schedule below takes effect immediately.
    delete from cron.job where jobname = 'telemetry-retention';

    v_job_id := cron.schedule('telemetry-retention', '0 3 * * *',
                              'select public.prune_telemetry_data();');

    raise notice 'telemetry retention scheduled as cron job % (daily at 03:00)', v_job_id;
end
$do$;
