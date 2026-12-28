<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/ModifierKeys.gd` — `class_name ModifierKeys` extends `RefCounted`

`96` lines · [back to the map](../../../CODEBASE_MAP.md)

> The keys a *definition* uses to change a combat number, and the sides of a query they bind to. Two kinds of definition speak this vocabulary: a unit's status (`…

Sections: Constants · Public Methods

Constants:
- L21 `PREFIX_DAMAGE_DEALT: String = "damage_dealt"` — Damage the bound side deals, and damage the bound side receives.
- L22 `PREFIX_DAMAGE_TAKEN: String = "damage_taken"`
- L24 `PREFIX_HEAL: String = "heal"` — Healing the bound side receives.
- L26 `PREFIX_SHIELD: String = "shield"` — Shield the bound side grants.
- L28 `KEY_FLAT: String = "flat"` — The stage suffixes a prefix is read with.
- L29 `KEY_MULTIPLIER: String = "multiplier"`
- L32 `KEY_SCALE_PER_STACK: String = "scale_per_stack"` — A flag a definition may set to `true` to count its stacks: a flat amount is multiplied by the stack count and a multiplier compounds. Only a status has stacks t…
- L34 `SIDE_SOURCE: String = "source"` — The two ends of a query a prefix can bind to.
- L35 `SIDE_TARGET: String = "target"`
- L39 `SIDE_PREFIXES: Dictionary = {` — Which prefix each query kind reads, per end of the exchange. A kind with no entry here is one a definition cannot change, which is how `CARD_VALUE`, `DICE_VALUE…

Public API:
- L49-50 `static prefixes(kind: StringName) -> Dictionary` — The prefixes `kind` reads, as `{side: prefix}`. Empty for a kind a definition cannot reach.
- L54-55 `static stage_key(prefix: String, stage: String) -> String` — The definition key one stage of one prefix is declared as, e.g. `damage_taken_multiplier`.
- L60-71 `static keys() -> PackedStringArray` — Every key a definition may declare, for the data gate's allowlist. Sourced from this file so the gate and the two readers cannot drift apart.
- L76-87 `static number(value: Variant, fallback: float = 0.0) -> float` — Coerces a declared amount into a float. JSON gives a number as a float and a hand edit may leave a string, so both are accepted instead of failing a hit at runt…
- L93-94 `static count(value: Variant, fallback: int = 0) -> int` — Coerces a declared amount into a whole number, using the same rules as `number`. A dictionary lookup hands back a `Variant`, and `int(variant)` is a compile err…

Uses: ModifierQuery
Used by: Core/Hooks/ItemModifier.gd, Core/Hooks/StatusModifierAdapter.gd, Core/Inventory/CompiledItemEffect.gd, Core/Inventory/GridInventory.gd, Core/Inventory/ItemDefinition.gd, Core/Inventory/StoneEffect.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, Core/StatusRegistry.gd, GDTest/GridInventoryTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/StatusRegistryTest.gd, Scenes/HUD/InventoryItemVisuals.gd, Tools/ItemRules.gd
Loads: —

