<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SettingsPopupStyleTest.gd` — `class_name SettingsPopupStyleTest` extends `GdUnitTestSuite`

`298` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the options window's shell to its scene and the shared HUD theme: the panel, the title, the tab strip and the four buttons are `HudSettings*` and `HudOpti…

Sections: Helpers · Theme variations · Scene furniture · Scene numbers

Constants:
- L11 `HUD_THEME: Theme`
- L12 `POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"`
- L13 `TAB_STATES: Array[String] = [`
- L16 `PAGE_TITLES: Array[String] = [`

Public API:
- L84-95 `test_every_settings_surface_is_square() -> void` — Every surface the window draws is square, like the pause menu and the bag window: the options window cannot read as a guest panel beside them.
- L100-114 `test_the_button_focus_box_matches_the_window_focus_ring() -> void` — The button focus ring the window used to attach in code is the theme's now, box for box; the variation carries nothing else, so the engine's own Button boxes st…
- L119-134 `test_the_panel_matches_the_panel_tokens() -> void` — The panel slab wears the palette tokens the retired `_apply_chrome` painted, at the 12 px padding the header and the pages sit inside.
- L138-144 `test_the_title_keeps_its_ink() -> void` — The title keeps the ink and the size the retired `_build_header` gave it.
- L150-175 `test_the_scene_owns_the_window_shell() -> void` — The window's fixed tree is the scene: the panel holds the header, the tab strip and the footer, the strip's six pages are named for their tabs, and the dropdown…
- L180-205 `test_every_bound_node_is_a_unique_name() -> void` — Every node the script binds is a `%Name` in the scene, so a rename cannot silently leave the window holding a null handle.
- L209-226 `test_the_scene_wears_the_settings_variations() -> void` — The scene wears the shared theme on its panel, its title, its tab strip and its four buttons.
- L233-293 `test_the_scene_carries_the_window_numbers() -> void` — The numbers the window fit, the tab navigation and the drag read off the scene are the ones the retired builders wrote: the separations, the scroll flags, the b…

Private:
- L22-29 `_max_radius`
- L32-38 `_popup`
- L41-45 `_child_names`
- L48-53 `_child_names_of`
- L56-59 `_node`
- L62-78 `_same_box`

Uses: HotkeysTabView, SettingsPopup, UiLayers, UiPalette
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres, res://Scenes/HUD/SettingsPopup.tscn

