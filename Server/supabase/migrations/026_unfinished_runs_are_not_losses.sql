-- A run that has not finished is neither a win nor a loss.
--
-- The ingest splits a run across batches (009): a `run_started` half, a `run_ended` half,
-- and a `{ run_id }` skeleton so a turn or a decision written in a later batch has a parent
-- to point at. Every row written before the end half arrives therefore has
-- `abandoned = false` (the table default) and `victory is null` - which is the permanent
-- state of a run whose client crashed mid-battle, and the temporary state of one whose
-- events are still queued.
--
-- Two views read `victory` as if it always arrived, and `null` fell through the
-- `case when ... then ... else ...` they use to score a run:
--
--   * `v_win_loss_presence` (002/006) counted the play in `casts`, in `raw_win_rate` and in
--     the stratum baseline as a *loss* (`case when victory then 1.0 else 0.0 end` answers
--     0.0 for null), while its `in_losses` filter (`where not l.victory`) excluded the same
--     play - so `matches` did not equal `in_wins + in_losses`, and the advantage-adjusted
--     lift was pulled down by every unfinished run in the window.
--   * `v_run_overview` counted the run in `finished_runs` and in `win_rate` as a loss, so a
--     patch that is 4 wins and 1 crash of 5 runs reported 60% instead of 80%.
--
-- `v_flag_cohorts` (005) already required `victory is not null` - a run with no result is
-- not evidence - and `v_defeat_causes` only counts an explicit `not victory`. These two
-- join them. `Tools/analyze_telemetry.py` applies the same rule in its win/loss sections,
-- and 006's whole purpose is that the report and the views agree.
--
-- Both views keep their columns, their order and their types, and both are `create or
-- replace`, so a dashboard reading either needs no change.
--
-- Apply with: `supabase db push` (or `psql -f 026_unfinished_runs_are_not_losses.sql`).

-- ---------------------------------------------------------------------------
-- 1. The win/loss presence, with the unfinished runs out of it.
--
-- 006's definition unchanged except for one predicate in `played`: a run whose
-- `run_ended` half never arrived carries no result, so it is not a stratum member, not a
-- baseline member, and not a `casts` count.
-- ---------------------------------------------------------------------------
create or replace view v_win_loss_presence as
with played as (
    select
        d.run_id,
        r.victory,
        d.decision_type,
        d.skill_id,
        d.chosen_payload -> 'card' ->> 'key' as card_key,
        d.chosen_payload ->> 'ultimate_skill_id' as ultimate_id,
        case
            when coalesce(d.ally_hp_pct_before, 0) >= 0.7
                 and coalesce(d.enemy_hp_pct_before, 0) <= 0.5 then 'winning'
            when coalesce(d.ally_hp_pct_before, 0) <= 0.4
                 or coalesce(d.threat_ratio_before, 0) >= 0.5 then 'desperate'
            else 'even'
        end as stratum
    from telemetry_decisions d
    join telemetry_runs r on r.run_id = d.run_id
    where not r.was_debug_tainted
      and not r.is_debug_build
      and not r.abandoned
      and r.victory is not null
      and coalesce((d.chosen_payload ->> 'applied')::boolean, false)
),
baselines as (
    select stratum, avg(case when victory then 1.0 else 0.0 end) as baseline
    from played group by 1
),
labelled as (
    select run_id, victory, stratum, 'skill:' || skill_id as choice from played
        where decision_type = 'play_card' and skill_id is not null
    union all
    select run_id, victory, stratum, 'ultimate:' || ultimate_id from played
        where decision_type = 'cast_ultimate' and ultimate_id is not null
    union all
    select run_id, victory, stratum, 'card:' || card_key from played
        where decision_type = 'play_card' and card_key is not null
)
select
    l.choice,
    count(*)                                                          as casts,
    avg(case when l.victory then 1.0 else 0.0 end)                    as raw_win_rate,
    avg((case when l.victory then 1.0 else 0.0 end) - b.baseline)     as advantage_adjusted_lift,
    count(distinct l.run_id)                                          as matches,
    count(distinct l.run_id) filter (where l.victory)                  as in_wins,
    count(distinct l.run_id) filter (where not l.victory)              as in_losses
from labelled l
join baselines b on b.stratum = l.stratum
group by 1;

-- ---------------------------------------------------------------------------
-- 2. The per-patch overview, with the same rule on its win rate.
--
-- `abandoned_runs` and `avg_abandon_wave` are untouched: quitting is still its own
-- outcome. What changes is `finished_runs` and the averages beside it - a run with no
-- result is not a finished run, so it is in neither the count nor the mean.
-- ---------------------------------------------------------------------------
create or replace view v_run_overview as
select
    r.balance_hash,
    r.game_version,
    count(*) filter (where not r.abandoned and r.victory is not null)   as finished_runs,
    count(*) filter (where r.abandoned)                                as abandoned_runs,
    avg(case when r.victory then 1.0 else 0.0 end)
        filter (where not r.abandoned and r.victory is not null)        as win_rate,
    avg(r.total_turns)
        filter (where not r.abandoned and r.victory is not null)        as avg_turns,
    avg(r.total_decisions)
        filter (where not r.abandoned and r.victory is not null)        as avg_decisions,
    avg(r.final_wave) filter (where r.abandoned)                       as avg_abandon_wave
from telemetry_runs r
where not r.was_debug_tainted
  and not r.is_debug_build
group by 1, 2;

-- ---------------------------------------------------------------------------
-- 3. Re-state the lock-down on both views.
--
-- `create or replace view` preserves the existing ACL and reloptions, but stating them
-- costs nothing and is what the chain does everywhere else (008/012/022/023/025): a view
-- is exactly the object a later hand edit makes readable again. Guarded so the chain still
-- applies to a plain PostgreSQL with neither `anon` nor `authenticated`.
-- ---------------------------------------------------------------------------
do $$
declare
    view_name  text;
    invoker_ok boolean := current_setting('server_version_num')::int >= 150000;
begin
    foreach view_name in array array['v_win_loss_presence', 'v_run_overview'] loop
        if invoker_ok then
            execute format('alter view public.%I set (security_invoker = true)', view_name);
        end if;
        execute format('revoke all on public.%I from public', view_name);
        if exists (select 1 from pg_roles where rolname = 'anon') then
            execute format('revoke all on public.%I from anon', view_name);
        end if;
        if exists (select 1 from pg_roles where rolname = 'authenticated') then
            execute format('revoke all on public.%I from authenticated', view_name);
        end if;
        if exists (select 1 from pg_roles where rolname = 'service_role') then
            execute format('grant select on public.%I to service_role', view_name);
        end if;
        if exists (select 1 from pg_roles where rolname = 'analytics_reader') then
            execute format('grant select on public.%I to analytics_reader', view_name);
        end if;
    end loop;
end $$;
