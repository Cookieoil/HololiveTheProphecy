<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`893` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared inventory window: the grid the squad is packing, the stash of items that do not fit yet, the inspector that explains whichever item the pointer is on…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L34 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L36 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L40 `PANEL_WIDTH: float = 1180.0`
- L43 `PANEL_HEIGHT: float = 688.0` — The window takes the room a 720-high screen gives it: the item panel and the bench both grew, and the bench's list is the one thing that has to show a recipe ca…
- L45 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L46 `PADDING: int = 14`
- L47 `ROW_SEPARATION: int = 8`
- L48 `COLUMN_SEPARATION: int = 16`
- L49 `CORNER_RADIUS: int = 0`
- L50 `BORDER_WIDTH: int = 2`
- L51 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L52 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L53 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L54 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L56 `TITLE_FONT_SIZE: int = 14`
- L57 `HINT_FONT_SIZE: int = 12`
- L58 `ROW_FONT_SIZE: int = 11`
- L59 `SMALL_FONT_SIZE: int = 10`
- L60 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L61 `FADE_TIME: float = 0.12`
- L63 `BAG_COLUMN_WIDTH: float = 540.0` — How wide the bag column is; the inspector, the stash and the folds take the rest.
- L66 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L69 `DRAG_THRESHOLD: float = 8.0` — How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is about this; a shorter one turns the tremor of a click into a drop…
- L71 `RETURN_TIME: float = 0.18` — How long the piece takes to travel back to the chip it was lifted from, in seconds.
- L75 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L76 `SOURCE_TITLE: String = "INVENTORY"`
- L77 `KEY_HINT: String = "ui.inventory.hint"`
- L78 `SOURCE_HINT: String`
- L79 `KEY_HOLDING: String = "ui.inventory.holding"`
- L80 `SOURCE_HOLDING: String`
- L81 `KEY_BAG: String = "ui.inventory.section.bag"`
- L82 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L83 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L84 `SOURCE_ROTATE: String = "Rotate"`
- L85 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L86 `SOURCE_ROTATE_HINT: String`
- L87 `KEY_STASH: String = "ui.inventory.stash"`
- L88 `SOURCE_STASH: String = "STASH (%d)"`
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
- L99 `KEY_CELLS: String = "ui.inventory.cells"`
- L100 `SOURCE_CELLS: String = "%d of %d cells used"`
- L101 `KEY_CLOSE: String = "ui.inventory.close"`
- L102 `SOURCE_CLOSE: String = "Close"`

State:
- L107 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L110 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L111 `hint_label: Label`
- L112 `cells_label: Label`
- L113 `close_button: Button`
- L114 `rotate_button: Button`
- L115 `canvas: InventoryGridCanvas`
- L118 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L120 `inspector: InventoryInspector` — The panel that explains the item under the pointer.
- L122 `craft_fold: FoldSection` — The bench, folded away until a player asks for it: most visits do not craft.
- L124 `bonus_fold: FoldSection` — The squad bonus those placed items add, folded the same way.
- L126 `bonus_view: InventoryBonusView` — The numbers that bonus is drawn from, rebuilt on every refresh so it states the bag as it stands.
- L129 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells it is aiming at.
- L133 `_backdrop: ColorRect`
- L134 `_panel: PanelContainer`
- L135 `_stash_title: Label`
- L136 `_bench: InventoryBenchView`
- L137 `_held_instance_id: int = 0`
- L138 `_held_rotation: int = 0`
- L139 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L140 `_inspected_item_id: String = ""`
- L141 `_inspected_instance_id: int = 0`
- L144 `_last_slotted_instance_id: int = 0`
- L145 `_pointer: Vector2 = Vector2.ZERO`
- L146 `_pointer_valid: bool = false`
- L147 `_drag_origin: Vector2 = Vector2.ZERO`
- L148 `_dragging: bool = false`
- L149 `_held_from_stash: bool = false`

Public API:
- L200-209 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L213-223 `refresh() -> void` — Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
- L227-232 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L236-237 `is_open() -> bool` — True while the window is on screen.
- L241-247 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L251-252 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
- L256-257 `inspected_item_id() -> String` — The item the inspector is describing, or an empty id while it shows its prompt.
- L261-262 `bench_view() -> InventoryBenchView` — The crafting bench, so tooling can press a real Craft button through it.
- L266-267 `stash_control(instance_id: int) -> Control` — The stash chip for `instance_id`, so tooling can click it where a player would pick it up.

Private:
- L154-160 `_init`
- L163-171 `_ready`
- L176-194 `_input`
- L272-310 `_build_layout`
- L313-337 `_build_header`
- L342-354 `_build_title_row`
- L357-364 `_build_body`
- L367-375 `_build_bag_column`
- L378-397 `_build_grid_well`
- L402-415 `_build_grid_tools`
- L418-424 `_build_stash_area`
- L427-444 `_build_detail_column`
- L447-464 `_build_craft_fold`
- L467-475 `_build_bonus_fold`
- L478-479 `_panel_box`
- L482-492 `_fit_to_viewport`
- L495-499 `_refresh_stash`
- L503-507 `_refresh_inspector`
- L510-514 `_refresh_summary`
- L517-525 `_refresh_cells`
- L528-539 `_refresh_hint`
- L542-551 `_set_inspected`
- L554-590 `_hold`
- L593-596 `_let_go`
- L599-612 `_release_hand`
- L615-626 `_track_pointer`
- L629-637 `_move_pointer`
- L640-648 `_preview_at_pointer`
- L651-662 `_cell_under_pointer`
- L665-673 `_drop_at_pointer`
- L678-689 `_socket_at_drop`
- L692-704 `_sync_held_preview`
- L707-713 `_sync_stash_drop`
- L716-719 `_pointer_over`
- L722-723 `_to_local_point`
- L726-728 `_apply_change`
- L731-738 `_socket_held_into`
- L741-751 `_stash_held`
- L756-764 `_return_held_to_stash`
- L767-769 `_fill_stash_slot`
- L772-779 `_on_craft_fold_toggled`
- L782-790 `_announce_craft`
- L795-796 `_on_close_pressed`
- L799-803 `_on_backdrop_input`
- L806-812 `_on_cell_pressed`
- L815-817 `_on_cell_hovered`
- L820-826 `_on_item_pressed`
- L829-836 `_on_item_alt_pressed`
- L839-840 `_on_stash_drop_pressed`
- L843-846 `_on_stash_drop_released`
- L849-850 `_on_stash_instance_pressed`
- L853-863 `_on_instance_hovered`
- L866-869 `_on_item_hovered`
- L872-879 `_on_socket_pressed`
- L882-891 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, FoldSection, GameState, HudOptionsChrome, InventoryBenchView, InventoryBonusView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventorySockets, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

