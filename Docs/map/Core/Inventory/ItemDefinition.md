<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/ItemDefinition.gd` — `class_name ItemDefinition` extends `RefCounted`

`173` lines · [back to the map](../../../CODEBASE_MAP.md)

> One entry of `res://Data/json/items.json`: what an item is called and looks like on its card, which cells it takes, what it is built from, and which combat numb…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L17 `TIER_COMPONENT: String = "component"` — A base item that is bought or granted and can be eaten by a recipe.
- L19 `TIER_FINISHED: String = "finished"` — An item built out of components. It declares a recipe; a component does not.
- L22 `TIER_STONE: String = "stone"` — A one-cell stone: it adds its own numbers like any other piece, and never declares a recipe. The tier is the marker the window reads to know a stone is a stone…
- L23 `TIERS: PackedStringArray`
- L25 `SCOPE_ALLIES: String = "allies"` — The side of the exchange an item speaks to.
- L26 `SCOPE_ENEMIES: String = "enemies"`
- L27 `SCOPES: PackedStringArray = [SCOPE_ALLIES, SCOPE_ENEMIES]`

State:
- L32 `item_id: String = ""` — The id its recipe and a grant name it by.
- L34 `display_name: String = ""` — The name the card draws. English source; localization rewrites it.
- L36 `description: String = ""` — The prose under the name. English source; localization rewrites it.
- L38 `tier: String = TIER_COMPONENT` — `TIER_COMPONENT` or `TIER_FINISHED`.
- L40 `cost: int = 0` — What a shop charges for it, in gold. Never read by combat.
- L42 `shape: ItemShape = ItemShape.from_rect(1, 1)` — The cells it covers. Always valid; a missing `shape` is one cell.
- L44 `recipe: PackedStringArray = PackedStringArray()` — The component ids this item consumes, empty for a component.
- L46 `scope: String = SCOPE_ALLIES` — `SCOPE_ALLIES` (the default) or `SCOPE_ENEMIES`.
- L48 `modifiers: Dictionary = {}` — The combat numbers it changes, keyed by `ModifierKeys` vocabulary.

Public API:
- L54-60 `static modifier_keys() -> PackedStringArray` — Every key an item may declare: the shared modifier vocabulary minus `scale_per_stack`, which only a status can use because only a status has stacks to count.
- L64-65 `static is_modifier_key(key: String) -> bool` — True when `key` is one of the modifier keys an item may declare.
- L71-82 `static from_data(id: String, entry: Dictionary) -> ItemDefinition` — Builds a definition from one parsed `items.json` entry. A malformed entry yields a definition whose numbers are neutral rather than an exception, because the da…
- L87-88 `static value_of(value: Variant) -> float` — A number from a parsed JSON value. JSON gives a number as a float and a hand edit may leave a string, so both are accepted.
- L94-99 `static find(definitions: Dictionary, item_id: String) -> ItemDefinition` — The definition `item_id` names in `definitions`, or null when there is none. A dictionary lookup hands back a `Variant`, and `as` on one is an unsafe cast the p…
- L103-104 `has_modifiers() -> bool` — True when the item changes at least one combat number.
- L108-109 `is_stone() -> bool` — True when the item is a stone rather than equipment.
- L113-114 `modifier(key: String) -> float` — The declared amount for one modifier key, or `fallback` when the item does not declare it.
- L120-123 `applies_to(unit: Unit) -> bool` — True when this item is on the side `unit` belongs to. An item with nobody on the end it names touches nobody there, which is why an unattributed number never pi…
- L127-136 `buildable_from(owned: Dictionary) -> bool` — True when this item can be built right now out of `owned` (item id -> count).

Private:
- L140-148 `_shape_of`
- L151-161 `_recipe_of`
- L164-171 `_modifiers_of`

Uses: ItemShape, ModifierKeys, Unit
Used by: Core/DataLoader.gd, Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, Core/Save/RunSaveSerializer.gd, GDTest/GridInventoryTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Tools/ItemRules.gd
Loads: —

