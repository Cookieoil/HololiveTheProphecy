<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneEffect.gd` — `class_name StoneEffect` extends `RefCounted`

`423` lines · [back to the map](../../../CODEBASE_MAP.md)

> The vocabulary a completed item and a stone share, and the compiler that folds the two into one `CompiledItemEffect`. Two authored blocks live in this vocabular…

Sections: Constants · Authoring Keys · Public Methods · Compiler · Payload Builders · Private Methods · Operators

Constants:
- L29 `OP_EMPOWER: String = "empower"` — Grow everything the host already does: its always-on numbers, and the numbers and caps of its mechanic. The item stays itself, only bigger.
- L32 `OP_RIDE: String = "ride"` — Add a payload of its own to the host's own trigger, so the item keeps doing what it did and starts doing one more thing at the same moment. Support only: a ride…
- L34 `OP_ECHO: String = "echo"` — Widen the host's mechanic: a chance to fire twice, and a higher ceiling on anything it grows to.
- L39 `OP_TWIST: String = "twist"` — Replace what the host's mechanic pays out, on the beat the item already owns: the block names the new payoff, and the trigger, chance and echo the item shipped…
- L40 `OPS: PackedStringArray = [OP_EMPOWER, OP_TWIST, OP_RIDE, OP_ECHO]`
- L44 `PRIMARY_OPS: PackedStringArray = [OP_EMPOWER, OP_TWIST, OP_ECHO]` — What a stone in the primary slot may author: the operators that write the payoff. `ride` is absent on purpose - "pay one more thing on the beat the item already…
- L46 `SECONDARY_OPS: PackedStringArray = [OP_EMPOWER, OP_RIDE, OP_ECHO]` — What a stone in a support slot may author: the operators that only ever add.
- L49 `TRIGGER_TURN_START: String = "turn_start"` — When a trigger entry may fire. Every one of these is a `HookEvent` the game already announces, so a completed item can sit on any beat of the turn without a lin…
- L50 `TRIGGER_ON_DAMAGE_TAKEN: String = "on_damage_taken"`
- L51 `TRIGGER_ON_DAMAGE_DEALT: String = "on_damage_dealt"`
- L52 `TRIGGER_CARD_PLAYED: String = "card_played"`
- L53 `TRIGGER_CARD_MERGED: String = "card_merged"`
- L54 `TRIGGER_ULTIMATE_CAST: String = "ultimate_cast"`
- L55 `TRIGGER_UNIT_DIED: String = "unit_died"`
- L56 `TRIGGER_WAVE_START: String = "wave_start"`
- L57 `TRIGGER_PLAYER_PHASE_END: String = "player_phase_end"`
- L58 `TRIGGERS: PackedStringArray = [`
- L64 `ACTION_HEAL: String = "heal"` — What one trigger entry may do when it fires.
- L65 `ACTION_SHIELD: String = "shield"`
- L66 `ACTION_STATUS: String = "status"`
- L67 `ACTION_MOXIE: String = "moxie"`
- L68 `ACTION_PERMANENT_STAT: String = "permanent_stat"`
- L69 `ACTION_PERMANENT_MAX_HP: String = "permanent_max_hp"`
- L70 `ACTIONS: PackedStringArray = [`
- L77 `STAT_PRIMARY: String = "primary"` — The two stats a block can name that are not ordinary modifier keys. `primary` means "whatever this item is about", which is how one growth block grows Damage on…
- L78 `STAT_MAX_HP: String = "max_hp"`
- L80 `SLOT_PRIMARY: int = 0` — Slot 0 holds the operator that twists; every later slot compounds.
- L82 `MAX_CHANCE_PERCENT: int = 100` — The die a percent chance is rolled on, so a percent chance is a percent.
- L86 `BANK_STAT: String = "stat:"` — The prefix a banked permanent number is stored under inside `PlacedItem.socket_gain`, and the prefix its cap accounting uses. Both are flat `String -> int` entr…
- L87 `BANK_SPENT: String = "spent:"`
- L94 `KEY_OP: String = "op"` — The keys an authored block is written with. `item_effect` and a stone operator draw from the same set, because they describe the same kind of thing: what fires,…
- L95 `KEY_SCALE: String = "scale"`
- L96 `KEY_PERCENT: String = "percent"`
- L97 `KEY_TRIGGER: String = "trigger"`
- L98 `KEY_CHANCE: String = "chance_percent"`
- L99 `KEY_STEP: String = "step"`
- L100 `KEY_CAP: String = "cap"`
- L101 `KEY_STAT: String = "stat"`
- L102 `KEY_STATUS: String = "status_id"`
- L103 `KEY_SIDE: String = "side"`
- L104 `KEY_ACTION: String = "action"`
- L105 `KEY_AMOUNT: String = "amount"`
- L106 `KEY_TWICE_PERCENT: String = "twice_percent"`
- L107 `KEY_CAP_PERCENT: String = "cap_percent"`
- L109 `KEY_PAYLOADS: String = "payloads"` — The keys a *compiled* entry carries, which `StoneRunner` and `StoneText` read.
- L110 `KEY_ID: String = "id"`
- L111 `KEY_ECHO_CHANCE: String = "echo_chance"`
- L112 `KEY_SIGN: String = "sign"`

Public API:
- L118-119 `static is_op(op: String) -> bool` — True when `op` is an operator this build knows. An unknown operator is inert, so a hand edit that mistypes one leaves a socket that does nothing rather than an…
- L124-125 `static ops_for(primary: bool) -> PackedStringArray` — The operators one role may author. The data gate reads this, so a block that names the other role's verb is refused before it can compile into a socket that doe…
- L129-130 `static is_trigger(trigger: String) -> bool` — True when `trigger` is a beat this build announces.
- L134-135 `static is_action(action: String) -> bool` — True when `action` is something a payload can do.
- L140-141 `static is_stat(stat: String) -> bool` — True when `stat` is something a growth payload may grow: a modifier key, or one of the two names that are not keys (`primary`, `max_hp`).
- L145-153 `static block_of(stone: ItemDefinition, primary: bool) -> Dictionary` — The authored operator block for one role, or an empty dictionary when the stone declares none.
- L157-158 `static op_of(stone: ItemDefinition, primary: bool) -> String` — The operator a stone authors for one role, or an empty string when it declares none.
- L163-165 `static trigger_of(block: Dictionary) -> String` — The trigger an authored block names, defaulting to the start of the round so a block that omits it still lands somewhere a player can see.
- L169-172 `static stone_at(stones: Array[ItemDefinition], slot: int) -> ItemDefinition` — The stone in one slot, or null when the slot is empty or does not exist.
- L178-191 `static compile(host: ItemDefinition, stones: Array[ItemDefinition]) -> CompiledItemEffect` — Folds a completed item and its socket row into one effect. The item's own mechanic goes in first; the primary slot then rewrites it, and every support slot adds…
- L196-199 `static item_effect_of(host: ItemDefinition) -> Dictionary` — The compiled entry a completed item's own `item_effect` describes, or an empty dictionary for an item that has no mechanic of its own - which is every fragment.
- L205-214 `static entry_from(host: ItemDefinition, block: Dictionary, entry_id: String) -> Dictionary` — One authored block turned into a compiled trigger entry. Shared by the item's own mechanic and by every operator that opens an entry of its own, so a block mean…
- L220-230 `static effective_modifiers(host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}) -> Dictionary` — The numbers an item actually resolves with once its sockets are read: its own as the row grew them, plus every permanent number a capped proc has banked so far.…
- L235-241 `static banked_modifiers(bank: Dictionary) -> Dictionary` — Every permanent number a socket row has banked, as a plain modifier map. Used by the panel so the stats it lists match the ones the battle resolves with.
- L247-258 `static payload_from(host: ItemDefinition, block: Dictionary) -> Dictionary` — The payload an authored block names. A payload is either an action with an amount, or a permanent growth that names the number it grows and the ceiling it stops…
- L263-269 `static subject_of(host: ItemDefinition, named: String) -> String` — The stat a growth block grows, resolved against the host. An item that declares no numbers has nothing to be about, so the answer falls back to the first key of…
- L274-278 `static side_of(block: Dictionary, action: String) -> String` — Which side a payload lands on: what the block says, else the side the payload's own nature implies - a status is a thing you do to the enemy, a heal is a thing…
- L283-288 `static same_payload(first: Dictionary, second: Dictionary) -> bool` — True when two payloads pay the same thing to the same side, which is what makes them add up rather than stack up as two clauses.

Private:
- L292-308 `_apply`
- L313-323 `_growth`
- L329-336 `_empower`
- L342-354 `_twist`
- L357-371 `_ride`
- L376-386 `_attach`
- L389-395 `_echo`
- L398-409 `_scale_effect`
- L412-421 `_raise_caps`

Uses: CompiledItemEffect, ItemDefinition, ModifierKeys
Used by: Core/Hooks/ItemModifier.gd, Core/Inventory/CompiledItemEffect.gd, Core/Inventory/GridInventory.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryInspector.gd, Tools/ItemRules.gd
Loads: —

