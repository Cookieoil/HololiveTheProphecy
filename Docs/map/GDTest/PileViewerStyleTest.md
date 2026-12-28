<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PileViewerStyleTest.gd` — `class_name PileViewerStyleTest` extends `GdUnitTestSuite`

`273` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the pile viewer's furniture to its scene and the shared HUD theme: the window panel, the three labels and the tab strip are `HudPileViewer*` and `HudOptio…

Sections: Helpers · Theme variations · Scene furniture · Grid fit

Constants:
- L10 `HUD_THEME: Theme`
- L11 `POPUP_SCENE_PATH: String = "res://Scenes/HUD/PileViewerPopup.tscn"`

Public API:
- L59-70 `test_every_pile_viewer_surface_is_square() -> void` — Every surface the viewer draws is square, like `PauseMenuOverlay` and the bag window: the viewer cannot read as a guest panel beside them.
- L75-86 `test_the_window_panel_matches_the_panel_tokens() -> void` — The window slab still wears the palette tokens the retired `_panel_box` painted, at the border width and the 14 px padding the header and the grid sit inside.
- L90-108 `test_the_labels_keep_their_ink() -> void` — The three header labels keep the ink and the sizes the retired `_make_label` calls gave them.
- L116-145 `test_the_scene_owns_the_viewer_furniture() -> void` — The viewer's fixed tree is the scene: the backdrop behind the centred panel, the header and footer rows around the tab strip, and each page holding its own sort…
- L150-177 `test_every_bound_node_is_a_unique_name() -> void` — Every node the script binds is a `%Name` in the scene, so a rename cannot silently leave the viewer holding a null handle.
- L181-197 `test_the_scene_wears_the_pile_viewer_variations() -> void` — The scene wears the shared theme on its panel, its three labels and its tab strip.
- L205-268 `test_the_scene_carries_the_viewer_numbers() -> void` — The numbers the grid fit and the pointer handlers read off the scene are the ones the retired builders wrote: the separations, the grid metrics, the scroll and…

Private:
- L15-22 `_max_radius`
- L25-31 `_popup`
- L34-38 `_child_names`
- L41-46 `_child_names_of`
- L49-52 `_node`

Uses: PileViewerPopup, UiPalette
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres, res://Scenes/HUD/PileViewerPopup.tscn

