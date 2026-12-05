<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`872` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the inspector that explains whichever item the pointer is on…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L37 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L39 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L43 `PANEL_WIDTH: float = 1180.0`
- L46 `PANEL_HEIGHT: float = 688.0` — The window takes the room a 720-high screen gives it: the item panel and the bench both grew, and the bench's list is the one thing that has to show a recipe ca…
- L48 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L49 `PADDING: int = 14`
- L50 `ROW_SEPARATION: int = 8`
- L51 `COLUMN_SEPARATION: int = 16`
- L52 `CORNER_RADIUS: int = 0`
- L53 `BORDER_WIDTH: int = 2`
- L54 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L55 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L56 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L57 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L59 `TITLE_FONT_SIZE: int = 14`
- L60 `HINT_FONT_SIZE: int = 12`
- L61 `ROW_FONT_SIZE: int = 11`
- L62 `SMALL_FONT_SIZE: int = 10`
- L63 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L64 `FADE_TIME: float = 0.12`
- L66 `BAG_COLUMN_WIDTH: float = 540.0` — How wide the bag column is; the inspector, the stash and the folds take the rest.
- L69 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L72 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L74 `RETURN_TIME: float = 0.18` — How long the piece takes to travel back to the chip it was lifted from, in seconds.
- L78 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L79 `SOURCE_TITLE: String = "INVENTORY"`
- L80 `KEY_HINT: String = "ui.inventory.hint"`
- L81 `SOURCE_HINT: String`
- L82 `KEY_IDLE: String = "ui.inventory.idle"`
- L83 `SOURCE_IDLE: String`
- L84 `KEY_HOLDING: String = "ui.inventory.holding"`
- L85 `SOURCE_HOLDING: String`
- L86 `KEY_BAG: String = "ui.inventory.section.bag"`
- L87 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L88 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L89 `SOURCE_ROTATE: String = "Rotate"`
- L90 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L91 `SOURCE_ROTATE_HINT: String`
- L92 `KEY_STASH: String = "ui.inventory.stash"`
- L93 `SOURCE_STASH: String = "STASH (%d)"`
- L94 `KEY_STASH_HINT: String = "ui.inventory.stash.hint"`
- L95 `SOURCE_STASH_HINT: String = "Click an item to pick it up"`
- L96 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L97 `SOURCE_INSPECT: String = "ITEM"`
- L98 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L99 `SOURCE_CRAFTED: String = "%s built - %s"`
- L100 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L101 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L102 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L103 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L104 `KEY_BONUS: String = "ui.inventory.section.bonus"`
- L105 `SOURCE_BONUS: String = "SQUAD BONUS"`
- L106 `KEY_CELLS: String = "ui.inventory.cells"`
- L107 `SOURCE_CELLS: String = "%d of %d cells used"`
- L108 `KEY_CLOSE: String = "ui.inventory.close"`
- L109 `SOURCE_CLOSE: String = "Close"`

State:
- L114 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L117 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L118 `hint_label: Label`
- L119 `cells_label: Label`
- L120 `close_button: Button`
- L121 `rotate_button: Button`
- L122 `canvas: InventoryGridCanvas`
- L125 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L127 `inspector: InventoryInspector` — The panel that explains the item under the pointer, including its stone sockets.
- L129 `craft_fold: FoldSection` — The bench, folded away until a player asks for it: most visits do not craft.
- L131 `bonus_fold: FoldSection` — The squad bonus those placed items add, folded the same way.
- L133 `bonus_view: InventoryBonusView` — The numbers that bonus is drawn from, rebuilt on every refresh so it states the bag as it stands.
- L136 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells or the sockets it is…
- L140 `_backdrop: ColorRect`
- L141 `_panel: PanelContainer`
- L142 `_stash_title: Label`
- L143 `_bench: InventoryBenchView`
- L144 `_held_instance_id: int = 0`
- L145 `_held_rotation: int = 0`
- L146 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L147 `_inspected_item_id: String = ""`
- L148 `_inspected_instance_id: int = 0`
- L149 `_pointer: Vector2 = Vector2.ZERO`
- L150 `_pointer_valid: bool = false`
- L151 `_drag_origin: Vector2 = Vector2.ZERO`
- L152 `_dragging: bool = false`
- L153 `_held_from_stash: bool = false`

Public API:
- L204-213 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L217-227 `refresh() -> void` — Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
- L231-236 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L240-241 `is_open() -> bool` — True while the window is on screen.
- L245-251 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L255-256 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L260-261 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L265-266 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L270-271 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.

Private:
- L158-164 `_init`
- L167-175 `_ready`
- L180-198 `_input`
- L276-314 `_build_layout`
- L317-341 `_build_header`
- L346-358 `_build_title_row`
- L361-368 `_build_body`
- L371-379 `_build_bag_column`
- L382-401 `_build_grid_well`
- L407-431 `_build_grid_tools`
- L434-440 `_build_stash_area`
- L443-460 `_build_detail_column`
- L463-480 `_build_craft_fold`
- L483-491 `_build_bonus_fold`
- L494-495 `_panel_box`
- L498-508 `_fit_to_viewport`
- L511-515 `_refresh_stash`
- L519-523 `_refresh_inspector`
- L526-530 `_refresh_summary`
- L533-541 `_refresh_cells`
- L544-555 `_refresh_hint`
- L558-567 `_set_inspected`
- L570-600 `_hold`
- L603-606 `_let_go`
- L609-622 `_release_hand`
- L625-636 `_track_pointer`
- L639-647 `_move_pointer`
- L650-658 `_preview_at_pointer`
- L661-672 `_cell_under_pointer`
- L675-681 `_drop_at_pointer`
- L684-696 `_sync_held_preview`
- L699-705 `_sync_stash_drop`
- L708-711 `_pointer_over`
- L714-715 `_to_local_point`
- L718-720 `_apply_change`
- L723-733 `_stash_held`
- L738-746 `_return_held_to_stash`
- L749-751 `_fill_stash_slot`
- L754-761 `_on_craft_fold_toggled`
- L764-772 `_announce_craft`
- L777-778 `_on_close_pressed`
- L781-785 `_on_backdrop_input`
- L788-794 `_on_cell_pressed`
- L797-799 `_on_cell_hovered`
- L802-806 `_on_item_pressed`
- L809-816 `_on_item_alt_pressed`
- L819-820 `_on_stash_drop_pressed`
- L823-826 `_on_stash_drop_released`
- L829-830 `_on_stash_instance_pressed`
- L833-838 `_on_instance_hovered`
- L841-842 `_on_item_hovered`
- L846-858 `_on_socket_pressed`
- L861-870 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, FoldSection, GameState, HudOptionsChrome, InventoryBenchView, InventoryBonusView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

