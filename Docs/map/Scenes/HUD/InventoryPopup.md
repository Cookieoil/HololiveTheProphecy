<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`893` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the inspector that explains whichever item the pointer is on…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L24 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L26 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L30 `PANEL_WIDTH: float = 964.0`
- L31 `PANEL_HEIGHT: float = 596.0`
- L33 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L34 `PADDING: int = 14`
- L35 `ROW_SEPARATION: int = 8`
- L36 `COLUMN_SEPARATION: int = 16`
- L37 `CORNER_RADIUS: int = 0`
- L38 `BORDER_WIDTH: int = 2`
- L39 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L41 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — The palette the pile viewer and the debug palette share, so the panels are one chrome.
- L42 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L43 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L44 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L45 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L47 `WELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)` — The recessed surface the grid, the inspector and the stash tray sit in: one step below the panel.
- L48 `WELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L50 `TITLE_FONT_SIZE: int = 14`
- L51 `HINT_FONT_SIZE: int = 12`
- L52 `ROW_FONT_SIZE: int = 11`
- L53 `SMALL_FONT_SIZE: int = 10`
- L54 `NAME_FONT_SIZE: int = 12`
- L55 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L56 `FADE_TIME: float = 0.12`
- L58 `BAG_COLUMN_WIDTH: float = 430.0` — How wide the bag column is; the inspector and the bench take the rest.
- L59 `INSPECTOR_HEIGHT: float = 176.0`
- L60 `STASH_HEIGHT: float = 104.0`
- L61 `CHIP_HEIGHT: float = 34.0`
- L62 `CHIP_CELL: float = 7.0`
- L63 `INSPECTOR_CELL: float = 11.0`
- L67 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L68 `SOURCE_TITLE: String = "INVENTORY"`
- L69 `KEY_HINT: String = "ui.inventory.hint"`
- L70 `SOURCE_HINT: String`
- L71 `KEY_IDLE: String = "ui.inventory.idle"`
- L72 `SOURCE_IDLE: String`
- L73 `KEY_HOLDING: String = "ui.inventory.holding"`
- L74 `SOURCE_HOLDING: String`
- L75 `KEY_BAG: String = "ui.inventory.section.bag"`
- L76 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L77 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L78 `SOURCE_ROTATE: String = "Rotate"`
- L79 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L80 `SOURCE_ROTATE_HINT: String`
- L81 `KEY_STASH: String = "ui.inventory.stash"`
- L82 `SOURCE_STASH: String = "STASH (%d)"`
- L83 `KEY_STASH_EMPTY: String = "ui.inventory.stash.empty"`
- L84 `SOURCE_STASH_EMPTY: String = "Empty - every item is placed."`
- L85 `KEY_STASH_HINT: String = "ui.inventory.stash.hint"`
- L86 `SOURCE_STASH_HINT: String = "Click an item to pick it up"`
- L87 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L88 `SOURCE_INSPECT: String = "ITEM"`
- L89 `KEY_INSPECT_EMPTY: String = "ui.inventory.inspect.empty"`
- L90 `SOURCE_INSPECT_EMPTY: String`
- L91 `KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"`
- L92 `SOURCE_BUILT_FROM: String = "Built from %s"`
- L93 `KEY_USED_IN: String = "ui.inventory.inspect.used_in"`
- L94 `SOURCE_USED_IN: String = "Used in %s"`
- L95 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L96 `SOURCE_CRAFTED: String = "%s built - %s"`
- L97 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L98 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L99 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L100 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L101 `KEY_BONUS: String = "ui.inventory.section.bonus"`
- L102 `SOURCE_BONUS: String = "SQUAD BONUS"`
- L103 `KEY_SUMMARY: String = "ui.inventory.summary"`
- L104 `SOURCE_SUMMARY: String = "Placed items: %s"`
- L105 `KEY_SUMMARY_EMPTY: String = "ui.inventory.summary.empty"`
- L106 `SOURCE_SUMMARY_EMPTY: String`
- L107 `KEY_SUMMARY_ENEMIES: String = "ui.inventory.summary.enemies"`
- L108 `SOURCE_SUMMARY_ENEMIES: String = "Enemy side: %s"`
- L109 `KEY_CELLS: String = "ui.inventory.cells"`
- L110 `SOURCE_CELLS: String = "%d of %d cells used"`
- L111 `KEY_CLOSE: String = "ui.inventory.close"`
- L112 `SOURCE_CLOSE: String = "Close"`

State:
- L117 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L120 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L121 `hint_label: Label`
- L122 `summary_label: Label`
- L123 `cells_label: Label`
- L124 `close_button: Button`
- L125 `rotate_button: Button`
- L126 `canvas: InventoryGridCanvas`
- L127 `stash_row: HFlowContainer`
- L129 `stash_well: Control` — The tray behind the stash chips: a click on its empty space parks the item in hand.
- L130 `bench: InventoryBenchView`
- L131 `inspector_name_label: Label`
- L132 `inspector_description_label: Label`
- L133 `inspector_stats_label: Label`
- L134 `inspector_recipe_label: Label`
- L138 `_backdrop: ColorRect`
- L139 `_panel: PanelContainer`
- L140 `_stash_title: Label`
- L141 `_craft_title: Label`
- L142 `_inspector_icon: ItemShapeIcon`
- L143 `_inspector_badges: HBoxContainer`
- L144 `_inspector_empty: Label`
- L145 `_held_instance_id: int = 0`
- L146 `_held_rotation: int = 0`
- L147 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L148 `_inspected_item_id: String = ""`

Public API:
- L197-206 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L210-220 `refresh() -> void` — Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
- L224-229 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L233-234 `is_open() -> bool` — True while the window is on screen.
- L238-242 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L246-247 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L251-252 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L256-257 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L261-264 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.

Private:
- L153-159 `_init`
- L162-170 `_ready`
- L175-191 `_input`
- L269-304 `_build_layout`
- L307-331 `_build_header`
- L336-348 `_build_title_row`
- L351-358 `_build_body`
- L361-374 `_build_bag_column`
- L377-396 `_build_grid_well`
- L402-426 `_build_grid_tools`
- L431-448 `_build_stash_area`
- L451-463 `_build_detail_column`
- L466-477 `_build_bench`
- L480-525 `_build_inspector`
- L528-535 `_build_footer`
- L538-544 `_panel_box`
- L547-557 `_well_box`
- L560-570 `_chip_box`
- L573-583 `_fit_to_viewport`
- L586-599 `_refresh_stash`
- L602-622 `_stash_chip`
- L625-653 `_refresh_inspector`
- L656-667 `_refresh_badges`
- L672-689 `_recipe_text`
- L692-712 `_refresh_summary`
- L715-723 `_refresh_cells`
- L726-737 `_refresh_hint`
- L740-744 `_set_inspected`
- L747-761 `_hold`
- L764-771 `_let_go`
- L774-780 `_preview_at_pointer`
- L783-785 `_apply_change`
- L788-796 `_announce_craft`
- L799-804 `_clear_children`
- L809-810 `_on_close_pressed`
- L813-817 `_on_backdrop_input`
- L820-826 `_on_cell_pressed`
- L829-831 `_on_cell_hovered`
- L834-838 `_on_item_pressed`
- L841-848 `_on_item_alt_pressed`
- L851-860 `_on_stash_input`
- L863-867 `_on_stash_chip_input`
- L870-875 `_on_instance_hovered`
- L878-879 `_on_item_hovered`
- L882-891 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, GameState, HudOptionsChrome, InventoryBenchView, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

