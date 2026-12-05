<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`849` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the inspector that explains whichever item the pointer is on…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L34 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L36 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L40 `PANEL_WIDTH: float = 1180.0`
- L41 `PANEL_HEIGHT: float = 660.0`
- L43 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L44 `PADDING: int = 14`
- L45 `ROW_SEPARATION: int = 8`
- L46 `COLUMN_SEPARATION: int = 16`
- L47 `CORNER_RADIUS: int = 0`
- L48 `BORDER_WIDTH: int = 2`
- L49 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L50 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L51 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L52 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L54 `TITLE_FONT_SIZE: int = 14`
- L55 `HINT_FONT_SIZE: int = 12`
- L56 `ROW_FONT_SIZE: int = 11`
- L57 `SMALL_FONT_SIZE: int = 10`
- L58 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L59 `FADE_TIME: float = 0.12`
- L61 `BAG_COLUMN_WIDTH: float = 540.0` — How wide the bag column is; the inspector, the stash and the folds take the rest.
- L64 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L67 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L71 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L72 `SOURCE_TITLE: String = "INVENTORY"`
- L73 `KEY_HINT: String = "ui.inventory.hint"`
- L74 `SOURCE_HINT: String`
- L75 `KEY_IDLE: String = "ui.inventory.idle"`
- L76 `SOURCE_IDLE: String`
- L77 `KEY_HOLDING: String = "ui.inventory.holding"`
- L78 `SOURCE_HOLDING: String`
- L79 `KEY_BAG: String = "ui.inventory.section.bag"`
- L80 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L81 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L82 `SOURCE_ROTATE: String = "Rotate"`
- L83 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L84 `SOURCE_ROTATE_HINT: String`
- L85 `KEY_STASH: String = "ui.inventory.stash"`
- L86 `SOURCE_STASH: String = "STASH (%d)"`
- L87 `KEY_STASH_HINT: String = "ui.inventory.stash.hint"`
- L88 `SOURCE_STASH_HINT: String = "Click an item to pick it up"`
- L89 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L90 `SOURCE_INSPECT: String = "ITEM"`
- L91 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L92 `SOURCE_CRAFTED: String = "%s built - %s"`
- L93 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L94 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L95 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L96 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L97 `KEY_BONUS: String = "ui.inventory.section.bonus"`
- L98 `SOURCE_BONUS: String = "SQUAD BONUS"`
- L99 `KEY_SUMMARY: String = "ui.inventory.summary"`
- L100 `SOURCE_SUMMARY: String = "Placed items: %s"`
- L101 `KEY_SUMMARY_EMPTY: String = "ui.inventory.summary.empty"`
- L102 `SOURCE_SUMMARY_EMPTY: String`
- L103 `KEY_SUMMARY_ENEMIES: String = "ui.inventory.summary.enemies"`
- L104 `SOURCE_SUMMARY_ENEMIES: String = "Enemy side: %s"`
- L105 `KEY_CELLS: String = "ui.inventory.cells"`
- L106 `SOURCE_CELLS: String = "%d of %d cells used"`
- L107 `KEY_CLOSE: String = "ui.inventory.close"`
- L108 `SOURCE_CLOSE: String = "Close"`

State:
- L113 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L116 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L117 `hint_label: Label`
- L118 `summary_label: Label`
- L119 `cells_label: Label`
- L120 `close_button: Button`
- L121 `rotate_button: Button`
- L122 `canvas: InventoryGridCanvas`
- L125 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L127 `inspector: InventoryInspector` — The panel that explains the item under the pointer, including its stone sockets.
- L129 `craft_fold: FoldSection` — The bench, folded away until a player asks for it: most visits do not craft.
- L131 `bonus_fold: FoldSection` — The squad bonus those placed items add, folded the same way.
- L134 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells or the sockets it is…
- L138 `_backdrop: ColorRect`
- L139 `_panel: PanelContainer`
- L140 `_stash_title: Label`
- L141 `_bench: InventoryBenchView`
- L142 `_held_instance_id: int = 0`
- L143 `_held_rotation: int = 0`
- L144 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L145 `_inspected_item_id: String = ""`
- L146 `_inspected_instance_id: int = 0`
- L147 `_pointer: Vector2 = Vector2.ZERO`
- L148 `_pointer_valid: bool = false`
- L149 `_drag_origin: Vector2 = Vector2.ZERO`
- L150 `_dragging: bool = false`

Public API:
- L201-210 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L214-224 `refresh() -> void` — Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
- L228-233 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L237-238 `is_open() -> bool` — True while the window is on screen.
- L242-248 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L252-253 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L257-258 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L262-263 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L267-268 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.

Private:
- L155-161 `_init`
- L164-172 `_ready`
- L177-195 `_input`
- L273-311 `_build_layout`
- L314-338 `_build_header`
- L343-355 `_build_title_row`
- L358-365 `_build_body`
- L368-376 `_build_bag_column`
- L379-398 `_build_grid_well`
- L404-428 `_build_grid_tools`
- L431-437 `_build_stash_area`
- L440-457 `_build_detail_column`
- L460-477 `_build_craft_fold`
- L480-487 `_build_bonus_fold`
- L490-491 `_panel_box`
- L494-504 `_fit_to_viewport`
- L507-511 `_refresh_stash`
- L515-519 `_refresh_inspector`
- L522-542 `_refresh_summary`
- L545-553 `_refresh_cells`
- L556-567 `_refresh_hint`
- L570-579 `_set_inspected`
- L582-610 `_hold`
- L613-625 `_let_go`
- L628-639 `_track_pointer`
- L642-650 `_move_pointer`
- L653-661 `_preview_at_pointer`
- L664-675 `_cell_under_pointer`
- L678-684 `_drop_at_pointer`
- L687-696 `_sync_held_preview`
- L699-704 `_sync_stash_drop`
- L707-710 `_pointer_over`
- L713-714 `_to_local_point`
- L717-719 `_apply_change`
- L722-728 `_stash_held`
- L731-738 `_on_craft_fold_toggled`
- L741-749 `_announce_craft`
- L754-755 `_on_close_pressed`
- L758-762 `_on_backdrop_input`
- L765-771 `_on_cell_pressed`
- L774-776 `_on_cell_hovered`
- L779-783 `_on_item_pressed`
- L786-793 `_on_item_alt_pressed`
- L796-797 `_on_stash_drop_pressed`
- L800-803 `_on_stash_drop_released`
- L806-807 `_on_stash_instance_pressed`
- L810-815 `_on_instance_hovered`
- L818-819 `_on_item_hovered`
- L823-835 `_on_socket_pressed`
- L838-847 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, FoldSection, GameState, HudOptionsChrome, InventoryBenchView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

