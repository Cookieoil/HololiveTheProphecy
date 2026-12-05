<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`886` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L106 `KEY_SUMMARY: String = "ui.inventory.summary"`
- L107 `SOURCE_SUMMARY: String = "Placed items: %s"`
- L108 `KEY_SUMMARY_EMPTY: String = "ui.inventory.summary.empty"`
- L109 `SOURCE_SUMMARY_EMPTY: String`
- L110 `KEY_SUMMARY_ENEMIES: String = "ui.inventory.summary.enemies"`
- L111 `SOURCE_SUMMARY_ENEMIES: String = "Enemy side: %s"`
- L112 `KEY_CELLS: String = "ui.inventory.cells"`
- L113 `SOURCE_CELLS: String = "%d of %d cells used"`
- L114 `KEY_CLOSE: String = "ui.inventory.close"`
- L115 `SOURCE_CLOSE: String = "Close"`

State:
- L120 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L123 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L124 `hint_label: Label`
- L125 `summary_label: Label`
- L126 `cells_label: Label`
- L127 `close_button: Button`
- L128 `rotate_button: Button`
- L129 `canvas: InventoryGridCanvas`
- L132 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L134 `inspector: InventoryInspector` — The panel that explains the item under the pointer, including its stone sockets.
- L136 `craft_fold: FoldSection` — The bench, folded away until a player asks for it: most visits do not craft.
- L138 `bonus_fold: FoldSection` — The squad bonus those placed items add, folded the same way.
- L141 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells or the sockets it is…
- L145 `_backdrop: ColorRect`
- L146 `_panel: PanelContainer`
- L147 `_stash_title: Label`
- L148 `_bench: InventoryBenchView`
- L149 `_held_instance_id: int = 0`
- L150 `_held_rotation: int = 0`
- L151 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L152 `_inspected_item_id: String = ""`
- L153 `_inspected_instance_id: int = 0`
- L154 `_pointer: Vector2 = Vector2.ZERO`
- L155 `_pointer_valid: bool = false`
- L156 `_drag_origin: Vector2 = Vector2.ZERO`
- L157 `_dragging: bool = false`
- L158 `_held_from_stash: bool = false`

Public API:
- L209-218 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L222-232 `refresh() -> void` — Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
- L236-241 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L245-246 `is_open() -> bool` — True while the window is on screen.
- L250-256 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L260-261 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L265-266 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L270-271 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L275-276 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.

Private:
- L163-169 `_init`
- L172-180 `_ready`
- L185-203 `_input`
- L281-319 `_build_layout`
- L322-346 `_build_header`
- L351-363 `_build_title_row`
- L366-373 `_build_body`
- L376-384 `_build_bag_column`
- L387-406 `_build_grid_well`
- L412-436 `_build_grid_tools`
- L439-445 `_build_stash_area`
- L448-465 `_build_detail_column`
- L468-485 `_build_craft_fold`
- L488-495 `_build_bonus_fold`
- L498-499 `_panel_box`
- L502-512 `_fit_to_viewport`
- L515-519 `_refresh_stash`
- L523-527 `_refresh_inspector`
- L530-550 `_refresh_summary`
- L553-561 `_refresh_cells`
- L564-575 `_refresh_hint`
- L578-587 `_set_inspected`
- L590-620 `_hold`
- L623-626 `_let_go`
- L629-641 `_release_hand`
- L644-655 `_track_pointer`
- L658-666 `_move_pointer`
- L669-677 `_preview_at_pointer`
- L680-691 `_cell_under_pointer`
- L694-700 `_drop_at_pointer`
- L703-715 `_sync_held_preview`
- L718-724 `_sync_stash_drop`
- L727-730 `_pointer_over`
- L733-734 `_to_local_point`
- L737-739 `_apply_change`
- L742-752 `_stash_held`
- L757-765 `_return_held_to_stash`
- L768-775 `_on_craft_fold_toggled`
- L778-786 `_announce_craft`
- L791-792 `_on_close_pressed`
- L795-799 `_on_backdrop_input`
- L802-808 `_on_cell_pressed`
- L811-813 `_on_cell_hovered`
- L816-820 `_on_item_pressed`
- L823-830 `_on_item_alt_pressed`
- L833-834 `_on_stash_drop_pressed`
- L837-840 `_on_stash_drop_released`
- L843-844 `_on_stash_instance_pressed`
- L847-852 `_on_instance_hovered`
- L855-856 `_on_item_hovered`
- L860-872 `_on_socket_pressed`
- L875-884 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, FoldSection, GameState, HudOptionsChrome, InventoryBenchView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

