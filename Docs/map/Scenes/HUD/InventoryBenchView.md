<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryBenchView.gd` — `class_name InventoryBenchView` extends `VBoxContainer`

`343` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L29 `INGREDIENT_CELL: float = 5.0` — One ingredient's framed silhouette: a cell big enough to name the shape it is, small enough that a three-part recipe still fits beside the item's name.
- L30 `INGREDIENT_PAD: int = 2`
- L31 `INGREDIENT_GAP: int = 4`
- L34 `INGREDIENT_MISSING_ALPHA: float = 0.4` — An ingredient the bag does not own yet: dimmed rather than hidden, so the shape of what is still missing is on the card and the one that is in the bag is the on…
- L36 `PREVIEW_CELL: float = 9.0` — The readout the hovered ingredient is repeated in, at the right of the card.
- L38 `CRAFT_BUTTON_SIZE: Vector2 = Vector2(30.0, 30.0)` — The Craft button, as the square icon button the top bar's actions wear.
- L39 `CARD_BG: Color = Color(0.105, 0.135, 0.185, 1.0)`
- L40 `CARD_BG_READY: Color = Color(0.125, 0.205, 0.215, 1.0)`
- L41 `CARD_BORDER_READY: Color = Color(0.34, 0.62, 0.80, 0.9)`
- L42 `CARD_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L44 `KEY_TITLE: String = "ui.inventory.craft.title"`
- L45 `SOURCE_TITLE: String = "CRAFTING"`
- L46 `KEY_ACTION: String = "ui.inventory.craft.action"`
- L47 `SOURCE_ACTION: String = "Craft"`
- L48 `KEY_EMPTY: String = "ui.inventory.craft.empty"`
- L49 `SOURCE_EMPTY: String`
- L50 `KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"`
- L51 `SOURCE_BUILT_FROM: String = "Built from %s"`

State:
- L56 `state: GameState` — The run whose bag is being read. Set by `setup`.

Public API:
- L67-69 `setup(run: GameState) -> void` — Binds the bench to `run` and draws its cards.
- L75-76 `title_text() -> String` — The band title. Which recipes are payable is read off the cards' own lit ingredient icons (`InventoryItemVisuals.OK_COLOR` on a part the bag pays for, dimmed ot…
- L80-84 `recipe_ids() -> PackedStringArray` — The recipes as drawn, top to bottom, so a test can read the order back.
- L88-92 `craft_button(recipe_id: String) -> Button` — The Craft button of one recipe, so tooling can press the real one instead of calling the handler.
- L96-108 `refresh() -> void` — Redraws every card from the run's bag.

Private:
- L60-62 `_init`
- L112-124 `_rows`
- L129-134 `_sorts_before`
- L137-142 `_missing_of`
- L145-150 `_definition_of`
- L153-176 `_card`
- L179-197 `_card_text`
- L203-215 `_ingredient_icons`
- L218-232 `_ingredient_icon`
- L235-245 `_ingredient_box`
- L249-255 `_ingredient_readout`
- L258-272 `_craft_button`
- L277-290 `_card_box`
- L293-296 `_clear_children`
- L301-306 `_clear`
- L310-311 `_on_craft_pressed`
- L314-315 `_on_card_hovered`
- L321-337 `_on_ingredient_hovered`
- L340-341 `_on_ingredient_unhovered`

Uses: DebugMenuPopup, GameState, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, ModifierKeys
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

