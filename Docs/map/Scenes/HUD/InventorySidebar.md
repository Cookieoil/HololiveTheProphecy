<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventorySidebar.gd` — `class_name InventorySidebar` extends `Control`

`231` lines · [back to the map](../../../CODEBASE_MAP.md)

> The bag window's left rail: Crafting and Squad Bonus folded into drawers that open over the main area, so the grid and the item viewer never reflow when one ope…

Sections: Enums · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L12 `enum Section` = NONE, CRAFT, BONUS

Constants:
- L16 `RAIL_WIDTH: float = 56.0`
- L17 `DRAWER_WIDTH: float = 300.0`
- L18 `DRAWER_PAD: int = 10`
- L19 `TAB_HEIGHT: float = 32.0`
- L20 `RAIL_PAD: int = 3`
- L21 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(24.0, 22.0)`
- L22 `TAB_FONT_SIZE: int = 10`
- L23 `TITLE_FONT_SIZE: int = 13`
- L25 `KEY_CRAFT: String = "ui.inventory.sidebar.craft"`
- L26 `SOURCE_CRAFT: String = "Craft"`
- L27 `KEY_BONUS: String = "ui.inventory.sidebar.bonus"`
- L28 `SOURCE_BONUS: String = "Bonus"`
- L29 `KEY_BONUS_TITLE: String = "ui.inventory.section.bonus"`
- L30 `SOURCE_BONUS_TITLE: String = "SQUAD BONUS"`
- L31 `KEY_CLOSE: String = "ui.inventory.close"`
- L32 `SOURCE_CLOSE: String = "Close"`

State:
- L37 `craft_button: Button` — The rail's two tabs and the drawer they open, exposed so tooling can press the real controls.
- L38 `bonus_button: Button`
- L39 `close_button: Button`
- L40 `drawer: PanelContainer`
- L42 `bench_view: InventoryBenchView` — The two views the drawers carry, kept alive so switching sections never rebuilds a view.
- L43 `bonus_view: InventoryBonusView`
- L47 `_rail: PanelContainer`
- L48 `_title: Label`
- L49 `_scroll: ScrollContainer`
- L50 `_views: VBoxContainer`
- L51 `_section: int = Section.NONE`

Public API:
- L69-72 `setup(run: GameState) -> void` — Binds both views to `run` and redraws them.
- L76-79 `refresh() -> void` — Redraws the drawer's views from the bag as it stands.
- L83-84 `toggle_section(section: int) -> void` — Opens the drawer for `section`, or closes it when it is the one already open.
- L88-95 `open_section(section: int) -> void` — Opens `section`'s drawer. `Section.NONE` closes the drawer and leaves the views alive.
- L99-100 `close_drawer() -> void` — Closes the drawer.
- L104-105 `active_section() -> int` — The section the drawer is showing, or `Section.NONE`.
- L109-110 `is_drawer_open() -> bool` — True while a drawer is on screen.

Private:
- L55-59 `_init`
- L62-64 `_ready`
- L115-160 `_build`
- L163-181 `_build_header`
- L184-195 `_tab_button`
- L198-204 `_place_nodes`
- L207-213 `_apply`
- L216-220 `_style_tab`
- L223-229 `_refresh_title`

Uses: GameState, InventoryBenchView, InventoryBonusView, InventoryChrome, InventoryItemVisuals
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

