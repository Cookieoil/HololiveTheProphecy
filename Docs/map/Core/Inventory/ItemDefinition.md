<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/ItemDefinition.gd` — `class_name ItemDefinition` extends `RefCounted`

`243` lines · [back to the map](../../../CODEBASE_MAP.md)

> One entry of `res://Data/json/items.json`: what an item is called and looks like on its card, which cells it takes, what it is built from, and which combat numb…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L17 `TIER_COMPONENT: String = "component"` — A base item that is bought or granted and can be eaten by a recipe.
- L19 `TIER_FINISHED: String = "finished"` — An item built out of components. It declares a recipe; a component does not.
- L22 `TIER_STONE: String = "stone"` — A one-cell stone: socketed into another item it changes that item's proc, and placed on the grid it simply adds its own numbers. A stone never declares a recipe…
- L23 `TIERS: PackedStringArray`
- L25 `MAX_STONE_SLOTS: int = 2` — The most stone slots an item may declare: one primary and one secondary.
- L27 `SCOPE_ALLIES: String = "allies"` — The side of the exchange an item speaks to.
- L28 `SCOPE_ENEMIES: String = "enemies"`
- L29 `SCOPES: PackedStringArray = [SCOPE_ALLIES, SCOPE_ENEMIES]`
- L32 `KEY_PROC_TRIGGER: String = "trigger"` — The keys a `proc` and a `stone_effect` object may carry, so the data gate and the two readers read the same words (`Core/Inventory/ItemProcResolver.gd` is the r…
- L33 `KEY_PROC_CHANCE: String = "chance_percent"`
- L34 `KEY_PROC_BONUS: String = "bonus_damage"`
- L35 `PROC_KEYS: PackedStringArray`
- L36 `KEY_STONE_KIND: String = "kind"`
- L37 `KEY_STONE_STATUS: String = "status_id"`
- L38 `KEY_STONE_PRIMARY: String = "primary_amount"`
- L39 `KEY_STONE_SECONDARY: String = "secondary_amount"`
- L40 `STONE_KEYS: PackedStringArray = [`

State:
- L47 `item_id: String = ""` — The id its recipe and a grant name it by.
- L49 `display_name: String = ""` — The name the card draws. English source; localization rewrites it.
- L51 `description: String = ""` — The prose under the name. English source; localization rewrites it.
- L53 `tier: String = TIER_COMPONENT` — `TIER_COMPONENT` or `TIER_FINISHED`.
- L55 `cost: int = 0` — What a shop charges for it, in gold. Never read by combat.
- L57 `shape: ItemShape = ItemShape.from_rect(1, 1)` — The cells it covers. Always valid; a missing `shape` is one cell.
- L59 `recipe: PackedStringArray = PackedStringArray()` — The component ids this item consumes, empty for a component.
- L61 `scope: String = SCOPE_ALLIES` — `SCOPE_ALLIES` (the default) or `SCOPE_ENEMIES`.
- L63 `modifiers: Dictionary = {}` — The combat numbers it changes, keyed by `ModifierKeys` vocabulary.
- L65 `stone_slots: int = 0` — How many stones this item can hold: 0 for one that cannot be socketed at all.
- L68 `proc: Dictionary = {}` — The single-attack proc the item grants, empty when it has none: `{trigger, chance_percent, bonus_damage}`.
- L71 `stone_effect: Dictionary = {}` — What the item does when it is itself socketed as a stone, empty when it is not one: `{kind, status_id, primary_amount, secondary_amount}`.

Public API:
- L77-83 `static modifier_keys() -> PackedStringArray` — Every key an item may declare: the shared modifier vocabulary minus `scale_per_stack`, which only a status can use because only a status has stacks to count.
- L87-88 `static is_modifier_key(key: String) -> bool` — True when `key` is one of the modifier keys an item may declare.
- L94-110 `static from_data(id: String, entry: Dictionary) -> ItemDefinition` — Builds a definition from one parsed `items.json` entry. A malformed entry yields a definition whose numbers are neutral rather than an exception, because the da…
- L115-116 `static value_of(value: Variant) -> float` — A number from a parsed JSON value. JSON gives a number as a float and a hand edit may leave a string, so both are accepted.
- L122-127 `static find(definitions: Dictionary, item_id: String) -> ItemDefinition` — The definition `item_id` names in `definitions`, or null when there is none. A dictionary lookup hands back a `Variant`, and `as` on one is an unsafe cast the p…
- L131-132 `has_modifiers() -> bool` — True when the item changes at least one combat number.
- L136-137 `is_stone() -> bool` — True when the item is a stone rather than equipment.
- L141-142 `has_proc() -> bool` — True when the item grants a single-attack proc.
- L146-147 `has_stone_effect() -> bool` — True when the item does something when it is socketed into another item.
- L151-152 `is_socketable() -> bool` — True when the item can hold at least one stone.
- L156-157 `modifier(key: String) -> float` — The declared amount for one modifier key, or `fallback` when the item does not declare it.
- L163-166 `applies_to(unit: Unit) -> bool` — True when this item is on the side `unit` belongs to. An item with nobody on the end it names touches nobody there, which is why an unattributed number never pi…
- L170-179 `buildable_from(owned: Dictionary) -> bool` — True when this item can be built right now out of `owned` (item id -> count).

Private:
- L183-191 `_shape_of`
- L194-204 `_recipe_of`
- L207-214 `_modifiers_of`
- L220-229 `_proc_of`
- L232-241 `_stone_effect_of`

Uses: ItemShape, ModifierKeys, Unit
Used by: Core/DataLoader.gd, Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, Core/Inventory/ItemProcResolver.gd, GDTest/GridInventoryTest.gd, GDTest/ItemStoneSocketTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Tools/ItemRules.gd
Loads: —

