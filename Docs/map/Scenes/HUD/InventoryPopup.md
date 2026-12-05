<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`824` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L40 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L41 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L42 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L44 `TITLE_FONT_SIZE: int = 14`
- L45 `HINT_FONT_SIZE: int = 12`
- L46 `ROW_FONT_SIZE: int = 11`
- L47 `SMALL_FONT_SIZE: int = 10`
- L48 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L49 `FADE_TIME: float = 0.12`
- L51 `BAG_COLUMN_WIDTH: float = 430.0` — How wide the bag column is; the inspector and the bench take the rest.
- L52 `STASH_HEIGHT: float = 104.0`
- L53 `CHIP_HEIGHT: float = 34.0`
- L54 `CHIP_CELL: float = 7.0`
- L58 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L59 `SOURCE_TITLE: String = "INVENTORY"`
- L60 `KEY_HINT: String = "ui.inventory.hint"`
- L61 `SOURCE_HINT: String`
- L62 `KEY_IDLE: String = "ui.inventory.idle"`
- L63 `SOURCE_IDLE: String`
- L64 `KEY_HOLDING: String = "ui.inventory.holding"`
- L65 `SOURCE_HOLDING: String`
- L66 `KEY_BAG: String = "ui.inventory.section.bag"`
- L67 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L68 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L69 `SOURCE_ROTATE: String = "Rotate"`
- L70 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L71 `SOURCE_ROTATE_HINT: String`
- L72 `KEY_STASH: String = "ui.inventory.stash"`
- L73 `SOURCE_STASH: String = "STASH (%d)"`
- L74 `KEY_STASH_EMPTY: String = "ui.inventory.stash.empty"`
- L75 `SOURCE_STASH_EMPTY: String = "Empty - every item is placed."`
- L76 `KEY_STASH_HINT: String = "ui.inventory.stash.hint"`
- L77 `SOURCE_STASH_HINT: String = "Click an item to pick it up"`
- L78 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L79 `SOURCE_INSPECT: String = "ITEM"`
- L80 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L81 `SOURCE_CRAFTED: String = "%s built - %s"`
- L82 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L83 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L84 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L85 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L86 `KEY_BONUS: String = "ui.inventory.section.bonus"`
- L87 `SOURCE_BONUS: String = "SQUAD BONUS"`
- L88 `KEY_SUMMARY: String = "ui.inventory.summary"`
- L89 `SOURCE_SUMMARY: String = "Placed items: %s"`
- L90 `KEY_SUMMARY_EMPTY: String = "ui.inventory.summary.empty"`
- L91 `SOURCE_SUMMARY_EMPTY: String`
- L92 `KEY_SUMMARY_ENEMIES: String = "ui.inventory.summary.enemies"`
- L93 `SOURCE_SUMMARY_ENEMIES: String = "Enemy side: %s"`
- L94 `KEY_CELLS: String = "ui.inventory.cells"`
- L95 `SOURCE_CELLS: String = "%d of %d cells used"`
- L96 `KEY_CLOSE: String = "ui.inventory.close"`
- L97 `SOURCE_CLOSE: String = "Close"`

State:
- L102 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L105 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L106 `hint_label: Label`
- L107 `summary_label: Label`
- L108 `cells_label: Label`
- L109 `close_button: Button`
- L110 `rotate_button: Button`
- L111 `canvas: InventoryGridCanvas`
- L112 `stash_row: HFlowContainer`
- L114 `stash_well: Control` — The tray behind the stash chips: a click on its empty space parks the item in hand.
- L115 `bench: InventoryBenchView`
- L117 `inspector: InventoryInspector` — The panel that explains the item under the pointer, including its stone sockets.
- L120 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells or the sockets it is…
- L124 `_backdrop: ColorRect`
- L125 `_panel: PanelContainer`
- L126 `_stash_title: Label`
- L127 `_craft_title: Label`
- L128 `_held_instance_id: int = 0`
- L129 `_held_rotation: int = 0`
- L130 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L131 `_inspected_item_id: String = ""`
- L132 `_inspected_instance_id: int = 0`
- L133 `_pointer: Vector2 = Vector2.ZERO`
- L134 `_pointer_valid: bool = false`

Public API:
- L185-194 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L198-208 `refresh() -> void` — Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
- L212-217 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L221-222 `is_open() -> bool` — True while the window is on screen.
- L226-232 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L236-237 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L241-242 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L246-247 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L251-254 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.

Private:
- L139-145 `_init`
- L148-156 `_ready`
- L161-179 `_input`
- L259-298 `_build_layout`
- L301-325 `_build_header`
- L330-342 `_build_title_row`
- L345-352 `_build_body`
- L355-368 `_build_bag_column`
- L371-390 `_build_grid_well`
- L396-420 `_build_grid_tools`
- L425-442 `_build_stash_area`
- L445-459 `_build_detail_column`
- L462-473 `_build_bench`
- L477-484 `_build_footer`
- L487-488 `_panel_box`
- L491-492 `_well_box`
- L495-500 `_chip_box`
- L503-513 `_fit_to_viewport`
- L516-529 `_refresh_stash`
- L532-559 `_stash_chip`
- L563-567 `_refresh_inspector`
- L570-590 `_refresh_summary`
- L593-601 `_refresh_cells`
- L604-615 `_refresh_hint`
- L618-627 `_set_inspected`
- L630-655 `_hold`
- L658-667 `_let_go`
- L671-686 `_track_pointer`
- L689-695 `_preview_at_pointer`
- L698-700 `_apply_change`
- L703-711 `_announce_craft`
- L714-719 `_clear_children`
- L724-725 `_on_close_pressed`
- L728-732 `_on_backdrop_input`
- L735-741 `_on_cell_pressed`
- L744-746 `_on_cell_hovered`
- L749-753 `_on_item_pressed`
- L756-763 `_on_item_alt_pressed`
- L766-775 `_on_stash_input`
- L778-782 `_on_stash_chip_input`
- L785-790 `_on_instance_hovered`
- L793-794 `_on_item_hovered`
- L798-810 `_on_socket_pressed`
- L813-822 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, GameState, HudOptionsChrome, InventoryBenchView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

