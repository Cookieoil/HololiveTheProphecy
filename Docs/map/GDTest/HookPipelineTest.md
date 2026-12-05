<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HookPipelineTest.gd` — `class_name HookPipelineTest` extends `GdUnitTestSuite`

`466` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the modifier pipeline in `Core/Hooks/`: the number it has to return unchanged when nothing is installed, the three-pass order, the deterministic sort behi…

Sections: Fixtures · Helpers · The identity the pipeline has to be · The three passes · Deterministic order · Statuses as modifiers · A unit's value modifier feeds the dice · The reactive half · (+2 more)
- L11 `class FlatRelic extends CombatModifier` (members are not indexed)
- L27 `class CardValueRelic extends CombatModifier` (members are not indexed)
- L43 `class ScaleRelic extends CombatModifier` (members are not indexed)
- L59 `class CapRelic extends CombatModifier` (members are not indexed)
- L75 `class OrderProbe extends CombatModifier` (members are not indexed)
- L99 `class RecursiveRelic extends CombatModifier` (members are not indexed)
- L114 `class KillerRelic extends CombatModifier` (members are not indexed)
- L133 `class WitnessRelic extends CombatModifier` (members are not indexed)

Public API:
- L175-183 `test_with_nothing_installed_every_number_comes_back_unchanged() -> void`
- L186-190 `test_the_flag_off_path_is_the_number_it_shipped_with() -> void`
- L193-195 `test_an_unknown_kind_round_trips() -> void`
- L199-206 `test_flat_runs_before_multipliers_and_a_cap_runs_last() -> void`
- L209-213 `test_multipliers_stack_by_compounding() -> void`
- L216-220 `test_a_card_value_and_a_die_never_resolve_to_zero() -> void`
- L223-237 `test_the_trace_names_what_changed_the_number() -> void`
- L242-251 `test_modifiers_run_in_layer_order() -> void`
- L254-261 `test_priority_breaks_a_tie_inside_one_layer() -> void`
- L265-278 `test_a_status_definition_can_change_damage_taken() -> void`
- L281-292 `test_scale_per_stack_counts_the_stacks() -> void`
- L295-308 `test_a_zero_multiplier_is_an_immunity_not_a_no_op() -> void`
- L311-320 `test_a_shipped_status_changes_no_number() -> void`
- L324-330 `test_a_value_modifier_reaches_the_enemy_intent() -> void`
- L333-336 `test_the_intent_keeps_its_legacy_number_without_a_run_state() -> void`
- L339-344 `test_a_roll_never_resolves_below_one() -> void`
- L349-363 `test_observers_are_snapshotted_so_a_death_cannot_disturb_them() -> void`
- L366-372 `test_a_hook_chain_is_bounded() -> void`
- L375-387 `test_the_hook_payload_matches_the_event() -> void`
- L391-399 `test_a_relic_changes_a_played_skills_damage() -> void`
- L402-410 `test_the_same_skill_is_untouched_with_the_flag_off() -> void`
- L437-448 `test_a_card_value_modifier_reaches_the_tooltip_and_the_skill() -> void`
- L451-462 `test_the_card_value_is_untouched_with_the_flag_off() -> void`

Private:
- L148-155 `_unit`
- L158-162 `_board`
- L165-171 `_damage_block`
- L414-434 `_preview_board`

Uses: BattleSimulator, Card, CombatModifier, EffectBlock, EnemyIntent, GameState, HookEvent, HookPipeline, ModifierQuery, SkillContext, SkillContextFactory, SkillData, SkillEffect, SkillPreviewFormatter, StatusModifierAdapter, TelemetryManager, Unit, UnitData
Used by: —
Loads: —

