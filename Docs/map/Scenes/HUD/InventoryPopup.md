<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`863` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L82 `KEY_HOLDING: String = "ui.inventory.holding"`
- L83 `SOURCE_HOLDING: String`
- L84 `KEY_BAG: String = "ui.inventory.section.bag"`
- L85 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L86 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L87 `SOURCE_ROTATE: String = "Rotate"`
- L88 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L89 `SOURCE_ROTATE_HINT: String`
- L90 `KEY_STASH: String = "ui.inventory.stash"`
- L91 `SOURCE_STASH: String = "STASH (%d)"`
- L92 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L93 `SOURCE_INSPECT: String = "ITEM"`
- L94 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L95 `SOURCE_CRAFTED: String = "%s built - %s"`
- L96 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L97 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L98 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L99 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L100 `KEY_BONUS: String = "ui.inventory.section.bonus"`
- L101 `SOURCE_BONUS: String = "SQUAD BONUS"`
- L102 `KEY_CELLS: String = "ui.inventory.cells"`
- L103 `SOURCE_CELLS: String = "%d of %d cells used"`
- L104 `KEY_CLOSE: String = "ui.inventory.close"`
- L105 `SOURCE_CLOSE: String = "Close"`

State:
- L110 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L113 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L114 `hint_label: Label`
- L115 `cells_label: Label`
- L116 `close_button: Button`
- L117 `rotate_button: Button`
- L118 `canvas: InventoryGridCanvas`
- L121 `stash_view: InventoryStashView` — The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it lands there, which is why it is a view of its own rather than a…
- L123 `inspector: InventoryInspector` — The panel that explains the item under the pointer.
- L125 `craft_fold: FoldSection` — The bench, folded away until a player asks for it: most visits do not craft.
- L127 `bonus_fold: FoldSection` — The squad bonus those placed items add, folded the same way.
- L129 `bonus_view: InventoryBonusView` — The numbers that bonus is drawn from, rebuilt on every refresh so it states the bag as it stands.
- L132 `held_preview: InventoryHeldPreview` — The piece the player is carrying, drawn under the pointer so a player can still read what they hold while the pointer travels to the cells it is aiming at.
- L136 `_backdrop: ColorRect`
- L137 `_panel: PanelContainer`
- L138 `_stash_title: Label`
- L139 `_bench: InventoryBenchView`
- L140 `_held_instance_id: int = 0`
- L141 `_held_rotation: int = 0`
- L142 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L143 `_inspected_item_id: String = ""`
- L144 `_inspected_instance_id: int = 0`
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
- L403-416 `_build_grid_tools`
- L419-425 `_build_stash_area`
- L428-445 `_build_detail_column`
- L448-465 `_build_craft_fold`
- L468-476 `_build_bonus_fold`
- L479-480 `_panel_box`
- L483-493 `_fit_to_viewport`
- L496-500 `_refresh_stash`
- L504-508 `_refresh_inspector`
- L511-515 `_refresh_summary`
- L518-526 `_refresh_cells`
- L529-540 `_refresh_hint`
- L543-552 `_set_inspected`
- L555-585 `_hold`
- L588-591 `_let_go`
- L594-607 `_release_hand`
- L610-621 `_track_pointer`
- L624-632 `_move_pointer`
- L635-643 `_preview_at_pointer`
- L646-657 `_cell_under_pointer`
- L660-666 `_drop_at_pointer`
- L669-681 `_sync_held_preview`
- L684-690 `_sync_stash_drop`
- L693-696 `_pointer_over`
- L699-700 `_to_local_point`
- L703-705 `_apply_change`
- L708-715 `_socket_held_into`
- L718-728 `_stash_held`
- L733-741 `_return_held_to_stash`
- L744-746 `_fill_stash_slot`
- L749-756 `_on_craft_fold_toggled`
- L759-767 `_announce_craft`
- L772-773 `_on_close_pressed`
- L776-780 `_on_backdrop_input`
- L783-789 `_on_cell_pressed`
- L792-794 `_on_cell_hovered`
- L797-803 `_on_item_pressed`
- L806-813 `_on_item_alt_pressed`
- L816-817 `_on_stash_drop_pressed`
- L820-823 `_on_stash_drop_released`
- L826-827 `_on_stash_instance_pressed`
- L830-835 `_on_instance_hovered`
- L838-839 `_on_item_hovered`
- L842-849 `_on_socket_pressed`
- L852-861 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, FoldSection, GameState, HudOptionsChrome, InventoryBenchView, InventoryBonusView, InventoryChrome, InventoryGridCanvas, InventoryHeldPreview, InventoryInspector, InventoryItemVisuals, InventorySockets, InventoryStashView, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

