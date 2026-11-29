<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardFlashPolicyTest.gd` — `class_name CardFlashPolicyTest` extends `GdUnitTestSuite`

`105` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in *who caused it* when the game reveals hand cards it picked on its own: - an enemy acting on the player's hand flashes hostile (crimson) - the player's…
- L12 `class RecordingUI extends GameUI` (members are not indexed)

Public API:
- L54-65 `test_enemy_auto_pick_flashes_hostile() -> void`
- L68-76 `test_enemy_auto_pick_with_empty_hand_does_not_flash() -> void`
- L79-90 `test_enemy_effect_flash_is_hostile() -> void`
- L93-104 `test_player_effect_flash_is_friendly() -> void`

Private:
- L23-37 `_make_manager`
- L40-41 `_recorder`
- L44-47 `_make_enemy`
- L50-51 `_accept_all`

Uses: Card, EnemyIntent, GameManager, GameState, GameUI, SkillContext, Unit, UnitData
Used by: —
Loads: —

