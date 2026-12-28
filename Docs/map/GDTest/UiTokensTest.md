<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UiTokensTest.gd` — `class_name UiTokensTest` extends `GdUnitTestSuite`

`164` lines · [back to the map](../../CODEBASE_MAP.md)

> Pins the two UI tables so the promise each one makes in prose cannot drift: the band order `UiLayers` documents, the scene-owned CanvasLayers that have to match…

Constants:
- L7 `SCENE_PATH: String`
- L8 `OVERLAY_SCENE_PATH: String`
- L9 `HUD_THEME: Theme`

Public API:
- L12-31 `test_the_band_table_is_strictly_ordered() -> void`
- L34-43 `test_the_scene_layers_match_the_band_table() -> void`
- L46-52 `test_the_overlay_scene_layers_match_the_band_table() -> void`
- L55-63 `test_the_debug_palette_aliases_match_the_table() -> void`
- L66-76 `test_the_hotkeys_aliases_match_the_table() -> void`
- L79-81 `test_the_tooltip_aliases_match_the_table() -> void`
- L84-95 `test_the_row_variations_match_the_table() -> void`
- L98-115 `test_the_row_controls_match_the_control_tokens() -> void`
- L118-141 `test_the_segment_button_matches_the_quick_cast_chip() -> void`
- L144-150 `test_the_hud_theme_disabled_box_matches_the_table() -> void`

Private:
- L153-163 `_assert_states`

Uses: DebugMenuPopup, HotkeysTabView, HudTooltip, UiLayers, UiPalette
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Scenes/HUD/BattleOverlayController.tscn, res://Scenes/HUD/HudPanelTheme.tres

