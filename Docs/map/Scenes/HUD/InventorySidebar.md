<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventorySidebar.gd` — `class_name InventorySidebar` extends `Control`

`239` lines · [back to the map](../../../CODEBASE_MAP.md)

> The bag window's left rail: Crafting and Squad Bonus folded into drawers that open over the main area, so the grid and the item viewer never reflow when one ope…

Sections: Signals · Enums · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L17 `enum Section` = NONE, CRAFT, BONUS

Signals:
- L12 `section_changed(section: int)` — The rail switched section, so the window can dim what the drawer covers.

Constants:
- L21 `RAIL_WIDTH: float = 56.0`
- L22 `DRAWER_WIDTH: float = 300.0`
- L23 `DRAWER_PAD: int = 10`
- L24 `TAB_HEIGHT: float = 32.0`
- L25 `RAIL_PAD: int = 3`
- L26 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(24.0, 22.0)`
- L27 `TAB_FONT_SIZE: int = 10`
- L28 `TITLE_FONT_SIZE: int = 13`
- L30 `KEY_CRAFT: String = "ui.inventory.sidebar.craft"`
- L31 `SOURCE_CRAFT: String = "Craft"`
- L32 `KEY_BONUS: String = "ui.inventory.sidebar.bonus"`
- L33 `SOURCE_BONUS: String = "Bonus"`
- L34 `KEY_BONUS_TITLE: String = "ui.inventory.section.bonus"`
- L35 `SOURCE_BONUS_TITLE: String = "SQUAD BONUS"`
- L36 `KEY_CLOSE: String = "ui.inventory.close"`
- L37 `SOURCE_CLOSE: String = "Close"`

State:
- L42 `craft_button: Button` — The rail's two tabs and the drawer they open, exposed so tooling can press the real controls.
- L43 `bonus_button: Button`
- L44 `close_button: Button`
- L45 `drawer: PanelContainer`
- L47 `bench_view: InventoryBenchView` — The two views the drawers carry, kept alive so switching sections never rebuilds a view.
- L48 `bonus_view: InventoryBonusView`
- L52 `_rail: PanelContainer`
- L53 `_title: Label`
- L54 `_scroll: ScrollContainer`
- L55 `_views: VBoxContainer`
- L56 `_section: int = Section.NONE`

Public API:
- L74-77 `setup(run: GameState) -> void` — Binds both views to `run` and redraws them.
- L81-84 `refresh() -> void` — Redraws the drawer's views from the bag as it stands.
- L88-89 `toggle_section(section: int) -> void` — Opens the drawer for `section`, or closes it when it is the one already open.
- L93-101 `open_section(section: int) -> void` — Opens `section`'s drawer. `Section.NONE` closes the drawer and leaves the views alive.
- L105-106 `close_drawer() -> void` — Closes the drawer.
- L110-111 `active_section() -> int` — The section the drawer is showing, or `Section.NONE`.
- L115-116 `is_drawer_open() -> bool` — True while a drawer is on screen.

Private:
- L60-64 `_init`
- L67-69 `_ready`
- L121-166 `_build`
- L169-187 `_build_header`
- L190-200 `_tab_button`
- L203-209 `_place_nodes`
- L212-218 `_apply`
- L221-228 `_style_tab`
- L231-237 `_refresh_title`

Uses: GameState, InventoryBenchView, InventoryBonusView, InventoryChrome, InventoryItemVisuals
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryScreenFit.gd
Loads: —

