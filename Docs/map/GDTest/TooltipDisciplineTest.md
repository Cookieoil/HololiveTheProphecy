<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipDisciplineTest.gd` — `class_name TooltipDisciplineTest` extends `GdUnitTestSuite`

`132` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the authoring rule in `.cline/rules/ui.md`: a tooltip is earned, and the chrome a player already reads never explains itself again. Two halves. The delay…

Sections: Constants · Harness · The delay a hidden-state tip earns · The chrome that explains itself

Constants:
- L12 `SCENE_PATH: String`
- L13 `SETTINGS_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"`
- L16 `GENERAL_DIR: String = "user://_tooltip_discipline_general"` — The General page's records, pointed at a folder this suite never creates, so a setting stored on the machine running the gate never reaches a battle these tests…
- L19 `CHROME_LABELS: Array[String] = [` — Buttons whose word is the whole story: the window's footer, a close key or the plate that hands the turn over carries no slab.

Public API:
- L26-27 `after_test() -> void`
- L60-70 `test_a_hidden_state_tip_never_waits_the_relaxed_stop() -> void`
- L73-78 `test_the_instant_stop_opens_every_tip_at_once() -> void`
- L83-108 `test_a_labelled_control_never_explains_itself_twice() -> void`
- L113-130 `test_the_plates_carry_only_the_tip_with_a_rule_behind_it() -> void` — The two plates at the bottom of the hand: the visible word carries the action, so only the one with a rule behind it (Convert's action-for-merge trade) keeps a…

Private:
- L30-37 `_make_control`
- L41-55 `_label_repeats`

Uses: AccessibilitySettings, AudioSettings, BattleScene, EndTurnButton, GraphicsSettings, HotkeySettings, HudTooltipOverlay, SettingsPopup, TooltipProfile, TooltipSettings
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Scenes/HUD/SettingsPopup.tscn

