<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventorySidebar.gd` — `class_name InventorySidebar` extends `Control`

`237` lines · [back to the map](../../../CODEBASE_MAP.md)

> The bag window's left rail: Crafting and Squad Bonus folded into drawers that open over the main area, so the grid and the item viewer never reflow when one ope…

Sections: Signals · Enums · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L17 `enum Section` = NONE, CRAFT, BONUS

Signals:
- L12 `section_changed(section: int)` — The rail switched section, so the window can dim what the drawer covers.

Constants:
- L21 `RAIL_WIDTH: float = 56.0`
- L22 `DRAWER_WIDTH: float = 300.0`
- L23 `TAB_HEIGHT: float = 32.0`
- L24 `RAIL_PAD: int = 3`
- L25 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(24.0, 22.0)`
- L26 `TAB_FONT_SIZE: int = 10`
- L27 `TITLE_FONT_SIZE: int = 13`
- L29 `KEY_CRAFT: String = "ui.inventory.sidebar.craft"`
- L30 `SOURCE_CRAFT: String = "Craft"`
- L31 `KEY_BONUS: String = "ui.inventory.sidebar.bonus"`
- L32 `SOURCE_BONUS: String = "Bonus"`
- L33 `KEY_BONUS_TITLE: String = "ui.inventory.section.bonus"`
- L34 `SOURCE_BONUS_TITLE: String = "SQUAD BONUS"`
- L35 `KEY_CLOSE: String = "ui.inventory.close"`
- L36 `SOURCE_CLOSE: String = "Close"`

State:
- L41 `craft_button: Button` — The rail's two tabs and the drawer they open, exposed so tooling can press the real controls.
- L42 `bonus_button: Button`
- L43 `close_button: Button`
- L44 `drawer: PanelContainer`
- L46 `bench_view: InventoryBenchView` — The two views the drawers carry, kept alive so switching sections never rebuilds a view.
- L47 `bonus_view: InventoryBonusView`
- L51 `_rail: PanelContainer`
- L52 `_title: Label`
- L53 `_scroll: ScrollContainer`
- L54 `_views: VBoxContainer`
- L55 `_section: int = Section.NONE`

Public API:
- L73-76 `setup(run: GameState) -> void` — Binds both views to `run` and redraws them.
- L80-83 `refresh() -> void` — Redraws the drawer's views from the bag as it stands.
- L87-88 `toggle_section(section: int) -> void` — Opens the drawer for `section`, or closes it when it is the one already open.
- L92-100 `open_section(section: int) -> void` — Opens `section`'s drawer. `Section.NONE` closes the drawer and leaves the views alive.
- L104-105 `close_drawer() -> void` — Closes the drawer.
- L109-110 `active_section() -> int` — The section the drawer is showing, or `Section.NONE`.
- L114-115 `is_drawer_open() -> bool` — True while a drawer is on screen.

Private:
- L59-63 `_init`
- L66-68 `_ready`
- L120-165 `_build`
- L168-186 `_build_header`
- L189-200 `_tab_button`
- L203-209 `_place_nodes`
- L212-218 `_apply`
- L221-226 `_style_tab`
- L229-235 `_refresh_title`

Uses: GameState, InventoryBenchView, InventoryBonusView, InventoryItemVisuals
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryStyleTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryScreenFit.gd
Loads: —

