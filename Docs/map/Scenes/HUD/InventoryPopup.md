<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`901` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the inspector that explains whichever item the pointer is on…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L23 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L25 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L29 `PANEL_WIDTH: float = 1180.0`
- L32 `PANEL_HEIGHT: float = 688.0` — The window takes the room a 720-high screen gives it: the item panel and the bench both grew, and the bench's list is the one thing that has to show a recipe ca…
- L34 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L35 `PADDING: int = 14`
- L36 `ROW_SEPARATION: int = 8`
- L37 `COLUMN_SEPARATION: int = 16`
- L38 `CORNER_RADIUS: int = 0`
- L39 `BORDER_WIDTH: int = 2`
- L40 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L41 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L42 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L43 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L45 `TITLE_FONT_SIZE: int = 14`
- L46 `HINT_FONT_SIZE: int = 12`
- L47 `ROW_FONT_SIZE: int = 11`
- L48 `SMALL_FONT_SIZE: int = 10`
- L49 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L50 `FADE_TIME: float = 0.12`
- L53 `BAG_COLUMN_WIDTH: float = 440.0` — How wide the bag column is: the grid well at 48 px cells is 423 wide, and the item viewer takes the rest of the row.
- L56 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L59 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L61 `RETURN_TIME: float = 0.18` — How long the piece takes to travel back to the chip it was lifted from, in seconds.
- L65 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L66 `SOURCE_TITLE: String = "INVENTORY"`
- L67 `KEY_HINT: String = "ui.inventory.hint"`
- L68 `SOURCE_HINT: String`
- L69 `KEY_HOLDING: String = "ui.inventory.holding"`
- L70 `SOURCE_HOLDING: String`
- L71 `KEY_BAG: String = "ui.inventory.section.bag"`
- L72 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L73 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L74 `SOURCE_ROTATE: String = "Rotate"`
- L75 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L76 `SOURCE_ROTATE_HINT: String`
- L77 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L78 `SOURCE_INSPECT: String = "ITEM"`
- L79 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L80 `SOURCE_CRAFTED: String = "%s built - %s"`
- L81 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L82 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L83 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L84 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L85 `KEY_CELLS: String = "ui.inventory.cells"`
- L86 `SOURCE_CELLS: String = "%d of %d cells used"`
- L87 `KEY_CLOSE: String = "ui.inventory.close"`
- L88 `SOURCE_CLOSE: String = "Close"`

State:
- L93 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L96 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L97 `hint_label: Label`
- L98 `cells_label: Label`
- L99 `close_button: Button`
- L100 `rotate_button: Button`
- L101 `canvas: InventoryGridCanvas`
- L104 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L106 `inspector: InventoryInspector` — The panel that explains the item under the pointer - and holds it while it is locked.
- L108 `sidebar: InventorySidebar` — The rail the crafting bench and the squad bonus fold into, so neither crowds the bag.
- L110 `tooltip_overlay: HudTooltipOverlay` — The board's one hover slab, injected by the binding so a piece in the hand can hold it shut.
- L113 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells it is aiming at.
- L117 `_backdrop: ColorRect`
- L118 `_panel: PanelContainer`
- L119 `_held_instance_id: int = 0`
- L120 `_held_rotation: int = 0`
- L121 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L122 `_inspected_item_id: String = ""`
- L123 `_inspected_instance_id: int = 0`
- L124 `_locked_instance_id: int = 0`
- L125 `_last_slotted_instance_id: int = 0`
- L126 `_pointer: Vector2 = Vector2.ZERO`
- L127 `_pointer_valid: bool = false`
- L128 `_drag_origin: Vector2 = Vector2.ZERO`
- L129 `_dragging: bool = false`
- L130 `_held_from_stash: bool = false`

Public API:
- L181-191 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L195-203 `refresh() -> void` — Redraws the grid, the tray, the sidebar's views, the item viewer and the summary from the bag.
- L207-213 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L217-218 `is_open() -> bool` — True while the window is on screen.
- L222-228 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L232-233 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L237-238 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L242-243 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L247-248 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.
- L540-549 `unlock_inspected() -> void` — Releases the locked item, so the item viewer follows the pointer again.

Private:
- L135-141 `_init`
- L144-150 `_ready`
- L154-175 `_input`
- L253-291 `_build_layout`
- L294-318 `_build_header`
- L321-333 `_build_title_row`
- L336-352 `_build_body`
- L355-369 `_build_main_column`
- L372-394 `_build_bag_column`
- L397-416 `_build_grid_well`
- L419-425 `_build_stash_area`
- L428-442 `_build_detail_column`
- L445-455 `_fit_to_viewport`
- L458-461 `_refresh_stash`
- L464-466 `_set_tooltip_suppressed`
- L469-473 `_refresh_inspector`
- L476-484 `_refresh_cells`
- L487-498 `_refresh_hint`
- L501-510 `_set_inspected`
- L513-516 `_stone_focus`
- L520-536 `_lock_inspected`
- L552-554 `_reset_lock`
- L557-566 `_track_lock_gesture`
- L569-601 `_hold`
- L604-607 `_let_go`
- L610-624 `_release_hand`
- L627-638 `_track_pointer`
- L641-649 `_move_pointer`
- L652-660 `_preview_at_pointer`
- L663-674 `_cell_under_pointer`
- L677-685 `_drop_at_pointer`
- L688-699 `_socket_at_drop`
- L702-714 `_sync_held_preview`
- L717-725 `_sync_stash_drop`
- L728-734 `_pointer_over`
- L737-738 `_to_local_point`
- L741-746 `_apply_change`
- L749-756 `_socket_held_into`
- L759-769 `_stash_held`
- L772-780 `_return_held_to_stash`
- L783-785 `_fill_stash_slot`
- L788-796 `_announce_craft`
- L801-802 `_on_close_pressed`
- L805-809 `_on_backdrop_input`
- L812-818 `_on_cell_pressed`
- L821-823 `_on_cell_hovered`
- L826-832 `_on_item_pressed`
- L835-842 `_on_item_alt_pressed`
- L845-846 `_on_stash_drop_pressed`
- L849-852 `_on_stash_drop_released`
- L855-856 `_on_stash_instance_pressed`
- L859-869 `_on_instance_hovered`
- L872-877 `_on_item_hovered`
- L880-887 `_on_socket_pressed`
- L890-899 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, GameState, HudTooltipOverlay, InventoryBenchView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventorySidebar, InventorySockets, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

