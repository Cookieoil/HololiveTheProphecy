<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SettingsRowStyleTest.gd` — `class_name SettingsRowStyleTest` extends `GdUnitTestSuite`

`135` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the record-backed options pages to the shared HUD theme: every row caption, readout, control, section band and speed stop the pages build wears a `HudRow*…

Constants:
- L11 `HUD_THEME: Theme`
- L12 `POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"`
- L13 `VARIATIONS: Dictionary = {`

Public API:
- L26-30 `test_every_row_variation_is_in_the_theme() -> void`
- L33-59 `test_the_live_pages_wear_the_row_variations() -> void`
- L62-79 `test_every_section_band_comes_from_the_theme() -> void`
- L82-99 `test_a_live_row_control_resolves_its_box_through_the_theme() -> void`
- L102-114 `test_the_display_revert_dialog_wears_the_theme() -> void`

Private:
- L117-126 `_mount`
- L129-134 `_label_with_text`

Uses: CanvasDropdown, DisplayRevertDialog, SettingsPopup, UiPalette
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres, res://Scenes/HUD/SettingsPopup.tscn

