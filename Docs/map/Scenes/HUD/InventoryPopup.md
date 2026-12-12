<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`864` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L52 `BAG_COLUMN_WIDTH: float = 540.0` — How wide the bag column is; the inspector, the stash and the folds take the rest.
- L55 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L58 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L60 `RETURN_TIME: float = 0.18` — How long the piece takes to travel back to the chip it was lifted from, in seconds.
- L64 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L65 `SOURCE_TITLE: String = "INVENTORY"`
- L66 `KEY_HINT: String = "ui.inventory.hint"`
- L67 `SOURCE_HINT: String`
- L68 `KEY_HOLDING: String = "ui.inventory.holding"`
- L69 `SOURCE_HOLDING: String`
- L70 `KEY_BAG: String = "ui.inventory.section.bag"`
- L71 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L72 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L73 `SOURCE_ROTATE: String = "Rotate"`
- L74 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L75 `SOURCE_ROTATE_HINT: String`
- L76 `KEY_STASH: String = "ui.inventory.stash"`
- L77 `SOURCE_STASH: String = "STASH (%d)"`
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
- L88 `KEY_CELLS: String = "ui.inventory.cells"`
- L89 `SOURCE_CELLS: String = "%d of %d cells used"`
- L90 `KEY_CLOSE: String = "ui.inventory.close"`
- L91 `SOURCE_CLOSE: String = "Close"`

State:
- L96 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L99 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L100 `hint_label: Label`
- L101 `cells_label: Label`
- L102 `close_button: Button`
- L103 `rotate_button: Button`
- L104 `canvas: InventoryGridCanvas`
- L107 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L109 `inspector: InventoryInspector` — The panel that explains the item under the pointer.
- L111 `craft_fold: FoldSection` — The bench, folded away until a player asks for it: most visits do not craft.
- L113 `bonus_fold: FoldSection` — The squad bonus those placed items add, folded the same way.
- L115 `bonus_view: InventoryBonusView` — The numbers that bonus is drawn from, rebuilt on every refresh so it states the bag as it stands.
- L118 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells it is aiming at.
- L122 `_backdrop: ColorRect`
- L123 `_panel: PanelContainer`
- L124 `_stash_title: Label`
- L125 `_bench: InventoryBenchView`
- L126 `_held_instance_id: int = 0`
- L127 `_held_rotation: int = 0`
- L128 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L129 `_inspected_item_id: String = ""`
- L130 `_inspected_instance_id: int = 0`
- L131 `_last_slotted_instance_id: int = 0`
- L132 `_pointer: Vector2 = Vector2.ZERO`
- L133 `_pointer_valid: bool = false`
- L134 `_drag_origin: Vector2 = Vector2.ZERO`
- L135 `_dragging: bool = false`
- L136 `_held_from_stash: bool = false`

Public API:
- L184-193 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L197-207 `refresh() -> void` — Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
- L211-216 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L220-221 `is_open() -> bool` — True while the window is on screen.
- L225-231 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L235-236 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L240-241 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L245-246 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L250-251 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.

Private:
- L141-147 `_init`
- L150-156 `_ready`
- L160-178 `_input`
- L256-294 `_build_layout`
- L297-321 `_build_header`
- L324-336 `_build_title_row`
- L339-346 `_build_body`
- L349-357 `_build_bag_column`
- L360-379 `_build_grid_well`
- L382-394 `_build_grid_tools`
- L397-403 `_build_stash_area`
- L406-423 `_build_detail_column`
- L426-443 `_build_craft_fold`
- L446-454 `_build_bonus_fold`
- L457-458 `_panel_box`
- L461-471 `_fit_to_viewport`
- L474-478 `_refresh_stash`
- L481-485 `_refresh_inspector`
- L488-492 `_refresh_summary`
- L495-503 `_refresh_cells`
- L506-517 `_refresh_hint`
- L520-529 `_set_inspected`
- L532-565 `_hold`
- L568-571 `_let_go`
- L574-587 `_release_hand`
- L590-601 `_track_pointer`
- L604-612 `_move_pointer`
- L615-623 `_preview_at_pointer`
- L626-637 `_cell_under_pointer`
- L640-648 `_drop_at_pointer`
- L651-662 `_socket_at_drop`
- L665-677 `_sync_held_preview`
- L680-686 `_sync_stash_drop`
- L689-692 `_pointer_over`
- L695-696 `_to_local_point`
- L699-701 `_apply_change`
- L704-711 `_socket_held_into`
- L714-724 `_stash_held`
- L727-735 `_return_held_to_stash`
- L738-740 `_fill_stash_slot`
- L743-750 `_on_craft_fold_toggled`
- L753-761 `_announce_craft`
- L766-767 `_on_close_pressed`
- L770-774 `_on_backdrop_input`
- L777-783 `_on_cell_pressed`
- L786-788 `_on_cell_hovered`
- L791-797 `_on_item_pressed`
- L800-807 `_on_item_alt_pressed`
- L810-811 `_on_stash_drop_pressed`
- L814-817 `_on_stash_drop_released`
- L820-821 `_on_stash_instance_pressed`
- L824-834 `_on_instance_hovered`
- L837-840 `_on_item_hovered`
- L843-850 `_on_socket_pressed`
- L853-862 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, FoldSection, GameState, HudOptionsChrome, InventoryBenchView, InventoryBonusView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventorySockets, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

