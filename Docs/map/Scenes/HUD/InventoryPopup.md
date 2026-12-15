<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`899` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the item viewer beside it and the tray under both; tools liv…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L23 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L25 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L29 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L30 `FADE_TIME: float = 0.12`
- L32 `SCRIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.45)` — The scrim that dims the bag behind an open sidebar drawer, so a covered surface reads as blocked.
- L35 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L37 `RETURN_TIME: float = 0.18` — How long the piece takes to travel back to the chip it was lifted from, in seconds.
- L41 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L42 `SOURCE_TITLE: String = "INVENTORY"`
- L43 `KEY_HINT: String = "ui.inventory.hint"`
- L44 `SOURCE_HINT: String`
- L45 `KEY_HOLDING: String = "ui.inventory.holding"`
- L46 `SOURCE_HOLDING: String`
- L47 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L48 `SOURCE_CRAFTED: String = "%s built - %s"`
- L49 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L50 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L51 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L52 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L53 `KEY_CELLS: String = "ui.inventory.cells"`
- L54 `SOURCE_CELLS: String = "%d of %d cells used"`
- L55 `KEY_CLOSE: String = "ui.inventory.close"`
- L56 `SOURCE_CLOSE: String = "Close"`

State:
- L61 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L64 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L65 `hint_label: Label`
- L66 `cells_label: Label`
- L67 `close_button: Button`
- L68 `rotate_button: Button`
- L69 `canvas: InventoryGridCanvas`
- L72 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L74 `inspector: InventoryInspector` — The panel that explains the item under the pointer - and holds it while it is locked.
- L76 `sidebar: InventorySidebar` — The rail the crafting bench and the squad bonus fold into, so neither crowds the bag.
- L78 `tooltip_overlay: HudTooltipOverlay` — The board's one hover slab, injected by the binding so a piece in the hand can hold it shut.
- L81 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells it is aiming at.
- L85 `_backdrop: ColorRect`
- L86 `_panel: PanelContainer`
- L87 `_body: Control`
- L88 `_main: Control`
- L89 `_bag_column: Control`
- L90 `_bag_band: Control`
- L91 `_scrim: ColorRect`
- L92 `_held_instance_id: int = 0`
- L93 `_held_rotation: int = 0`
- L94 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L95 `_inspected_item_id: String = ""`
- L96 `_inspected_instance_id: int = 0`
- L97 `_locked_instance_id: int = 0`
- L98 `_last_slotted_instance_id: int = 0`
- L99 `_pointer: Vector2 = Vector2.ZERO`
- L100 `_pointer_valid: bool = false`
- L101 `_drag_origin: Vector2 = Vector2.ZERO`
- L102 `_dragging: bool = false`
- L103 `_held_from_stash: bool = false`

Public API:
- L157-173 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands. A run restarts instance ids, so the item viewer starts on its prompt instead of on the last…
- L177-193 `refresh() -> void` — Redraws the grid, the tray, the sidebar's views, the item viewer and the summary from the bag.
- L197-203 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L207-208 `is_open() -> bool` — True while the window is on screen.
- L212-218 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L222-223 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L227-228 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L232-233 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L237-238 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.
- L481-490 `unlock_inspected() -> void` — Releases the locked item, so the item viewer follows the pointer again.

Private:
- L108-114 `_init`
- L117-123 `_ready`
- L127-150 `_input`
- L243-286 `_build_layout`
- L289-301 `_build_header`
- L304-337 `_build_body`
- L340-346 `_fit_to_viewport`
- L349-369 `_apply_screen_fit`
- L372-377 `_sync_body_min_size`
- L380-383 `_refresh_stash`
- L386-388 `_set_tooltip_suppressed`
- L391-395 `_refresh_inspector`
- L398-406 `_refresh_cells`
- L409-420 `_refresh_hint`
- L423-425 `_set_hint`
- L428-431 `_sync_scrim`
- L434-445 `_set_inspected`
- L448-449 `_tooltip_is_redundant`
- L452-455 `_stone_focus`
- L458-477 `_lock_inspected`
- L493-504 `_track_lock_gesture`
- L507-540 `_hold`
- L543-546 `_let_go`
- L549-563 `_release_hand`
- L566-582 `_track_pointer`
- L586-594 `_move_pointer`
- L597-606 `_preview_at_pointer`
- L609-620 `_cell_under_pointer`
- L623-632 `_instance_under_pointer`
- L635-643 `_drop_at_pointer`
- L646-657 `_socket_at_drop`
- L660-672 `_sync_held_preview`
- L676-687 `_sync_stash_drop`
- L690-695 `_pointer_over`
- L699-702 `_pointer_over_stash_drop`
- L705-706 `_to_local_point`
- L709-711 `_apply_change`
- L714-724 `_socket_held_into`
- L727-738 `_stash_held`
- L742-756 `_return_held_to_stash`
- L759-761 `_fill_stash_slot`
- L764-766 `_reveal_in_stash`
- L769-778 `_announce_craft`
- L783-786 `_on_sidebar_section_changed`
- L789-790 `_on_close_pressed`
- L793-799 `_on_scrim_input`
- L802-806 `_on_backdrop_input`
- L809-815 `_on_cell_pressed`
- L818-820 `_on_cell_hovered`
- L823-829 `_on_item_pressed`
- L832-839 `_on_item_alt_pressed`
- L842-843 `_on_stash_drop_pressed`
- L846-849 `_on_stash_instance_pressed`
- L852-862 `_on_instance_hovered`
- L865-870 `_on_item_hovered`
- L873-883 `_on_socket_pressed`
- L886-897 `_on_craft_pressed`

Uses: AccessibilityProfile, GameState, GridInventory, HudTooltipOverlay, InventoryBenchView, InventoryBodyView, InventoryChrome, InventoryGridCanvas, InventoryHeaderView, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventoryScreenFit, InventorySidebar, InventorySockets, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

