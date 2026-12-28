-- Re-establish the retention schedule when pg_cron was enabled after the chain ran.
--
-- 013 (and 016, which moved it to hourly) schedule the `telemetry-retention` job, and both are
-- deliberate no-ops where `pg_cron` is not installed. A migration applies once, so a project that
-- turned the extension on *later* - the order the Supabase dashboard makes easy, since the chain
-- is pushed by a deploy and the extension is a checkbox - keeps a correct health check and no job
-- for it to find: `retention_scheduled` fires `critical` on every poll, the store stays unbounded,
-- and the runbook's answer was for a maintainer to run a snippet by hand in the SQL editor.
--
-- This migration closes that loop the way the rest of the chain works: one more idempotent
-- statement that re-applies the schedule, so the next deploy heals a project that enabled pg_cron
-- late instead of leaving a red health poll nobody can silence from the repository.
--
-- It deliberately does NOT copy 013/016's `delete from cron.job` first step. pg_cron grants the
-- world `select` on that table and nothing else (pg_cron.sql: `GRANT SELECT ON cron.job TO
-- public`), so a deploy role that is not the job's owner - the hosted project's `postgres`, which
-- is what `supabase db push` connects as - cannot delete from it: the statement fails with
-- `permission denied for table job` (42501) and takes the whole chain down with it. 013/016 never
-- showed that, because they ran on this project while pg_cron was still off and returned before
-- touching the table. Scheduling by name is already idempotent (an existing job is left as it is),
-- so the delete was only ever a convenience.
--
-- The one thing the deploy role may still lack is `insert`: where that is refused the notice says
-- so instead of failing a migration over a job an operator can create once in the Dashboard's
-- Jobs UI (Integrations -> Cron) - and the health check stays red until it exists, which is the
-- honest reading of a store nobody sweeps.
--
-- Apply with: supabase db push   (or psql -f 028_ensure_telemetry_retention_is_scheduled.sql)

do $do$
declare
    v_job_id bigint;
begin
    if not exists (select 1 from pg_extension where extname = 'pg_cron') then
        raise notice 'pg_cron is not installed: nothing to schedule (enable pg_cron, then see Server/OPS_RUNBOOK.md section 1)';
        return;
    end if;

    if exists (select 1 from cron.job where jobname = 'telemetry-retention') then
        raise notice 'telemetry retention is already scheduled: leaving the existing job as it is';
        return;
    end if;

    begin
        v_job_id := cron.schedule('telemetry-retention', '0 * * * *',
                                  'select public.prune_telemetry_data();');
        raise notice 'telemetry retention scheduled as cron job % (hourly at :00)', v_job_id;
    exception
        when insufficient_privilege then
            raise notice 'the deploy role may not write cron.job (%) - create the telemetry-retention job once from the Dashboard Jobs UI (Integrations -> Cron) or the SQL editor, hourly at :00, running select public.prune_telemetry_data()', sqlerrm;
    end;
end
$do$;
