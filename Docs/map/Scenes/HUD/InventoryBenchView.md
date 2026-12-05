<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryBenchView.gd` — `class_name InventoryBenchView` extends `VBoxContainer`

`265` lines · [back to the map](../../../CODEBASE_MAP.md)

> The crafting bench: one card per recipe, the ones the bag already pays for first. Split out of the bag window because the list is where most of the rule lives -…

Sections: Signals · Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L14 `craft_requested(recipe_id: String)` — The player pressed a recipe's Craft button. Nothing has been built yet.
- L16 `item_hovered(item_id: String)` — The pointer entered a recipe card, so the window can describe that item.

Constants:
- L20 `NAME_FONT_SIZE: int = 12`
- L21 `SMALL_FONT_SIZE: int = 10`
- L22 `ROW_SEPARATION: int = 8`
- L23 `CARD_GAP: int = 6`
- L24 `BORDER_WIDTH: int = 2`
- L25 `CORNER_RADIUS: int = 0`
- L26 `RECIPE_CELL: float = 6.0`
- L27 `CARD_BG: Color = Color(0.105, 0.135, 0.185, 1.0)`
- L28 `CARD_BG_READY: Color = Color(0.125, 0.205, 0.215, 1.0)`
- L29 `CARD_BORDER_READY: Color = Color(0.34, 0.62, 0.80, 0.9)`
- L30 `CARD_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L32 `KEY_TITLE: String = "ui.inventory.craft.title"`
- L33 `SOURCE_TITLE: String = "CRAFTING (%d ready)"`
- L34 `KEY_ACTION: String = "ui.inventory.craft.action"`
- L35 `SOURCE_ACTION: String = "Craft"`
- L36 `KEY_EMPTY: String = "ui.inventory.craft.empty"`
- L37 `SOURCE_EMPTY: String`
- L38 `KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"`
- L39 `SOURCE_BUILT_FROM: String = "Built from %s"`

State:
- L44 `state: GameState` — The run whose bag is being read. Set by `setup`.

Public API:
- L55-57 `setup(run: GameState) -> void` — Binds the bench to `run` and draws its cards.
- L61-62 `title_text() -> String` — The band title, with how many recipes the bag already pays for.
- L66-70 `recipe_ids() -> PackedStringArray` — The recipes as drawn, top to bottom, so a test can read the order back.
- L74-78 `craft_button(recipe_id: String) -> Button` — The Craft button of one recipe, so tooling can press the real one instead of calling the handler.
- L82-94 `refresh() -> void` — Redraws every card from the run's bag.

Private:
- L48-50 `_init`
- L98-105 `_ready_count`
- L108-120 `_rows`
- L125-130 `_sorts_before`
- L133-138 `_missing_of`
- L141-146 `_definition_of`
- L149-168 `_card`
- L171-195 `_card_text`
- L200-218 `_ingredient_row`
- L221-230 `_craft_button`
- L235-248 `_card_box`
- L251-254 `_clear_children`
- L258-259 `_on_craft_pressed`
- L262-263 `_on_card_hovered`

Uses: DebugMenuPopup, GameState, InventoryItemVisuals, ItemDefinition, ModifierKeys
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

