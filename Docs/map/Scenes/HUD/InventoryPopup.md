<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`842` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the inspector that explains whichever item the pointer is on…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L24 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L26 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L30 `PANEL_WIDTH: float = 1180.0`
- L33 `PANEL_HEIGHT: float = 688.0` — The window takes the room a 720-high screen gives it: the item panel and the bench both grew, and the bench's list is the one thing that has to show a recipe ca…
- L35 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L36 `PADDING: int = 14`
- L37 `ROW_SEPARATION: int = 8`
- L38 `COLUMN_SEPARATION: int = 16`
- L39 `CORNER_RADIUS: int = 0`
- L40 `BORDER_WIDTH: int = 2`
- L41 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L42 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L43 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L44 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L46 `TITLE_FONT_SIZE: int = 14`
- L47 `HINT_FONT_SIZE: int = 12`
- L48 `ROW_FONT_SIZE: int = 11`
- L49 `SMALL_FONT_SIZE: int = 10`
- L50 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L51 `FADE_TIME: float = 0.12`
- L53 `BAG_COLUMN_WIDTH: float = 540.0` — How wide the bag column is; the inspector, the stash and the folds take the rest.
- L56 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L59 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L61 `RETURN_TIME: float = 0.18` — How long the piece takes to travel back to the chip it was lifted from, in seconds.
- L65 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L66 `SOURCE_TITLE: String = "INVENTORY"`
- L67 `KEY_HINT: String = "ui.inventory.hint"`
- L68 `SOURCE_HINT: String`
- L69 `KEY_IDLE: String = "ui.inventory.idle"`
- L70 `SOURCE_IDLE: String`
- L71 `KEY_HOLDING: String = "ui.inventory.holding"`
- L72 `SOURCE_HOLDING: String`
- L73 `KEY_BAG: String = "ui.inventory.section.bag"`
- L74 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L75 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L76 `SOURCE_ROTATE: String = "Rotate"`
- L77 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L78 `SOURCE_ROTATE_HINT: String`
- L79 `KEY_STASH: String = "ui.inventory.stash"`
- L80 `SOURCE_STASH: String = "STASH (%d)"`
- L81 `KEY_STASH_HINT: String = "ui.inventory.stash.hint"`
- L82 `SOURCE_STASH_HINT: String = "Click an item to pick it up"`
- L83 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L84 `SOURCE_INSPECT: String = "ITEM"`
- L85 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L86 `SOURCE_CRAFTED: String = "%s built - %s"`
- L87 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L88 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L89 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L90 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L91 `KEY_BONUS: String = "ui.inventory.section.bonus"`
- L92 `SOURCE_BONUS: String = "SQUAD BONUS"`
- L93 `KEY_CELLS: String = "ui.inventory.cells"`
- L94 `SOURCE_CELLS: String = "%d of %d cells used"`
- L95 `KEY_CLOSE: String = "ui.inventory.close"`
- L96 `SOURCE_CLOSE: String = "Close"`

State:
- L101 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L104 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L105 `hint_label: Label`
- L106 `cells_label: Label`
- L107 `close_button: Button`
- L108 `rotate_button: Button`
- L109 `canvas: InventoryGridCanvas`
- L112 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L114 `inspector: InventoryInspector` — The panel that explains the item under the pointer.
- L116 `craft_fold: FoldSection` — The bench, folded away until a player asks for it: most visits do not craft.
- L118 `bonus_fold: FoldSection` — The squad bonus those placed items add, folded the same way.
- L120 `bonus_view: InventoryBonusView` — The numbers that bonus is drawn from, rebuilt on every refresh so it states the bag as it stands.
- L123 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells it is aiming at.
- L127 `_backdrop: ColorRect`
- L128 `_panel: PanelContainer`
- L129 `_stash_title: Label`
- L130 `_bench: InventoryBenchView`
- L131 `_held_instance_id: int = 0`
- L132 `_held_rotation: int = 0`
- L133 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L134 `_inspected_item_id: String = ""`
- L135 `_inspected_instance_id: int = 0`
- L136 `_pointer: Vector2 = Vector2.ZERO`
- L137 `_pointer_valid: bool = false`
- L138 `_drag_origin: Vector2 = Vector2.ZERO`
- L139 `_dragging: bool = false`
- L140 `_held_from_stash: bool = false`

Public API:
- L191-200 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L204-214 `refresh() -> void` — Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
- L218-223 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L227-228 `is_open() -> bool` — True while the window is on screen.
- L232-238 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L242-243 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L247-248 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L252-253 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L257-258 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.

Private:
- L145-151 `_init`
- L154-162 `_ready`
- L167-185 `_input`
- L263-301 `_build_layout`
- L304-328 `_build_header`
- L333-345 `_build_title_row`
- L348-355 `_build_body`
- L358-366 `_build_bag_column`
- L369-388 `_build_grid_well`
- L394-418 `_build_grid_tools`
- L421-427 `_build_stash_area`
- L430-446 `_build_detail_column`
- L449-466 `_build_craft_fold`
- L469-477 `_build_bonus_fold`
- L480-481 `_panel_box`
- L484-494 `_fit_to_viewport`
- L497-501 `_refresh_stash`
- L505-509 `_refresh_inspector`
- L512-516 `_refresh_summary`
- L519-527 `_refresh_cells`
- L530-541 `_refresh_hint`
- L544-553 `_set_inspected`
- L556-586 `_hold`
- L589-592 `_let_go`
- L595-608 `_release_hand`
- L611-622 `_track_pointer`
- L625-633 `_move_pointer`
- L636-644 `_preview_at_pointer`
- L647-658 `_cell_under_pointer`
- L661-667 `_drop_at_pointer`
- L670-682 `_sync_held_preview`
- L685-691 `_sync_stash_drop`
- L694-697 `_pointer_over`
- L700-701 `_to_local_point`
- L704-706 `_apply_change`
- L709-719 `_stash_held`
- L724-732 `_return_held_to_stash`
- L735-737 `_fill_stash_slot`
- L740-747 `_on_craft_fold_toggled`
- L750-758 `_announce_craft`
- L763-764 `_on_close_pressed`
- L767-771 `_on_backdrop_input`
- L774-780 `_on_cell_pressed`
- L783-785 `_on_cell_hovered`
- L788-792 `_on_item_pressed`
- L795-802 `_on_item_alt_pressed`
- L805-806 `_on_stash_drop_pressed`
- L809-812 `_on_stash_drop_released`
- L815-816 `_on_stash_instance_pressed`
- L819-824 `_on_instance_hovered`
- L827-828 `_on_item_hovered`
- L831-840 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, FoldSection, GameState, HudOptionsChrome, InventoryBenchView, InventoryBonusView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

