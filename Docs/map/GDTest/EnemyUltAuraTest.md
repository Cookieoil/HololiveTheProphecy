<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EnemyUltAuraTest.gd` — `class_name EnemyUltAuraTest` extends `GdUnitTestSuite`

`131` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the enemy Ultimate warning lifecycle. The crimson character aura and the Moxie orb preview both describe one *pending* roll, so neither may outlive the…

Constants:
- L9 `UNIT_UI_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"`
- L12 `CRIMSON_MID: Color` — Mid colours of the OutlineGlow presets (see OutlineGlow.apply_preset).
- L13 `RUNETERRA_BLUE_MID: Color = Color(0.18, 0.70, 1.00)`

Public API:
- L48-58 `test_orb_preview_is_spent_when_the_roll_lands_short() -> void`
- L61-76 `test_orb_preview_never_double_counts_into_a_false_ready_glow() -> void`
- L79-97 `test_aura_warns_before_the_roll_then_releases_on_the_cast() -> void`
- L100-111 `test_aura_drops_when_the_roll_lands_short() -> void`
- L114-130 `test_ally_highlights_are_never_rewritten_as_the_enemy_warning() -> void`

Private:
- L16-22 `_make_enemy`
- L25-29 `_make_orb`
- L32-38 `_make_unit_ui`
- L41-45 `_glow_param`

Uses: MoxieOrbUI, SkillData, Unit, UnitData, UnitUI
Used by: —
Loads: res://Scenes/BattleUnit/UnitUI.tscn

