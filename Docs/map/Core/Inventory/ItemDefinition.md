<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/ItemDefinition.gd` — `class_name ItemDefinition` extends `RefCounted`

`256` lines · [back to the map](../../../CODEBASE_MAP.md)

> One entry of `res://Data/json/items.json`: what an item is called and looks like on its card, which cells it takes, what it is built from, which combat numbers…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L22 `TIER_COMPONENT: String = "component"` — A fragment that is bought or granted and can be eaten by a recipe. Stats only, no socket.
- L25 `TIER_FINISHED: String = "finished"` — A completed item built out of fragments. It declares a recipe, a real `item_effect` and at least one stone slot.
- L29 `TIER_STONE: String = "stone"` — A one-cell stone: it adds its own numbers like any other fragment, and never declares a recipe or a socket. A stone is also the only tier that declares a `stone…
- L30 `TIERS: PackedStringArray`
- L32 `SCOPE_ALLIES: String = "allies"` — The side of the exchange an item speaks to.
- L33 `SCOPE_ENEMIES: String = "enemies"`
- L34 `SCOPES: PackedStringArray = [SCOPE_ALLIES, SCOPE_ENEMIES]`
- L38 `KEY_STONE_SLOTS: String = "stone_slots"` — How many stones an item can hold. Slot 0 is the primary slot - the stone there twists the item's own mechanic at full strength - and every later slot compounds…
- L39 `KEY_STONE_EFFECT: String = "stone_effect"`
- L40 `KEY_STONE_PRIMARY: String = "primary"`
- L41 `KEY_STONE_SECONDARY: String = "secondary"`
- L43 `KEY_ITEM_EFFECT: String = "item_effect"` — The mechanic a completed item has of its own, which is what a stone then rewrites.
- L45 `MAX_STONE_SLOTS: int = 3` — The widest a socket row may get, so a typo cannot draw a strip of slots nobody can fill.

State:
- L50 `item_id: String = ""` — The id its recipe and a grant name it by.
- L52 `display_name: String = ""` — The name the card draws. English source; localization rewrites it.
- L54 `description: String = ""` — The prose under the name. English source; localization rewrites it.
- L56 `tier: String = TIER_COMPONENT` — `TIER_COMPONENT` or `TIER_FINISHED`.
- L58 `cost: int = 0` — What a shop charges for it, in gold. Never read by combat.
- L60 `shape: ItemShape = ItemShape.from_rect(1, 1)` — The cells it covers. Always valid; a missing `shape` is one cell.
- L62 `recipe: PackedStringArray = PackedStringArray()` — The component ids this item consumes, empty for a component.
- L64 `scope: String = SCOPE_ALLIES` — `SCOPE_ALLIES` (the default) or `SCOPE_ENEMIES`.
- L66 `modifiers: Dictionary = {}` — The combat numbers it changes, keyed by `ModifierKeys` vocabulary.
- L69 `stone_slots: int = 0` — How many stones it can hold. A finished item always offers at least one; a stone and a loose component offer none.
- L73 `item_effect: Dictionary = {}` — The mechanic this item has of its own: `{trigger, action, amount/step, cap, side, ...}`, one authored block in the vocabulary of `Core/Inventory/StoneEffect.gd`…
- L76 `stone_effect: Dictionary = {}` — What the stone does once socketed: `{"primary": {...}, "secondary": {...}}`, each block a `StoneEffect` operator. Empty for everything that is not a stone.

Public API:
- L82-88 `static modifier_keys() -> PackedStringArray` — Every key an item may declare: the shared modifier vocabulary minus `scale_per_stack`, which only a status can use because only a status has stacks to count.
- L92-93 `static is_modifier_key(key: String) -> bool` — True when `key` is one of the modifier keys an item may declare.
- L99-113 `static from_data(id: String, entry: Dictionary) -> ItemDefinition` — Builds a definition from one parsed `items.json` entry. A malformed entry yields a definition whose numbers are neutral rather than an exception, because the da…
- L118-119 `static value_of(value: Variant) -> float` — A number from a parsed JSON value. JSON gives a number as a float and a hand edit may leave a string, so both are accepted.
- L125-130 `static find(definitions: Dictionary, item_id: String) -> ItemDefinition` — The definition `item_id` names in `definitions`, or null when there is none. A dictionary lookup hands back a `Variant`, and `as` on one is an unsafe cast the p…
- L134-135 `has_modifiers() -> bool` — True when the item changes at least one combat number.
- L139-140 `is_stone() -> bool` — True when the item is a stone rather than equipment.
- L144-145 `has_stone_effect() -> bool` — True when the item declares what it does once socketed. Only a stone does.
- L151-152 `has_item_effect() -> bool` — True when the item has a mechanic of its own rather than only numbers. Only a finished item does, and the data gate refuses a finished item without one: an upgr…
- L156-157 `has_stone_slots() -> bool` — True when the item offers at least one place to put a stone.
- L161-162 `modifier(key: String) -> float` — The declared amount for one modifier key, or `fallback` when the item does not declare it.
- L169-179 `primary_stat() -> String` — The modifier this item is *about*: the largest magnitude it declares, ties broken by the shared vocabulary's own order so two reads of one definition never disa…
- L185-188 `applies_to(unit: Unit) -> bool` — True when this item is on the side `unit` belongs to. An item with nobody on the end it names touches nobody there, which is why an unattributed number never pi…
- L192-201 `buildable_from(owned: Dictionary) -> bool` — True when this item can be built right now out of `owned` (item id -> count).

Private:
- L205-213 `_shape_of`
- L216-226 `_recipe_of`
- L229-236 `_modifiers_of`
- L239-244 `_block_of`
- L247-254 `_stone_effect_of`

Uses: ItemShape, ModifierKeys, Unit
Used by: Core/DataLoader.gd, Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, Core/Inventory/InventorySockets.gd, Core/Inventory/StoneEffect.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, Core/Save/RunSaveSerializer.gd, GDTest/GridInventoryTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryTooltipWrapTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemShapeIconTest.gd, GDTest/ItemSocketTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd, Scenes/HUD/InventoryTooltipBuilder.gd, Tools/ItemRules.gd
Loads: —

