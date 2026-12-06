<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/ItemDefinition.gd` — `class_name ItemDefinition` extends `RefCounted`

`263` lines · [back to the map](../../../CODEBASE_MAP.md)

> One entry of `res://Data/json/items.json`: what an item is called and looks like on its card, which cells it takes, what it is built from, which combat numbers…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L26 `TIER_COMPONENT: String = "component"` — A fragment that is bought or granted and can be eaten by a recipe. Stats only, no socket.
- L29 `TIER_FINISHED: String = "finished"` — A completed item built out of fragments. It declares a recipe, a real `item_effect` and at least one stone slot.
- L33 `TIER_STONE: String = "stone"` — A one-cell stone: it adds its own numbers like any other fragment, and never declares a recipe or a socket. A stone is also the only tier that declares a `stone…
- L34 `TIERS: PackedStringArray`
- L36 `SCOPE_ALLIES: String = "allies"` — The side of the exchange an item speaks to.
- L37 `SCOPE_ENEMIES: String = "enemies"`
- L38 `SCOPES: PackedStringArray = [SCOPE_ALLIES, SCOPE_ENEMIES]`
- L42 `KEY_STONE_SLOTS: String = "stone_slots"` — How many stones an item can hold. Slot 0 is the primary slot - the stone there twists the item's own mechanic at full strength - and every later slot compounds…
- L43 `KEY_STONE_EFFECT: String = "stone_effect"`
- L44 `KEY_STONE_PRIMARY: String = "primary"`
- L45 `KEY_STONE_SECONDARY: String = "secondary"`
- L47 `KEY_ITEM_EFFECT: String = "item_effect"` — The mechanic a completed item has of its own, which is what a stone then rewrites.
- L49 `MAX_STONE_SLOTS: int = 3` — The widest a socket row may get, so a typo cannot draw a strip of slots nobody can fill.

State:
- L54 `item_id: String = ""` — The id its recipe and a grant name it by.
- L56 `display_name: String = ""` — The name the card draws. English source; localization rewrites it.
- L58 `description: String = ""` — The prose under the name. English source; localization rewrites it.
- L60 `tier: String = TIER_COMPONENT` — `TIER_COMPONENT` or `TIER_FINISHED`.
- L62 `cost: int = 0` — What a shop charges for it, in gold. Never read by combat.
- L64 `shape: ItemShape = ItemShape.from_rect(1, 1)` — The cells it covers. Always valid; a missing `shape` is one cell.
- L66 `recipe: PackedStringArray = PackedStringArray()` — The component ids this item consumes, empty for a component.
- L68 `scope: String = SCOPE_ALLIES` — `SCOPE_ALLIES` (the default) or `SCOPE_ENEMIES`.
- L70 `modifiers: Dictionary = {}` — The combat numbers it changes, keyed by `ModifierKeys` vocabulary.
- L73 `stone_slots: int = 0` — How many stones it can hold. A finished item always offers at least one; a stone and a loose component offer none.
- L77 `item_effect: Dictionary = {}` — The mechanic this item has of its own: `{trigger, action, amount/step, cap, side, ...}`, one authored block in the vocabulary of `Core/Inventory/StoneEffect.gd`…
- L80 `stone_effect: Dictionary = {}` — What the stone does once socketed: `{"primary": {...}, "secondary": {...}}`, each block a `StoneEffect` operator. Empty for everything that is not a stone.

Public API:
- L86-92 `static modifier_keys() -> PackedStringArray` — Every key an item may declare: the shared modifier vocabulary minus `scale_per_stack`, which only a status can use because only a status has stacks to count.
- L96-97 `static is_modifier_key(key: String) -> bool` — True when `key` is one of the modifier keys an item may declare.
- L103-117 `static from_data(id: String, entry: Dictionary) -> ItemDefinition` — Builds a definition from one parsed `items.json` entry. A malformed entry yields a definition whose numbers are neutral rather than an exception, because the da…
- L122-123 `static value_of(value: Variant) -> float` — A number from a parsed JSON value. JSON gives a number as a float and a hand edit may leave a string, so both are accepted.
- L129-134 `static find(definitions: Dictionary, item_id: String) -> ItemDefinition` — The definition `item_id` names in `definitions`, or null when there is none. A dictionary lookup hands back a `Variant`, and `as` on one is an unsafe cast the p…
- L138-139 `has_modifiers() -> bool` — True when the item changes at least one combat number.
- L143-144 `is_stone() -> bool` — True when the item is a stone rather than equipment.
- L148-149 `has_stone_effect() -> bool` — True when the item declares what it does once socketed. Only a stone does.
- L155-156 `has_item_effect() -> bool` — True when the item has a mechanic of its own rather than only numbers. Only a finished item does, and the data gate refuses a finished item without one: an upgr…
- L160-161 `has_stone_slots() -> bool` — True when the item offers at least one place to put a stone.
- L165-166 `modifier(key: String) -> float` — The declared amount for one modifier key, or `fallback` when the item does not declare it.
- L173-183 `primary_stat() -> String` — The modifier this item is *about*: the largest magnitude it declares, ties broken by the shared vocabulary's own order so two reads of one definition never disa…
- L189-192 `applies_to(unit: Unit) -> bool` — True when this item is on the side `unit` belongs to. An item with nobody on the end it names touches nobody there, which is why an unattributed number never pi…
- L196-205 `buildable_from(owned: Dictionary) -> bool` — True when this item can be built right now out of `owned` (item id -> count).

Private:
- L209-217 `_shape_of`
- L220-230 `_recipe_of`
- L233-240 `_modifiers_of`
- L245-250 `_block_of`
- L254-261 `_stone_effect_of`

Uses: ItemShape, ModifierKeys, Unit
Used by: Core/DataLoader.gd, Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, Core/Inventory/InventorySockets.gd, Core/Inventory/StoneEffect.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, Core/Save/RunSaveSerializer.gd, GDTest/GridInventoryTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Tools/ItemRules.gd
Loads: —

