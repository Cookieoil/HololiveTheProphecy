<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PileViewerStyleTest.gd` — `class_name PileViewerStyleTest` extends `GdUnitTestSuite`

`315` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the pile viewer's furniture to its scene and the shared HUD theme: the window panel, the three labels and the tab strip are `HudPileViewer*` and `HudOptio…

Sections: Helpers · Theme variations · Scene furniture · Grid fit

Constants:
- L10 `HUD_THEME: Theme`
- L11 `POPUP_SCENE_PATH: String = "res://Scenes/HUD/PileViewerPopup.tscn"`
- L12 `TAB_STATES: Array[String] = [`

Public API:
- L81-92 `test_every_pile_viewer_surface_is_square() -> void` — Every surface the viewer draws is square, like `PauseMenuOverlay` and the bag window: the viewer cannot read as a guest panel beside them.
- L97-112 `test_the_tabs_variation_matches_the_options_chrome_helper() -> void` — The strip the theme carries is the one the options helper painted: the same five boxes and the same side margin, so a surface that moves off the helper keeps it…
- L117-128 `test_the_window_panel_matches_the_panel_tokens() -> void` — The window slab still wears the palette tokens the retired `_panel_box` painted, at the border width and the 14 px padding the header and the grid sit inside.
- L132-150 `test_the_labels_keep_their_ink() -> void` — The three header labels keep the ink and the sizes the retired `_make_label` calls gave them.
- L158-187 `test_the_scene_owns_the_viewer_furniture() -> void` — The viewer's fixed tree is the scene: the backdrop behind the centred panel, the header and footer rows around the tab strip, and each page holding its own sort…
- L192-219 `test_every_bound_node_is_a_unique_name() -> void` — Every node the script binds is a `%Name` in the scene, so a rename cannot silently leave the viewer holding a null handle.
- L223-239 `test_the_scene_wears_the_pile_viewer_variations() -> void` — The scene wears the shared theme on its panel, its three labels and its tab strip.
- L247-310 `test_the_scene_carries_the_viewer_numbers() -> void` — The numbers the grid fit and the pointer handlers read off the scene are the ones the retired builders wrote: the separations, the grid metrics, the scroll and…

Private:
- L18-25 `_max_radius`
- L28-34 `_popup`
- L37-41 `_child_names`
- L44-49 `_child_names_of`
- L52-55 `_node`
- L58-74 `_same_box`

Uses: HudOptionsChrome, PileViewerPopup, UiPalette
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres, res://Scenes/HUD/PileViewerPopup.tscn

