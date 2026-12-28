<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryStyleTest.gd` — `class_name InventoryStyleTest` extends `GdUnitTestSuite`

`391` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the bag window's furniture to its scene and the shared HUD theme: the window panel, the wells, the rail, the drawer, the segment switch and the heading ba…

Sections: Helpers · Theme variations · Scene furniture · Screen fit

Constants:
- L11 `HUD_THEME: Theme`
- L12 `POPUP_SCENE_PATH: String = "res://Scenes/HUD/InventoryPopup.tscn"`

Public API:
- L68-92 `test_every_inventory_surface_is_square() -> void` — Every surface the window draws is square, like `PauseMenuOverlay` and the unit frame: the bag cannot read as a guest panel beside them.
- L97-108 `test_the_window_panel_matches_the_panel_tokens() -> void` — The window's own slab still wears the shared panel palette token, at the border width the screen fit reserves for the frame.
- L113-124 `test_the_grid_well_keeps_its_tokens() -> void` — The grid well keeps the fill, the border and the padding the grid carries, so its cells keep the size the screen fit measured for them.
- L129-191 `test_the_inventory_boxes_keep_their_tokens() -> void` — Every box the inventory views wear keeps the tokens the retired chrome painted: the rail, the drawer, the two inspector wells, the drop well, the segment switch…
- L196-212 `test_the_heading_bands_keep_their_tones() -> void` — The heading bands keep their fill, their bottom rule and their insets; the band's label keeps the 13 px band ink.
- L216-230 `test_the_header_labels_keep_their_ink() -> void` — The three header labels keep the ink and the sizes `InventoryItemVisuals.label` gave them.
- L237-260 `test_the_scene_owns_the_window_furniture() -> void` — The window's fixed tree is the scene: the backdrop behind the centred panel, the held piece on top of both, and the header and body columns the script reads bac…
- L265-297 `test_every_bound_node_is_a_unique_name() -> void` — Every node the script binds is a `%Name` in the scene, so a rename cannot silently leave the window holding a null handle.
- L301-320 `test_the_scene_wears_the_inventory_variations() -> void` — The scene wears the shared theme on its fixed surfaces and its three labels.
- L328-364 `test_the_scene_carries_the_screen_fit_numbers() -> void` — The numbers the screen fit and the pointer handlers read off the scene are the ones the retired builders wrote: the window's padding, the row and column separat…
- L369-388 `test_the_dimming_and_header_copy_keep_their_scene_values() -> void` — The backdrop and the drawer scrim keep the alphas that dim what lies behind the window, and the header's hint keeps the one clipped line the screen fit reserves…

Private:
- L16-23 `_max_radius`
- L26-32 `_popup`
- L35-39 `_child_names`
- L42-47 `_child_names_of`
- L50-53 `_node`
- L56-61 `_box`

Uses: InventoryScreenFit, InventorySidebar, UiPalette
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres, res://Scenes/HUD/InventoryPopup.tscn

