<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneEffect.gd` — `class_name StoneEffect` extends `RefCounted`

`417` lines · [back to the map](../../../CODEBASE_MAP.md)

> The vocabulary a completed item and a stone share, and the compiler that folds the two into one `CompiledItemEffect`. A completed item authors an `item_effect`…

Sections: Constants · Authoring Keys · Public Methods · Compiler · Payload Builders · Private Methods · Operators

Constants:
- L22 `OP_EMPOWER: String = "empower"` — Grow what the host already does without changing its shape: in the primary slot `scale` multiplies the item's always-on numbers *and* the numbers and caps of it…
- L25 `OP_RIDE: String = "ride"` — Add a payload of its own to the host's own trigger, so the item keeps doing what it did and starts doing one more thing at the same moment. Support only: a ride…
- L27 `OP_ECHO: String = "echo"` — Widen the host's mechanic: a chance to fire twice, and a higher ceiling on anything it grows to.
- L32 `OP_TWIST: String = "twist"` — Replace what the host's mechanic pays out, on the beat the item already owns: the block names the new payoff, and the trigger, chance and echo the item shipped…
- L33 `OPS: PackedStringArray = [OP_EMPOWER, OP_TWIST, OP_RIDE, OP_ECHO]`
- L37 `PRIMARY_OPS: PackedStringArray = [OP_EMPOWER, OP_TWIST, OP_ECHO]` — What a stone in the primary slot may author: the operators that write the payoff. `ride` is absent on purpose - "pay one more thing on the beat the item already…
- L39 `SECONDARY_OPS: PackedStringArray = [OP_EMPOWER, OP_RIDE, OP_ECHO]` — What a stone in a support slot may author: the operators that only ever add.
- L42 `TRIGGER_TURN_START: String = "turn_start"` — When a trigger entry may fire. Every one of these is a `HookEvent` the game already announces, so a completed item can sit on any beat of the turn without a lin…
- L43 `TRIGGER_ON_DAMAGE_TAKEN: String = "on_damage_taken"`
- L44 `TRIGGER_ON_DAMAGE_DEALT: String = "on_damage_dealt"`
- L45 `TRIGGER_CARD_PLAYED: String = "card_played"`
- L46 `TRIGGER_CARD_MERGED: String = "card_merged"`
- L47 `TRIGGER_ULTIMATE_CAST: String = "ultimate_cast"`
- L48 `TRIGGER_UNIT_DIED: String = "unit_died"`
- L49 `TRIGGER_WAVE_START: String = "wave_start"`
- L50 `TRIGGER_PLAYER_PHASE_END: String = "player_phase_end"`
- L51 `TRIGGERS: PackedStringArray = [`
- L57 `ACTION_HEAL: String = "heal"` — What one trigger entry may do when it fires.
- L58 `ACTION_SHIELD: String = "shield"`
- L59 `ACTION_STATUS: String = "status"`
- L60 `ACTION_MOXIE: String = "moxie"`
- L61 `ACTION_PERMANENT_STAT: String = "permanent_stat"`
- L62 `ACTION_PERMANENT_MAX_HP: String = "permanent_max_hp"`
- L63 `ACTIONS: PackedStringArray = [`
- L70 `STAT_PRIMARY: String = "primary"` — The two stats a block can name that are not ordinary modifier keys. `primary` means "whatever this item is about", which is how one growth block grows Damage on…
- L71 `STAT_MAX_HP: String = "max_hp"`
- L73 `SLOT_PRIMARY: int = 0` — Slot 0 holds the operator that twists; every later slot compounds.
- L75 `MAX_CHANCE_PERCENT: int = 100` — The die a percent chance is rolled on, so a percent chance is a percent.
- L79 `BANK_STAT: String = "stat:"` — The prefix a banked permanent number is stored under inside `PlacedItem.socket_gain`, and the prefix its cap accounting uses. Both are flat `String -> int` entr…
- L80 `BANK_SPENT: String = "spent:"`
- L87 `KEY_OP: String = "op"` — The keys an authored block is written with. `item_effect` and a stone operator draw from the same set, because they describe the same kind of thing: what fires,…
- L88 `KEY_SCALE: String = "scale"`
- L89 `KEY_TRIGGER: String = "trigger"`
- L90 `KEY_CHANCE: String = "chance_percent"`
- L91 `KEY_STEP: String = "step"`
- L92 `KEY_CAP: String = "cap"`
- L93 `KEY_STAT: String = "stat"`
- L94 `KEY_STATUS: String = "status_id"`
- L95 `KEY_SIDE: String = "side"`
- L96 `KEY_ACTION: String = "action"`
- L97 `KEY_AMOUNT: String = "amount"`
- L98 `KEY_TWICE_PERCENT: String = "twice_percent"`
- L99 `KEY_CAP_PERCENT: String = "cap_percent"`
- L101 `KEY_PAYLOADS: String = "payloads"` — The keys a *compiled* entry carries, which `StoneRunner` and `StoneText` read.
- L102 `KEY_ID: String = "id"`
- L103 `KEY_ECHO_CHANCE: String = "echo_chance"`
- L104 `KEY_SIGN: String = "sign"`

Public API:
- L110-111 `static is_op(op: String) -> bool` — True when `op` is an operator this build knows. An unknown operator is inert, so a hand edit that mistypes one leaves a socket that does nothing rather than an…
- L116-117 `static ops_for(primary: bool) -> PackedStringArray` — The operators one role may author. The data gate reads this, so a block that names the other role's verb is refused before it can compile into a socket that doe…
- L121-122 `static is_trigger(trigger: String) -> bool` — True when `trigger` is a beat this build announces.
- L126-127 `static is_action(action: String) -> bool` — True when `action` is something a payload can do.
- L132-133 `static is_stat(stat: String) -> bool` — True when `stat` is something a growth payload may grow: a modifier key, or one of the two names that are not keys (`primary`, `max_hp`).
- L137-145 `static block_of(stone: ItemDefinition, primary: bool) -> Dictionary` — The authored operator block for one role, or an empty dictionary when the stone declares none.
- L149-150 `static op_of(stone: ItemDefinition, primary: bool) -> String` — The operator a stone authors for one role, or an empty string when it declares none.
- L155-157 `static trigger_of(block: Dictionary) -> String` — The trigger an authored block names, defaulting to the start of the round so a block that omits it still lands somewhere a player can see.
- L161-164 `static stone_at(stones: Array[ItemDefinition], slot: int) -> ItemDefinition` — The stone in one slot, or null when the slot is empty or does not exist.
- L170-183 `static compile(host: ItemDefinition, stones: Array[ItemDefinition]) -> CompiledItemEffect` — Folds a completed item and its socket row into one effect. The item's own mechanic goes in first; the primary slot then rewrites it, and every support slot adds…
- L188-191 `static item_effect_of(host: ItemDefinition) -> Dictionary` — The compiled entry a completed item's own `item_effect` describes, or an empty dictionary for an item that has no mechanic of its own - which is every fragment.
- L197-206 `static entry_from(host: ItemDefinition, block: Dictionary, entry_id: String) -> Dictionary` — One authored block turned into a compiled trigger entry. Shared by the item's own mechanic and by every operator that opens an entry of its own, so a block mean…
- L212-215 `static effective_modifiers(host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}) -> Dictionary` — The numbers an item actually resolves with once its sockets are read: its own as the row grew them, plus every permanent number a capped proc has banked so far.…
- L221-229 `static banked_into(passive: Dictionary, bank: Dictionary) -> Dictionary` — `passive` with every permanent number a capped proc has banked added on top. Split out so a caller that already holds a compiled row - `Core/Hooks/ItemModifier.…
- L234-240 `static banked_modifiers(bank: Dictionary) -> Dictionary` — Every permanent number a socket row has banked, as a plain modifier map. Used by the panel so the stats it lists match the ones the battle resolves with.
- L246-257 `static payload_from(host: ItemDefinition, block: Dictionary) -> Dictionary` — The payload an authored block names. A payload is either an action with an amount, or a permanent growth that names the number it grows and the ceiling it stops…
- L262-268 `static subject_of(host: ItemDefinition, named: String) -> String` — The stat a growth block grows, resolved against the host. An item that declares no numbers has nothing to be about, so the answer falls back to the first key of…
- L273-277 `static side_of(block: Dictionary, action: String) -> String` — Which side a payload lands on: what the block says, else the side the payload's own nature implies - a status is a thing you do to the enemy, a heal is a thing…
- L282-287 `static same_payload(first: Dictionary, second: Dictionary) -> bool` — True when two payloads pay the same thing to the same side, which is what makes them add up rather than stack up as two clauses.

Private:
- L291-307 `_apply`
- L310-320 `_growth`
- L324-335 `_empower`
- L338-350 `_twist`
- L353-367 `_ride`
- L370-380 `_attach`
- L383-389 `_echo`
- L392-403 `_scale_effect`
- L406-415 `_raise_caps`

Uses: CompiledItemEffect, ItemDefinition, ModifierKeys
Used by: Core/Hooks/ItemModifier.gd, Core/Inventory/CompiledItemEffect.gd, Core/Inventory/GridInventory.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryTooltipBuilder.gd, Tools/ItemRules.gd
Loads: —

