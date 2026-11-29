<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EnemyUltAuraTest.gd` — `class_name EnemyUltAuraTest` extends `GdUnitTestSuite`

`134` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the enemy Ultimate warning lifecycle. The crimson character aura and the Moxie orb preview both describe one *pending* roll, so neither may outlive the…

Constants:
- L9 `UNIT_UI_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"`
- L12 `CRIMSON_MID: Color` — Mid colours of the OutlineGlow presets (see OutlineGlow.apply_preset).
- L13 `RUNETERRA_BLUE_MID: Color = Color(0.18, 0.70, 1.00) # RUNETERRA_BLUE`

Public API:
- L51-61 `test_orb_preview_is_spent_when_the_roll_lands_short() -> void`
- L64-79 `test_orb_preview_never_double_counts_into_a_false_ready_glow() -> void`
- L82-100 `test_aura_warns_before_the_roll_then_releases_on_the_cast() -> void`
- L103-114 `test_aura_drops_when_the_roll_lands_short() -> void`
- L117-133 `test_ally_highlights_are_never_rewritten_as_the_enemy_warning() -> void`

Private:
- L17-23 `_make_enemy`
- L26-30 `_make_orb`
- L33-39 `_make_unit_ui`
- L44-48 `_glow_param`

Uses: MoxieOrbUI, SkillData, Unit, UnitData, UnitUI
Used by: —
Loads: res://Scenes/BattleUnit/UnitUI.tscn

