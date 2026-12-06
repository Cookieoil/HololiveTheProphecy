<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/ItemDefinition.gd` — `class_name ItemDefinition` extends `RefCounted`

`243` lines · [back to the map](../../../CODEBASE_MAP.md)

> One entry of `res://Data/json/items.json`: what an item is called and looks like on its card, which cells it takes, what it is built from, and which combat numb…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L17 `TIER_COMPONENT: String = "component"` — A base item that is bought or granted and can be eaten by a recipe.
- L19 `TIER_FINISHED: String = "finished"` — An item built out of components. It declares a recipe; a component does not.
- L23 `TIER_STONE: String = "stone"` — A one-cell stone: it adds its own numbers like any other piece, and never declares a recipe. A stone is also the only tier that declares a `stone_effect`, which…
- L24 `TIERS: PackedStringArray`
- L26 `SCOPE_ALLIES: String = "allies"` — The side of the exchange an item speaks to.
- L27 `SCOPE_ENEMIES: String = "enemies"`
- L28 `SCOPES: PackedStringArray = [SCOPE_ALLIES, SCOPE_ENEMIES]`
- L31 `KEY_STONE_SLOTS: String = "stone_slots"` — How many stones an item can hold. Slot 0 is the primary slot - the stone there replaces the item's own effect - and every later slot adds to it at the stone's s…
- L32 `KEY_STONE_EFFECT: String = "stone_effect"`
- L33 `KEY_STONE_PRIMARY: String = "primary"`
- L34 `KEY_STONE_SECONDARY: String = "secondary"`
- L36 `MAX_STONE_SLOTS: int = 3` — The widest a socket row may get, so a typo cannot draw a strip of slots nobody can fill.

State:
- L41 `item_id: String = ""` — The id its recipe and a grant name it by.
- L43 `display_name: String = ""` — The name the card draws. English source; localization rewrites it.
- L45 `description: String = ""` — The prose under the name. English source; localization rewrites it.
- L47 `tier: String = TIER_COMPONENT` — `TIER_COMPONENT` or `TIER_FINISHED`.
- L49 `cost: int = 0` — What a shop charges for it, in gold. Never read by combat.
- L51 `shape: ItemShape = ItemShape.from_rect(1, 1)` — The cells it covers. Always valid; a missing `shape` is one cell.
- L53 `recipe: PackedStringArray = PackedStringArray()` — The component ids this item consumes, empty for a component.
- L55 `scope: String = SCOPE_ALLIES` — `SCOPE_ALLIES` (the default) or `SCOPE_ENEMIES`.
- L57 `modifiers: Dictionary = {}` — The combat numbers it changes, keyed by `ModifierKeys` vocabulary.
- L60 `stone_slots: int = 0` — How many stones it can hold. A finished item always offers at least one; a stone and a loose component offer none.
- L63 `stone_effect: Dictionary = {}` — What the stone does once socketed: `{"primary": {...}, "secondary": {...}}`, each block a `StoneEffect` mechanic. Empty for everything that is not a stone.

Public API:
- L69-75 `static modifier_keys() -> PackedStringArray` — Every key an item may declare: the shared modifier vocabulary minus `scale_per_stack`, which only a status can use because only a status has stacks to count.
- L79-80 `static is_modifier_key(key: String) -> bool` — True when `key` is one of the modifier keys an item may declare.
- L86-99 `static from_data(id: String, entry: Dictionary) -> ItemDefinition` — Builds a definition from one parsed `items.json` entry. A malformed entry yields a definition whose numbers are neutral rather than an exception, because the da…
- L104-105 `static value_of(value: Variant) -> float` — A number from a parsed JSON value. JSON gives a number as a float and a hand edit may leave a string, so both are accepted.
- L111-116 `static find(definitions: Dictionary, item_id: String) -> ItemDefinition` — The definition `item_id` names in `definitions`, or null when there is none. A dictionary lookup hands back a `Variant`, and `as` on one is an unsafe cast the p…
- L120-121 `has_modifiers() -> bool` — True when the item changes at least one combat number.
- L125-126 `is_stone() -> bool` — True when the item is a stone rather than equipment.
- L130-131 `has_stone_effect() -> bool` — True when the item declares what it does once socketed. Only a stone does.
- L135-136 `has_stone_slots() -> bool` — True when the item offers at least one place to put a stone.
- L140-141 `modifier(key: String) -> float` — The declared amount for one modifier key, or `fallback` when the item does not declare it.
- L147-153 `power() -> int` — The item's numeric weight: how much it changes, ignoring direction. A socketed stone derives its magnitudes from this, which is what makes the same stone worth…
- L159-169 `primary_stat() -> String` — The modifier this item is *about*: the largest magnitude it declares, ties broken by the shared vocabulary's own order so two reads of one definition never disa…
- L175-178 `applies_to(unit: Unit) -> bool` — True when this item is on the side `unit` belongs to. An item with nobody on the end it names touches nobody there, which is why an unattributed number never pi…
- L182-191 `buildable_from(owned: Dictionary) -> bool` — True when this item can be built right now out of `owned` (item id -> count).

Private:
- L195-203 `_shape_of`
- L206-216 `_recipe_of`
- L219-226 `_modifiers_of`
- L231-241 `_stone_effect_of`

Uses: ItemShape, ModifierKeys, Unit
Used by: Core/DataLoader.gd, Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, Core/Inventory/InventorySockets.gd, Core/Inventory/StoneEffect.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, Core/Save/RunSaveSerializer.gd, GDTest/GridInventoryTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Tools/ItemRules.gd
Loads: —

