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
-- late instead of leaving a red health poll nobody can silence from the repository. Re-running it
-- is harmless - the job is cleared by name first, exactly as 013/016 do, so no second sweep can
-- race the first over the same tables.
--
-- On a plain PostgreSQL (the migration test, a self-hosted deploy) it is the same no-op with the
-- same notice, so the chain still applies cleanly where there is no scheduler at all.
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

    delete from cron.job where jobname = 'telemetry-retention';

    v_job_id := cron.schedule('telemetry-retention', '0 * * * *',
                              'select public.prune_telemetry_data();');

    raise notice 'telemetry retention scheduled as cron job % (hourly at :00)', v_job_id;
end
$do$;
