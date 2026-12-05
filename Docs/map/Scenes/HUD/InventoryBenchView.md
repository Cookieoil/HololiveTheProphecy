<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryBenchView.gd` — `class_name InventoryBenchView` extends `VBoxContainer`

`266` lines · [back to the map](../../../CODEBASE_MAP.md)

> The crafting bench: one card per recipe, the ones the bag already pays for first. Split out of the bag window because the list is where most of the rule lives -…

Sections: Signals · Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L14 `craft_requested(recipe_id: String)` — The player pressed a recipe's Craft button. Nothing has been built yet.
- L16 `item_hovered(item_id: String)` — The pointer entered a recipe card, so the window can describe that item.

Constants:
- L20 `NAME_FONT_SIZE: int = 13`
- L21 `BODY_FONT_SIZE: int = 11`
- L22 `ROW_SEPARATION: int = 12`
- L23 `CARD_GAP: int = 8`
- L24 `BORDER_WIDTH: int = 2`
- L25 `CORNER_RADIUS: int = 0`
- L28 `ART_FRAME: Vector2 = Vector2(52.0, 52.0)` — The framed square the item's stand-in art sits in. Fixed, and vertically centred, so every card's text starts at the same place no matter what art a row eventua…
- L29 `ART_SIZE: Vector2 = Vector2(44.0, 44.0)`
- L30 `ART_PAD: int = 4`
- L32 `CRAFT_BUTTON_SIZE: Vector2 = Vector2(36.0, 36.0)` — The Craft button, as the square icon button the top bar's actions wear.
- L33 `CARD_BG: Color = Color(0.105, 0.135, 0.185, 1.0)`
- L34 `CARD_BG_READY: Color = Color(0.125, 0.205, 0.215, 1.0)`
- L35 `CARD_BORDER_READY: Color = Color(0.34, 0.62, 0.80, 0.9)`
- L36 `CARD_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L38 `KEY_TITLE: String = "ui.inventory.craft.title"`
- L39 `SOURCE_TITLE: String = "CRAFTING"`
- L40 `KEY_ACTION: String = "ui.inventory.craft.action"`
- L41 `SOURCE_ACTION: String = "Craft"`
- L42 `KEY_EMPTY: String = "ui.inventory.craft.empty"`
- L43 `SOURCE_EMPTY: String`
- L44 `KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"`
- L45 `SOURCE_BUILT_FROM: String = "Built from %s"`

State:
- L50 `state: GameState` — The run whose bag is being read. Set by `setup`.

Public API:
- L61-63 `setup(run: GameState) -> void` — Binds the bench to `run` and draws its cards.
- L67-68 `title_text() -> String` — The band title, so the fold that holds the bench can carry it.
- L72-76 `recipe_ids() -> PackedStringArray` — The recipes as drawn, top to bottom, so a test can read the order back.
- L80-84 `craft_button(recipe_id: String) -> Button` — The Craft button of one recipe, so tooling can press the real one instead of calling the handler.
- L88-100 `refresh() -> void` — Redraws every card from the run's bag.

Private:
- L54-56 `_init`
- L104-116 `_rows`
- L121-126 `_sorts_before`
- L129-134 `_missing_of`
- L137-142 `_definition_of`
- L145-172 `_card`
- L177-194 `_art_frame`
- L197-212 `_card_text`
- L215-229 `_craft_button`
- L234-247 `_card_box`
- L252-255 `_clear_children`
- L259-260 `_on_craft_pressed`
- L263-264 `_on_card_hovered`

Uses: DebugMenuPopup, GameState, InventoryChrome, InventoryItemVisuals, ItemDefinition
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

