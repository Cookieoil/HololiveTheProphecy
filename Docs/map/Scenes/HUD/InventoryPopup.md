<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`856` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the item viewer beside it and the tray under both; tools liv…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L23 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L25 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L29 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L30 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L31 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L33 `TITLE_FONT_SIZE: int = 14`
- L34 `HINT_FONT_SIZE: int = 12`
- L35 `SMALL_FONT_SIZE: int = 10`
- L36 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L37 `FADE_TIME: float = 0.12`
- L39 `SCRIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.45)` — The scrim that dims the bag behind an open sidebar drawer, so a covered surface reads as blocked.
- L42 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L44 `RETURN_TIME: float = 0.18` — How long the piece takes to travel back to the chip it was lifted from, in seconds.
- L48 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L49 `SOURCE_TITLE: String = "INVENTORY"`
- L50 `KEY_HINT: String = "ui.inventory.hint"`
- L51 `SOURCE_HINT: String`
- L52 `KEY_HOLDING: String = "ui.inventory.holding"`
- L53 `SOURCE_HOLDING: String`
- L54 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L55 `SOURCE_CRAFTED: String = "%s built - %s"`
- L56 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L57 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L58 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L59 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L60 `KEY_CELLS: String = "ui.inventory.cells"`
- L61 `SOURCE_CELLS: String = "%d of %d cells used"`
- L62 `KEY_CLOSE: String = "ui.inventory.close"`
- L63 `SOURCE_CLOSE: String = "Close"`

State:
- L68 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L71 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L72 `hint_label: Label`
- L73 `cells_label: Label`
- L74 `close_button: Button`
- L75 `rotate_button: Button`
- L76 `canvas: InventoryGridCanvas`
- L79 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L81 `inspector: InventoryInspector` — The panel that explains the item under the pointer - and holds it while it is locked.
- L83 `sidebar: InventorySidebar` — The rail the crafting bench and the squad bonus fold into, so neither crowds the bag.
- L85 `tooltip_overlay: HudTooltipOverlay` — The board's one hover slab, injected by the binding so a piece in the hand can hold it shut.
- L88 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells it is aiming at.
- L92 `_backdrop: ColorRect`
- L93 `_panel: PanelContainer`
- L94 `_body: Control`
- L95 `_main: Control`
- L96 `_bag_column: Control`
- L97 `_bag_band: Control`
- L98 `_scrim: ColorRect`
- L99 `_held_instance_id: int = 0`
- L100 `_held_rotation: int = 0`
- L101 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L102 `_inspected_item_id: String = ""`
- L103 `_inspected_instance_id: int = 0`
- L104 `_locked_instance_id: int = 0`
- L105 `_last_slotted_instance_id: int = 0`
- L106 `_pointer: Vector2 = Vector2.ZERO`
- L107 `_pointer_valid: bool = false`
- L108 `_drag_origin: Vector2 = Vector2.ZERO`
- L109 `_dragging: bool = false`
- L110 `_held_from_stash: bool = false`

Public API:
- L161-173 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L177-185 `refresh() -> void` — Redraws the grid, the tray, the sidebar's views, the item viewer and the summary from the bag.
- L189-195 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L199-200 `is_open() -> bool` — True while the window is on screen.
- L204-210 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L214-215 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L219-220 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L224-225 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L229-230 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.
- L490-499 `unlock_inspected() -> void` — Releases the locked item, so the item viewer follows the pointer again.

Private:
- L115-121 `_init`
- L124-130 `_ready`
- L134-155 `_input`
- L235-278 `_build_layout`
- L281-305 `_build_header`
- L308-320 `_build_title_row`
- L323-353 `_build_body`
- L356-362 `_fit_to_viewport`
- L365-388 `_apply_screen_fit`
- L391-396 `_sync_body_min_size`
- L399-402 `_refresh_stash`
- L405-407 `_set_tooltip_suppressed`
- L410-414 `_refresh_inspector`
- L417-425 `_refresh_cells`
- L428-439 `_refresh_hint`
- L442-445 `_sync_scrim`
- L448-460 `_set_inspected`
- L463-466 `_stone_focus`
- L470-486 `_lock_inspected`
- L502-504 `_reset_lock`
- L507-516 `_track_lock_gesture`
- L519-551 `_hold`
- L554-557 `_let_go`
- L560-574 `_release_hand`
- L577-588 `_track_pointer`
- L591-599 `_move_pointer`
- L602-610 `_preview_at_pointer`
- L613-624 `_cell_under_pointer`
- L627-635 `_drop_at_pointer`
- L638-651 `_socket_at_drop`
- L654-666 `_sync_held_preview`
- L669-677 `_sync_stash_drop`
- L680-685 `_pointer_over`
- L688-689 `_to_local_point`
- L692-697 `_apply_change`
- L700-707 `_socket_held_into`
- L710-720 `_stash_held`
- L723-731 `_return_held_to_stash`
- L734-736 `_fill_stash_slot`
- L739-747 `_announce_craft`
- L752-753 `_on_sidebar_section_changed`
- L756-757 `_on_close_pressed`
- L760-764 `_on_backdrop_input`
- L767-773 `_on_cell_pressed`
- L776-778 `_on_cell_hovered`
- L781-787 `_on_item_pressed`
- L790-797 `_on_item_alt_pressed`
- L800-801 `_on_stash_drop_pressed`
- L804-807 `_on_stash_drop_released`
- L810-811 `_on_stash_instance_pressed`
- L814-824 `_on_instance_hovered`
- L827-832 `_on_item_hovered`
- L835-842 `_on_socket_pressed`
- L845-854 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, GameState, GridInventory, HudTooltipOverlay, InventoryBenchView, InventoryBodyView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventoryScreenFit, InventorySidebar, InventorySockets, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

