<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`862` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the item viewer beside it and the tray under both; tools liv…

Sections: Signals · Constants · Public Variables · Private Variables · Onready Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

Signals:
- L23 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L25 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L29 `FADE_TIME: float = 0.12`
- L32 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L34 `RETURN_TIME: float = 0.18` — How long the piece takes to travel back to the chip it was lifted from, in seconds.
- L38 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L39 `SOURCE_TITLE: String = "INVENTORY"`
- L40 `KEY_HINT: String = "ui.inventory.hint"`
- L41 `SOURCE_HINT: String`
- L42 `KEY_HOLDING: String = "ui.inventory.holding"`
- L43 `SOURCE_HOLDING: String`
- L44 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L45 `SOURCE_CRAFTED: String = "%s built - %s"`
- L46 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L47 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L48 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L49 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L50 `KEY_CELLS: String = "ui.inventory.cells"`
- L51 `SOURCE_CELLS: String = "%d of %d cells used"`
- L52 `KEY_CLOSE: String = "ui.inventory.close"`
- L53 `SOURCE_CLOSE: String = "Close"`
- L54 `KEY_BAG: String = "ui.inventory.section.bag"`
- L55 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L56 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L57 `SOURCE_ROTATE: String = "Rotate"`
- L58 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L59 `SOURCE_ROTATE_HINT: String`
- L60 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L61 `SOURCE_INSPECT: String = "ITEM"`

Onready:
- L105 `_backdrop: ColorRect`
- L106 `_panel: PanelContainer`
- L107 `_body: Control`
- L108 `_main: VBoxContainer`
- L109 `_bag_column: VBoxContainer`
- L110 `_bag_band: Control`
- L111 `_bag_band_label: Label`
- L112 `_detail_band_label: Label`
- L113 `_scrim: ColorRect`

State:
- L66 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L69 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L70 `hint_label: Label`
- L71 `cells_label: Label`
- L72 `close_button: Button`
- L73 `rotate_button: Button`
- L74 `canvas: InventoryGridCanvas`
- L77 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L79 `inspector: InventoryInspector` — The panel that explains the item under the pointer - and holds it while it is locked.
- L81 `sidebar: InventorySidebar` — The rail the crafting bench and the squad bonus fold into, so neither crowds the bag.
- L83 `tooltip_overlay: HudTooltipOverlay` — The board's one hover slab, injected by the binding so a piece in the hand can hold it shut.
- L86 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells it is aiming at.
- L90 `_held_instance_id: int = 0`
- L91 `_held_rotation: int = 0`
- L92 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L93 `_inspected_item_id: String = ""`
- L94 `_inspected_instance_id: int = 0`
- L95 `_locked_instance_id: int = 0`
- L96 `_last_slotted_instance_id: int = 0`
- L97 `_pointer: Vector2 = Vector2.ZERO`
- L98 `_pointer_valid: bool = false`
- L99 `_drag_origin: Vector2 = Vector2.ZERO`
- L100 `_dragging: bool = false`
- L101 `_held_from_stash: bool = false`

Public API:
- L159-175 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands. A run restarts instance ids, so the item viewer starts on its prompt instead of on the last…
- L179-195 `refresh() -> void` — Redraws the grid, the tray, the sidebar's views, the item viewer and the summary from the bag.
- L199-205 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L209-210 `is_open() -> bool` — True while the window is on screen.
- L214-220 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L224-225 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L229-230 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L234-235 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L239-240 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.
- L446-455 `unlock_inspected() -> void` — Releases the locked item, so the item viewer follows the pointer again.

Private:
- L118-125 `_ready`
- L129-152 `_input`
- L245-248 `_wire_layout`
- L251-261 `_bind_scene_nodes`
- L264-272 `_apply_copy`
- L275-298 `_connect_layout`
- L301-307 `_fit_to_viewport`
- L310-334 `_apply_screen_fit`
- L337-342 `_sync_body_min_size`
- L345-348 `_refresh_stash`
- L351-353 `_set_tooltip_suppressed`
- L356-360 `_refresh_inspector`
- L363-371 `_refresh_cells`
- L374-385 `_refresh_hint`
- L388-390 `_set_hint`
- L393-396 `_sync_scrim`
- L399-410 `_set_inspected`
- L413-414 `_tooltip_is_redundant`
- L417-420 `_stone_focus`
- L423-442 `_lock_inspected`
- L458-469 `_track_lock_gesture`
- L472-504 `_hold`
- L507-510 `_let_go`
- L513-530 `_release_hand`
- L533-549 `_track_pointer`
- L553-561 `_move_pointer`
- L564-576 `_preview_at_pointer`
- L579-582 `_pointer_cell`
- L585-588 `_drop_origin_cell`
- L591-600 `_instance_under_pointer`
- L603-610 `_drop_at_pointer`
- L613-624 `_socket_at_drop`
- L627-633 `_sync_held_preview`
- L637-648 `_sync_stash_drop`
- L651-656 `_pointer_over`
- L660-663 `_pointer_over_stash_drop`
- L666-667 `_to_local_point`
- L670-672 `_apply_change`
- L675-685 `_socket_held_into`
- L688-699 `_stash_held`
- L703-717 `_return_held_to_stash`
- L720-722 `_fill_stash_slot`
- L725-727 `_reveal_in_stash`
- L730-739 `_announce_craft`
- L744-747 `_on_sidebar_section_changed`
- L750-751 `_on_close_pressed`
- L754-760 `_on_scrim_input`
- L763-767 `_on_backdrop_input`
- L770-778 `_on_cell_pressed`
- L781-783 `_on_cell_hovered`
- L786-792 `_on_item_pressed`
- L795-802 `_on_item_alt_pressed`
- L805-806 `_on_stash_drop_pressed`
- L809-812 `_on_stash_instance_pressed`
- L815-825 `_on_instance_hovered`
- L828-833 `_on_item_hovered`
- L836-846 `_on_socket_pressed`
- L849-860 `_on_craft_pressed`

Uses: AccessibilityProfile, GameState, GridInventory, HudTooltipOverlay, InventoryBenchView, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventoryScreenFit, InventorySidebar, InventorySockets, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/HudTooltipTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

