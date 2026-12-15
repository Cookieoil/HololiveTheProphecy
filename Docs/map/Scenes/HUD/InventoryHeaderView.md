<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeaderView.gd` — `class_name InventoryHeaderView` extends `RefCounted`

`74` lines · [back to the map](../../../CODEBASE_MAP.md)

> The bag window's header: the title with the cells counter beside it, the state line under the two, and the close button at the window's right edge. Built here f…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L11 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L12 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L13 `TITLE_FONT_SIZE: int = 14`
- L14 `HINT_FONT_SIZE: int = 12`
- L15 `SMALL_FONT_SIZE: int = 10`
- L16 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`

State:
- L21 `header: HBoxContainer` — The band the window adds above its body.
- L23 `title_label: Label` — The labels the window writes to: the bag's name, the cells counter and the line under both.
- L24 `cells_label: Label`
- L25 `hint_label: Label`
- L27 `close_button: Button` — The X, left unconnected so the window owns the one handler that closes it.

Public API:
- L36-57 `build(title_text: String, hint_text: String, close_tooltip: String) -> Control` — Builds the band and leaves the close press to the caller, which is the one place that knows how the window shuts.

Private:
- L62-72 `_build_title_row`

Uses: DebugMenuPopup, InventoryItemVisuals, InventoryScreenFit
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

