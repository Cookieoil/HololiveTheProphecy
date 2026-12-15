<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryBenchView.gd` — `class_name InventoryBenchView` extends `VBoxContainer`

`260` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L29 `ART_FRAME: Vector2 = Vector2(52.0, 52.0)` — The width the item's stand-in art holds, vertically centred, so every card's text starts at the same place no matter what art a row eventually carries. The art…
- L30 `ART_SIZE: Vector2 = Vector2(44.0, 44.0)`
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

State:
- L48 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L51 `tooltip_guard: Callable = Callable()` — Answers `(item_id, instance_id)` true when the window already describes the item, so the floating hover card stays shut instead of repeating the item viewer.

Public API:
- L62-64 `setup(run: GameState) -> void` — Binds the bench to `run` and draws its cards.
- L68-69 `title_text() -> String` — The band title, so the fold that holds the bench can carry it.
- L73-77 `recipe_ids() -> PackedStringArray` — The recipes as drawn, top to bottom, so a test can read the order back.
- L81-85 `craft_button(recipe_id: String) -> Button` — The Craft button of one recipe, so tooling can press the real one instead of calling the handler.
- L89-101 `refresh() -> void` — Redraws every card from the run's bag.

Private:
- L55-57 `_init`
- L105-117 `_rows`
- L120-125 `_sorts_before`
- L128-133 `_missing_of`
- L136-141 `_definition_of`
- L144-164 `_card`
- L167-184 `_art_frame`
- L187-194 `_tooltip_content`
- L197-212 `_card_text`
- L215-227 `_craft_button`
- L230-243 `_card_box`
- L246-249 `_clear_children`
- L253-254 `_on_craft_pressed`
- L257-258 `_on_card_hovered`

Uses: DebugMenuPopup, GameState, HudTooltipOverlay, InventoryItemVisuals, InventoryTooltipBuilder, ItemDefinition
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventorySidebar.gd
Loads: —

