<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardUITest.gd` — `class_name CardUITest` extends `GdUnitTestSuite`

`111` lines · [back to the map](../../CODEBASE_MAP.md)

> Tests for CardUI's runtime card feedback: the delayed value-label refresh after a skill buff/debuff and the hostile (enemy-caused) red glow preset.

Constants:
- L7 `CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"`
- L10 `CRIMSON_MID: Color` — Mid colours of the OutlineGlow presets a hand card picks between.
- L11 `RUNETERRA_BLUE_MID: Color = Color(0.18, 0.70, 1.00)`

Public API:
- L40-52 `test_value_label_refreshes_after_runtime_value_change() -> void`
- L55-65 `test_unrelated_card_change_is_ignored() -> void`
- L68-87 `test_hostile_flash_uses_the_crimson_preset() -> void`
- L93-110 `test_glow_follows_the_frame_it_was_attached_to() -> void` — The glow is hung on a frame and told to follow it: attaching is what knows the frame, so the resize link is wired there and the glow never has to reach up for t…

Private:
- L14-20 `_make_card_ui`
- L23-30 `_glow_param`
- L33-37 `_glow_is_active`

Uses: Card, CardUI, OutlineGlow
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

