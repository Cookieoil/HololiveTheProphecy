<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`895` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L177-189 `refresh() -> void` — Redraws the grid, the tray, the sidebar's views, the item viewer and the summary from the bag.
- L193-199 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L203-204 `is_open() -> bool` — True while the window is on screen.
- L208-214 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L218-219 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L223-224 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L228-229 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L233-234 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.
- L477-486 `unlock_inspected() -> void` — Releases the locked item, so the item viewer follows the pointer again.

Private:
- L108-114 `_init`
- L117-123 `_ready`
- L127-150 `_input`
- L239-282 `_build_layout`
- L285-297 `_build_header`
- L300-333 `_build_body`
- L336-342 `_fit_to_viewport`
- L345-365 `_apply_screen_fit`
- L368-373 `_sync_body_min_size`
- L376-379 `_refresh_stash`
- L382-384 `_set_tooltip_suppressed`
- L387-391 `_refresh_inspector`
- L394-402 `_refresh_cells`
- L405-416 `_refresh_hint`
- L419-421 `_set_hint`
- L424-427 `_sync_scrim`
- L430-441 `_set_inspected`
- L444-445 `_tooltip_is_redundant`
- L448-451 `_stone_focus`
- L454-473 `_lock_inspected`
- L489-500 `_track_lock_gesture`
- L503-536 `_hold`
- L539-542 `_let_go`
- L545-559 `_release_hand`
- L562-578 `_track_pointer`
- L582-590 `_move_pointer`
- L593-602 `_preview_at_pointer`
- L605-616 `_cell_under_pointer`
- L619-628 `_instance_under_pointer`
- L631-639 `_drop_at_pointer`
- L642-653 `_socket_at_drop`
- L656-668 `_sync_held_preview`
- L672-683 `_sync_stash_drop`
- L686-691 `_pointer_over`
- L695-698 `_pointer_over_stash_drop`
- L701-702 `_to_local_point`
- L705-707 `_apply_change`
- L710-720 `_socket_held_into`
- L723-734 `_stash_held`
- L738-752 `_return_held_to_stash`
- L755-757 `_fill_stash_slot`
- L760-762 `_reveal_in_stash`
- L765-774 `_announce_craft`
- L779-782 `_on_sidebar_section_changed`
- L785-786 `_on_close_pressed`
- L789-795 `_on_scrim_input`
- L798-802 `_on_backdrop_input`
- L805-811 `_on_cell_pressed`
- L814-816 `_on_cell_hovered`
- L819-825 `_on_item_pressed`
- L828-835 `_on_item_alt_pressed`
- L838-839 `_on_stash_drop_pressed`
- L842-845 `_on_stash_instance_pressed`
- L848-858 `_on_instance_hovered`
- L861-866 `_on_item_hovered`
- L869-879 `_on_socket_pressed`
- L882-893 `_on_craft_pressed`

Uses: AccessibilityProfile, GameState, GridInventory, HudTooltipOverlay, InventoryBenchView, InventoryBodyView, InventoryChrome, InventoryGridCanvas, InventoryHeaderView, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventoryScreenFit, InventorySidebar, InventorySockets, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

