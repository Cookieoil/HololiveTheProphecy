<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.gd` — `class_name InventoryPopup` extends `Control`

`604` lines · [back to the map](../../../CODEBASE_MAP.md)

> The shared bag window: the grid, the stash of items that do not fit yet, and the crafting bench. Reading order matches the decision. The grid is what the squad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L17 `closed` — The window closed itself (its close button, a click on the backdrop or Escape).
- L19 `inventory_changed` — The bag changed, so the owner can re-read the run (the modifiers are already in sync).

Constants:
- L23 `PANEL_WIDTH: float = 880.0`
- L24 `PANEL_HEIGHT: float = 560.0`
- L26 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L27 `PADDING: int = 14`
- L28 `ROW_SEPARATION: int = 8`
- L29 `COLUMN_SEPARATION: int = 16`
- L30 `CORNER_RADIUS: int = 0`
- L31 `BORDER_WIDTH: int = 2`
- L32 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)`
- L34 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — The palette the pile viewer and the debug palette share, so the three panels are one chrome.
- L35 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L36 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L37 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L38 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L39 `TITLE_FONT_SIZE: int = 14`
- L40 `HINT_FONT_SIZE: int = 12`
- L41 `ROW_FONT_SIZE: int = 11`
- L42 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L43 `FADE_TIME: float = 0.12`
- L45 `BENCH_WIDTH: float = 330.0` — How wide the crafting column is; the grid keeps the rest.
- L49 `KEY_TITLE: String = "ui.inventory.title"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L50 `SOURCE_TITLE: String = "SHARED BAG"`
- L51 `KEY_HINT: String = "ui.inventory.hint"`
- L52 `SOURCE_HINT: String`
- L53 `KEY_IDLE: String = "ui.inventory.idle"`
- L54 `SOURCE_IDLE: String`
- L55 `KEY_HOLDING: String = "ui.inventory.holding"`
- L56 `SOURCE_HOLDING: String`
- L57 `KEY_STASH: String = "ui.inventory.stash"`
- L58 `SOURCE_STASH: String = "STASH (%d)"`
- L59 `KEY_STASH_EMPTY: String = "ui.inventory.stash.empty"`
- L60 `SOURCE_STASH_EMPTY: String = "Empty - every item is placed."`
- L61 `KEY_CRAFT: String = "ui.inventory.craft"`
- L62 `SOURCE_CRAFT: String = "CRAFTING"`
- L63 `KEY_CRAFT_ACTION: String = "ui.inventory.craft.action"`
- L64 `SOURCE_CRAFT_ACTION: String = "Craft"`
- L65 `KEY_CRAFT_NEED: String = "ui.inventory.craft.need"`
- L66 `SOURCE_CRAFT_NEED: String = "needs %s"`
- L67 `KEY_CRAFTED: String = "ui.inventory.crafted"`
- L68 `SOURCE_CRAFTED: String = "%s built - %s"`
- L69 `KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"`
- L70 `SOURCE_CRAFTED_PLACED: String = "placed in the bag"`
- L71 `KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"`
- L72 `SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"`
- L73 `KEY_SUMMARY: String = "ui.inventory.summary"`
- L74 `SOURCE_SUMMARY: String = "Squad bonus: %s"`
- L75 `KEY_SUMMARY_EMPTY: String = "ui.inventory.summary.empty"`
- L76 `SOURCE_SUMMARY_EMPTY: String = "Squad bonus: none - place an item."`
- L77 `KEY_CELLS: String = "ui.inventory.cells"`
- L78 `SOURCE_CELLS: String = "%d of %d cells used"`
- L79 `KEY_CLOSE: String = "ui.inventory.close"`
- L80 `SOURCE_CLOSE: String = "Close"`
- L84 `STAT_LABELS: Dictionary = {` — What each modifier key is called in the summary strip, as `[key, english]` so the line reads in the player's language while the number stays the number the pipe…

State:
- L98 `state: GameState` — The run whose bag this window shows. Set by the binding before `open_with`.
- L101 `title_label: Label` — The window's own controls, exposed so tooling can click them with real input and read the result back without reaching into private state.
- L102 `hint_label: Label`
- L103 `summary_label: Label`
- L104 `cells_label: Label`
- L105 `close_button: Button`
- L106 `canvas: InventoryGridCanvas`
- L107 `stash_row: HBoxContainer`
- L108 `craft_list: VBoxContainer`
- L112 `_backdrop: ColorRect`
- L113 `_panel: PanelContainer`
- L114 `_bench: VBoxContainer`
- L115 `_held_instance_id: int = 0`
- L116 `_held_rotation: int = 0`
- L117 `_hover_cell: Vector2i = Vector2i(-1, -1)`
- L118 `_stash_title: Label`

Public API:
- L164-172 `open_with(run: GameState) -> void` — Shows the window for `run` and redraws it from the bag as it stands.
- L176-183 `refresh() -> void` — Redraws the grid, the stash, the bench and the summary from the run's bag.
- L187-192 `close_popup() -> void` — Closes the window. The owner re-reads nothing: nothing about the board changed.
- L196-197 `is_open() -> bool` — True while the window is on screen.
- L201-205 `rotate_held() -> void` — Turns the item in hand a quarter clockwise and previews it where the pointer last was.
- L209-210 `held_instance_id() -> int` — The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.

Private:
- L122-128 `_init`
- L131-139 `_ready`
- L144-159 `_input`
- L214-248 `_build_layout`
- L251-274 `_build_header`
- L277-283 `_build_body`
- L286-313 `_build_grid_column`
- L316-338 `_build_bench`
- L341-347 `_label`
- L350-356 `_panel_box`
- L359-369 `_fit_to_viewport`
- L372-373 `_copy`
- L376-393 `_refresh_stash`
- L396-406 `_refresh_bench`
- L409-435 `_craft_row`
- L438-458 `_refresh_summary`
- L461-469 `_refresh_hint`
- L472-480 `_stat_text`
- L483-487 `_names`
- L490-492 `_item_name`
- L495-505 `_hold`
- L508-515 `_let_go`
- L518-524 `_preview_at_pointer`
- L527-529 `_apply_change`
- L532-538 `_announce_craft`
- L541-544 `_clear_children`
- L548-549 `_on_close_pressed`
- L552-556 `_on_backdrop_input`
- L559-565 `_on_cell_pressed`
- L568-570 `_on_cell_hovered`
- L573-577 `_on_item_pressed`
- L580-587 `_on_item_alt_pressed`
- L590-591 `_on_stash_pressed`
- L594-602 `_on_craft_pressed`

Uses: AccessibilityProfile, DebugMenuPopup, GameState, InventoryGridCanvas, ItemDefinition, ModifierKeys, PlacedItem, TranslationLoader
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd
Loads: —

