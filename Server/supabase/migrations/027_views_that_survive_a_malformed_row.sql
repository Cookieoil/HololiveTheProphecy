-- A malformed payload must not be able to take a view down.
--
-- The ingest bounds what it stores - body size, event count, JSON size and depth, NUL bytes,
-- unpaired surrogates, and the range of an int/real/timestamptz column - but it cannot know
-- the *type* of every field inside `chosen_payload`, `offered_options` or `enemy_damage_json`,
-- because those three are opaque JSONB columns: `rows.ts` stores the shipped shape, it does
-- not re-validate it. The anon key ships inside the game client, so anyone can POST to the
-- endpoint: one request with `{"chosen": {"applied": "oops"}}` writes a row that is valid
-- JSONB and invalid input for every view that casts it.
--
-- That is the failure this migration removes, and it is worse than a bad number. A cast error
-- is raised when the view is *read*, not when the row is written, so
--
--   select * from v_skill_pick_rates;
--
-- answers `22P02: invalid input syntax for type boolean` from that moment on - for every
-- dashboard, scheduled report and ad-hoc query - until the row ages out of the 180-day
-- retention window or somebody finds it by hand. `22023` does the same through
-- `jsonb_array_elements` when the value is a scalar instead of an array.
--
-- Four shapes were unsafe, in ten views:
--
--   1. `(d.chosen_payload ->> 'applied')::boolean` - a non-boolean string or a number
--      (`"1.5"`, `"oops"`, `2`) raises 22P02. Replaced with `-> 'applied' = 'true'::jsonb`,
--      a jsonb comparison that cannot fail: it answers false for `"yes"`, `1`, `"true"` and
--      for a payload that is not an object, true only for the JSON boolean. The client
--      writes a JSON boolean, so that literal is the whole of what the ingest means by
--      "applied"; `"applied": 1`, which `::boolean` used to accept, is not evidence and now
--      reads as not applied. (`->>` would have been a trap here: it strips the quotes, so
--      the *string* `"true"` compares equal to the boolean's text.)
--   2. `(... ->> 'unused_actions')::int`, and `hp_lost` / `damage` / `enemy_roll` in
--      `v_situational_matchup` - the same cast with the same outcome, plus 22003 for a value
--      past the int range. Replaced with a regex-guarded cast that answers 0 for anything
--      that is not 1-9 digits, the "unreadable -> absent" rule `rows.ts` applies on write.
--      The regex alone is not enough: `->>` strips the quotes, so a JSON *string* `"42"`
--      reads as 42 - the same trap as `applied` above - and `jsonb_typeof` is the test that
--      tells a number from a string. The client writes every one of these as a JSON number
--      (`Managers/TelemetryManager.gd`), so the gate drops only what no client sends.
--   3. `jsonb_array_elements(coalesce(x, '[]'::jsonb))` - `coalesce` only covers a NULL, so a
--      scalar or an object raises 22023 (`cannot extract elements from a scalar`). Replaced
--      with a `jsonb_typeof(...) = 'array'` guard, the one test that describes what the call
--      needs. An element that passes the array guard but is not an object is gated too: the
--      extraction operators answer NULL rather than raising, so without that a string inside
--      a real array becomes a hit with a NULL enemy or a candidate with no unit id.
--   4. `jsonb_object_keys(flags)` in `v_flag_cohorts` - 22023 again, when `flags` is an array
--      or a scalar. `rows.ts` guards the column to an object, but it is a plain `jsonb`, and
--      the service-role RPC casts whatever a direct caller sent, so the view has no such
--      guarantee. Guarded by the same `jsonb_typeof` test.
--
-- Three of them also gain an `applied` predicate they were missing: 002 read a rejected
-- `cast_ultimate` as a cast and a rejected merge as a merge, which
-- Tools/analyze_telemetry.py has never done (`if applied and dtype == "cast_ultimate"`).
-- 006's whole purpose is that the hosted views and the local report agree, so the two move
-- together here.
--
-- Every view keeps its name, its columns, their order and their types, so each is a
-- `create or replace` that a dashboard reads with no change. The lock-down -
-- security_invoker, the API-role revokes, the reader grants - is re-stated afterwards rather
-- than assumed, because a replacement view keeps its ACL but not its reloptions: without a
-- `WITH (security_invoker = true)` clause the option is gone and the view runs as its owner
-- again (section 6 carries the measured behaviour).
--
-- Apply with: `supabase db push` (or `psql -f 027_views_that_survive_a_malformed_row.sql`).

-- ---------------------------------------------------------------------------
-- 1. The three "how often was this chosen" views.
--
-- JSONB comparison for `applied` throughout, and the rejected-ultimate / rejected-merge
-- branch added to `v_ultimate_rates` and `v_card_rates.merged`.
-- ---------------------------------------------------------------------------
create or replace view v_skill_pick_rates as
select
    s.skill_id,
    count(*)                                                          as offered,
    count(*) filter (
        where d.decision_type = 'play_card'
          and d.chosen_payload ->> 'skill_id' = s.skill_id
          and d.chosen_payload -> 'applied' = 'true'::jsonb
    )                                                                 as picked,
    round(
        count(*) filter (
            where d.decision_type = 'play_card'
              and d.chosen_payload ->> 'skill_id' = s.skill_id
              and d.chosen_payload -> 'applied' = 'true'::jsonb
        )::numeric / nullif(count(*), 0), 4
    )                                                                 as pick_rate,
    avg(d.thinking_time_ms) filter (where d.decision_type = 'play_card') as avg_thinking_ms,
    count(distinct d.run_id)                                          as runs
from telemetry_decisions d
join telemetry_runs r on r.run_id = d.run_id
cross join lateral unnest(d.offered_skills) as s(skill_id)
where not r.was_debug_tainted
  and not r.is_debug_build
group by 1;

create or replace view v_ultimate_rates as
select
    u.ultimate_id,
    count(*)                                                          as offered,
    count(*) filter (where d.decision_type = 'cast_ultimate'
                       and d.chosen_payload ->> 'ultimate_skill_id' = u.ultimate_id
                       and d.chosen_payload -> 'applied' = 'true'::jsonb)
                                                                      as cast,
    round(
        count(*) filter (where d.decision_type = 'cast_ultimate'
                           and d.chosen_payload ->> 'ultimate_skill_id' = u.ultimate_id
                           and d.chosen_payload -> 'applied' = 'true'::jsonb)::numeric
        / nullif(count(*), 0), 4
    )                                                                 as cast_rate
from telemetry_decisions d
join telemetry_runs r on r.run_id = d.run_id
cross join lateral unnest(d.ready_ultimate_skills) as u(ultimate_id)
where not r.was_debug_tainted
  and not r.is_debug_build
group by 1;

create or replace view v_card_rates as
select
    k.card_key,
    count(*)                                                          as in_hand,
    count(*) filter (where d.decision_type = 'play_card'
                       and d.chosen_payload -> 'card' ->> 'key' = k.card_key
                       and d.chosen_payload -> 'applied' = 'true'::jsonb)
                                                                      as played,
    count(*) filter (where d.decision_type = 'merge_cards'
                       and d.chosen_payload -> 'applied' = 'true'::jsonb
                       and (d.chosen_payload -> 'card_a' ->> 'key' = k.card_key
                            or d.chosen_payload -> 'card_b' ->> 'key' = k.card_key))
                                                                      as merged,
    round(
        count(*) filter (where d.decision_type = 'play_card'
                           and d.chosen_payload -> 'card' ->> 'key' = k.card_key
                           and d.chosen_payload -> 'applied' = 'true'::jsonb)::numeric
        / nullif(count(*), 0), 4
    )                                                                 as play_rate
from telemetry_decisions d
join telemetry_runs r on r.run_id = d.run_id
cross join lateral unnest(d.offered_card_keys) as k(card_key)
where not r.was_debug_tainted
  and not r.is_debug_build
group by 1;

-- ---------------------------------------------------------------------------
-- 2. What was chosen instead, and the win/loss lift.
--
-- `v_chose_instead` answers "healer_1 was offered and passed over - so what happened?"
-- The rejected-ultimate branch is new (a rejected cast now reads as its own action, the way
-- `Tools/analyze_telemetry.py` has always counted it), the `end_turn` branch gained the
-- `applied` predicate the report has always applied before reading `unused_actions`, and its
-- int is the regex-guarded one. `v_win_loss_presence` is 026's definition with only the
-- `applied` predicate swapped for the jsonb comparison.
-- ---------------------------------------------------------------------------
create or replace view v_chose_instead as
select
    s.skill_id                                                        as offered_skill,
    case
        when d.decision_type = 'play_card'
             and d.chosen_payload -> 'applied' = 'true'::jsonb
            then 'play:' || coalesce(d.chosen_payload ->> 'skill_id', 'unknown')
        when d.decision_type = 'cast_ultimate'
             and d.chosen_payload -> 'applied' = 'true'::jsonb
            then 'ultimate:' || coalesce(d.chosen_payload ->> 'ultimate_skill_id', 'unknown')
        when d.decision_type = 'end_turn'
             and d.chosen_payload -> 'applied' = 'true'::jsonb
             and case when jsonb_typeof(d.chosen_payload -> 'unused_actions') = 'number'
                       and (d.chosen_payload ->> 'unused_actions') ~ '^[0-9]{1,9}$'
                      then (d.chosen_payload ->> 'unused_actions')::int else 0 end > 0
            then 'end_turn_with_actions'
        else d.decision_type
    end                                                               as instead_action,
    count(*)                                                          as times
from telemetry_decisions d
join telemetry_runs r on r.run_id = d.run_id
cross join lateral unnest(d.offered_skills) as s(skill_id)
where not r.was_debug_tainted
  and not r.is_debug_build
  and not (d.decision_type = 'play_card'
           and d.chosen_payload ->> 'skill_id' = s.skill_id
           and d.chosen_payload -> 'applied' = 'true'::jsonb)
group by 1, 2;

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
      and d.chosen_payload -> 'applied' = 'true'::jsonb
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
-- 3. The two views that expand a JSONB array.
--
-- `jsonb_array_elements` is reached through a `jsonb_typeof(...) = 'array'` guard, so a
-- scalar or an object at either level contributes no rows instead of raising 22023 - and
-- each element is gated on `jsonb_typeof(...) = 'object'`, so a string inside a real array
-- is not counted as a hit with a NULL enemy (the extraction operators answer NULL rather
-- than raising, so without that gate it would be a junk row, not a crash). The three
-- counters `v_situational_matchup` reads are regex-guarded, number-typed casts, so a string,
-- a float or a hostile number there is a 0 rather than a 22P02.
--
-- `hp_lost` and `damage` are gated to non-negative digits: `Core/Unit.gd:147` returns 0 for
-- an `amount` of 0 or less, so neither can legitimately be negative, and a hostile row must
-- not be able to subtract a billion from the total. `enemy_roll` keeps its sign, because
-- `Core/EnemyIntent.gd:52` runs it through `hooks.evaluate` - a signed modifier pipeline -
-- so clamping it would silently rewrite a real value the day a roll modifier ships.
--
-- `v_target_priority` asks "was this candidate picked" with `exists`, not a join: a `picked`
-- array may repeat a unit, and a join would emit one row per repeat, multiplying that
-- candidate's `offered` and `picked` counts by the length of the list. `p ->> 'unit_id' is
-- not null` drops an element that is an object but names nobody, which no target row can
-- represent (a NULL id also matches nothing in `picked`, where NULL = NULL is NULL).
-- ---------------------------------------------------------------------------
create or replace view v_situational_matchup as
select
    t.active_enemy_ids,
    row ->> 'enemy_unit_id'                                            as enemy_unit_id,
    row ->> 'enemy_skill_id'                                           as enemy_skill_id,
    t.player_skills_used,
    count(*)                                                           as hits,
    sum(parsed.hp_lost)                                                as hp_lost,
    sum(parsed.damage)                                                 as damage,
    avg(parsed.enemy_roll)                                             as avg_enemy_roll
from telemetry_turns t
join telemetry_runs r on r.run_id = t.run_id
cross join lateral jsonb_array_elements(
    case when jsonb_typeof(t.enemy_damage_json) = 'array' then t.enemy_damage_json
         else '[]'::jsonb end
) as row
cross join lateral (
    select
        case when jsonb_typeof(row -> 'hp_lost') = 'number'
              and (row ->> 'hp_lost') ~ '^[0-9]{1,9}$'
             then (row ->> 'hp_lost')::int else 0 end                     as hp_lost,
        case when jsonb_typeof(row -> 'damage') = 'number'
              and (row ->> 'damage') ~ '^[0-9]{1,9}$'
             then (row ->> 'damage')::int else 0 end                      as damage,
        case when jsonb_typeof(row -> 'enemy_roll') = 'number'
              and (row ->> 'enemy_roll') ~ '^-?[0-9]{1,9}$'
             then (row ->> 'enemy_roll')::int else 0 end                  as enemy_roll
) as parsed
where not r.was_debug_tainted
  and not r.is_debug_build
  and jsonb_typeof(row) = 'object'
  and row ->> 'enemy_unit_id' is not null
group by 1, 2, 3, 4;

create or replace view v_target_priority as
select
    p ->> 'unit_id'                                                    as candidate_unit_id,
    count(*)                                                           as offered,
    count(*) filter (where picked.was_picked)                          as picked,
    round(count(*) filter (where picked.was_picked)::numeric
          / nullif(count(*), 0), 4)                                   as pick_rate
from telemetry_decisions d
join telemetry_runs r on r.run_id = d.run_id
cross join lateral jsonb_array_elements(
    case when jsonb_typeof(d.offered_options -> 'sub_prompts') = 'array'
         then d.offered_options -> 'sub_prompts' else '[]'::jsonb end
) as prompt
cross join lateral jsonb_array_elements(
    case when jsonb_typeof(prompt -> 'candidates') = 'array'
         then prompt -> 'candidates' else '[]'::jsonb end
) as p
left join lateral (
    select exists (
        select 1
        from jsonb_array_elements(
            case when jsonb_typeof(prompt -> 'picked') = 'array'
                 then prompt -> 'picked' else '[]'::jsonb end
        ) as p2
        where jsonb_typeof(p2) = 'object'
          and p2 ->> 'unit_id' = p ->> 'unit_id'
    ) as was_picked
) as picked on true
where not r.was_debug_tainted
  and not r.is_debug_build
  and prompt ->> 'prompt' = 'pick_target'
  and jsonb_typeof(p) = 'object'
  and p ->> 'unit_id' is not null
group by 1;

-- ---------------------------------------------------------------------------
-- 4. Roster coverage and the experience cohort.
--
-- Both read `applied` and nothing else from the payload, so they only need the jsonb
-- comparison - but they are part of the same ten, and a view nobody re-stated is the one
-- that drifts.
-- ---------------------------------------------------------------------------
create or replace view v_roster_coverage as
with lineups as (
    select
        r.balance_hash,
        r.run_id,
        unnest(r.ally_lineup) as ally_id
    from telemetry_runs r
    where not r.was_debug_tainted
      and not r.is_debug_build
      and not r.abandoned
)
select
    l.ally_id,
    count(*)                                                          as runs_in_lineup,
    count(*) filter (where used.was_used)                              as runs_used,
    round(count(*) filter (where used.was_used)::numeric / nullif(count(*), 0), 4)
                                                                      as coverage
from lineups l
left join lateral (
    select exists (
        select 1 from telemetry_decisions d
        where d.run_id = l.run_id
          and d.chosen_payload -> 'applied' = 'true'::jsonb
          and coalesce(d.chosen_payload ->> 'target_ally_id',
                       d.chosen_payload ->> 'caster_id') = l.ally_id
    ) as was_used
) as used on true
group by 1;

create or replace view v_cohort_pick_rates as
select
    case when coalesce(r.player_run_number, 0) <= 3 then 'new' else 'veteran' end as cohort,
    s.skill_id,
    count(*)                                                          as offered,
    count(*) filter (
        where d.decision_type = 'play_card'
          and d.chosen_payload ->> 'skill_id' = s.skill_id
          and d.chosen_payload -> 'applied' = 'true'::jsonb
    )                                                                 as picked,
    round(count(*) filter (
        where d.decision_type = 'play_card'
          and d.chosen_payload ->> 'skill_id' = s.skill_id
          and d.chosen_payload -> 'applied' = 'true'::jsonb
    )::numeric / nullif(count(*), 0), 4)                              as pick_rate
from telemetry_decisions d
join telemetry_runs r on r.run_id = d.run_id
cross join lateral unnest(d.offered_skills) as s(skill_id)
where not r.was_debug_tainted
  and not r.is_debug_build
  and not r.abandoned
group by 1, 2;

-- ---------------------------------------------------------------------------
-- 5. The flag cohorts.
--
-- 005's definition with one change: `jsonb_object_keys` is called on the flags object itself
-- or on `{}`, never on a value it would reject. An empty object and an unreadable one both
-- yield no cohort row, which is the rule 003 already states for a run with no flags - such a
-- run is the "off" side of every comparison, not a row of its own and not a failed view.
-- ---------------------------------------------------------------------------
create or replace view v_flag_cohorts as
with clean as (
    select
        run_id,
        balance_hash,
        victory,
        jsonb_object_keys(
            case when jsonb_typeof(flags) = 'object' then flags else '{}'::jsonb end
        ) as flag
    from telemetry_runs
    where not is_debug_build
      and not was_debug_tainted
      and not abandoned
      and victory is not null
),
per_balance as (
    select balance_hash,
           count(*)                        as runs_all,
           count(*) filter (where victory) as wins_all
    from telemetry_runs
    where not is_debug_build
      and not was_debug_tainted
      and not abandoned
      and victory is not null
    group by balance_hash
)
select
    c.flag                                          as flag,
    c.balance_hash                                  as balance_hash,
    count(*)                                        as runs_on,
    count(*) filter (where c.victory)               as wins_on,
    b.runs_all - count(*)                           as runs_off,
    b.wins_all - count(*) filter (where c.victory)  as wins_off,
    round(100.0 * (count(*) filter (where c.victory))
          / nullif(count(*), 0), 1)                  as win_rate_on,
    round(100.0 * (b.wins_all - (count(*) filter (where c.victory)))
          / nullif(b.runs_all - count(*), 0), 1)     as win_rate_off
from clean c
-- `is not distinct from` so a run with no balance row still finds its own cohort.
join per_balance b on b.balance_hash is not distinct from c.balance_hash
group by c.flag, c.balance_hash, b.runs_all, b.wins_all
order by c.flag, c.balance_hash;

-- ---------------------------------------------------------------------------
-- 6. Re-state the lock-down on all ten.
--
-- This block is load-bearing rather than belt-and-braces: a `create or replace view` keeps
-- the view's ACL but drops its reloptions, so without it the ten would come back running as
-- their owner - and an owner bypasses RLS, which is exactly the hole 008 closed. (Measured on
-- PostgreSQL 19: the `reloptions` column of `pg_class` is NULL after a replace that omits the
-- `WITH` clause. The gate's own section 1b catches a view that loses `security_invoker`.)
-- Stating the revokes and the reader grants beside it is what 008/012/022/023/026 do, and it
-- means a stray write grant a hand edit left behind is stripped instead of inherited. Guarded
-- so the chain still applies to a plain PostgreSQL with neither `anon` nor `authenticated`.
-- ---------------------------------------------------------------------------
do $$
declare
    view_name  text;
    invoker_ok boolean := current_setting('server_version_num')::int >= 150000;
begin
    foreach view_name in array array[
        'v_skill_pick_rates', 'v_ultimate_rates', 'v_card_rates', 'v_chose_instead',
        'v_win_loss_presence', 'v_situational_matchup', 'v_target_priority',
        'v_roster_coverage', 'v_cohort_pick_rates', 'v_flag_cohorts'
    ] loop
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
            execute format('revoke all on public.%I from service_role', view_name);
            execute format('grant select on public.%I to service_role', view_name);
        end if;
        if exists (select 1 from pg_roles where rolname = 'analytics_reader') then
            execute format('revoke all on public.%I from analytics_reader', view_name);
            execute format('grant select on public.%I to analytics_reader', view_name);
        end if;
    end loop;
end $$;

