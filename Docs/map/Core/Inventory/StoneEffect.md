<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneEffect.gd` — `class_name StoneEffect` extends `RefCounted`

`376` lines · [back to the map](../../../CODEBASE_MAP.md)

> The vocabulary a completed item and a stone share, and the compiler that folds the two into one `CompiledItemEffect`. Two authored blocks live in this vocabular…

Sections: Constants · Authoring Keys · Public Methods · Compiler · Payload Builders · Private Methods · Operators

Constants:
- L22 `OP_EMPOWER: String = "empower"` — Grow everything the host already does: its always-on numbers, and the numbers and caps of its mechanic. The item stays itself, only bigger.
- L25 `OP_RIDE: String = "ride"` — Add a payload of its own to the host's own trigger, so the item keeps doing what it did and starts doing one more thing at the same moment.
- L27 `OP_ECHO: String = "echo"` — Widen the host's mechanic: a chance to fire twice, and a higher ceiling on anything it grows to.
- L28 `OPS: PackedStringArray = [OP_EMPOWER, OP_RIDE, OP_ECHO]`
- L31 `TRIGGER_TURN_START: String = "turn_start"` — When a trigger entry may fire. Every one of these is a `HookEvent` the game already announces, so a completed item can sit on any beat of the turn without a lin…
- L32 `TRIGGER_ON_DAMAGE_TAKEN: String = "on_damage_taken"`
- L33 `TRIGGER_ON_DAMAGE_DEALT: String = "on_damage_dealt"`
- L34 `TRIGGER_CARD_PLAYED: String = "card_played"`
- L35 `TRIGGER_CARD_MERGED: String = "card_merged"`
- L36 `TRIGGER_ULTIMATE_CAST: String = "ultimate_cast"`
- L37 `TRIGGER_UNIT_DIED: String = "unit_died"`
- L38 `TRIGGER_WAVE_START: String = "wave_start"`
- L39 `TRIGGER_PLAYER_PHASE_END: String = "player_phase_end"`
- L40 `TRIGGERS: PackedStringArray = [`
- L46 `ACTION_HEAL: String = "heal"` — What one trigger entry may do when it fires.
- L47 `ACTION_SHIELD: String = "shield"`
- L48 `ACTION_STATUS: String = "status"`
- L49 `ACTION_MOXIE: String = "moxie"`
- L50 `ACTION_PERMANENT_STAT: String = "permanent_stat"`
- L51 `ACTION_PERMANENT_MAX_HP: String = "permanent_max_hp"`
- L52 `ACTIONS: PackedStringArray = [`
- L59 `STAT_PRIMARY: String = "primary"` — The two stats a block can name that are not ordinary modifier keys. `primary` means "whatever this item is about", which is how one growth block grows Damage on…
- L60 `STAT_MAX_HP: String = "max_hp"`
- L62 `SLOT_PRIMARY: int = 0` — Slot 0 holds the operator that twists; every later slot compounds.
- L64 `MAX_CHANCE_PERCENT: int = 100` — The die a percent chance is rolled on, so a percent chance is a percent.
- L68 `BANK_STAT: String = "stat:"` — The prefix a banked permanent number is stored under inside `PlacedItem.socket_gain`, and the prefix its cap accounting uses. Both are flat `String -> int` entr…
- L69 `BANK_SPENT: String = "spent:"`
- L76 `KEY_OP: String = "op"` — The keys an authored block is written with. `item_effect` and a stone operator draw from the same set, because they describe the same kind of thing: what fires,…
- L77 `KEY_SCALE: String = "scale"`
- L78 `KEY_PERCENT: String = "percent"`
- L79 `KEY_TRIGGER: String = "trigger"`
- L80 `KEY_CHANCE: String = "chance_percent"`
- L81 `KEY_STEP: String = "step"`
- L82 `KEY_CAP: String = "cap"`
- L83 `KEY_STAT: String = "stat"`
- L84 `KEY_STATUS: String = "status_id"`
- L85 `KEY_SIDE: String = "side"`
- L86 `KEY_ACTION: String = "action"`
- L87 `KEY_AMOUNT: String = "amount"`
- L88 `KEY_TWICE_PERCENT: String = "twice_percent"`
- L89 `KEY_CAP_PERCENT: String = "cap_percent"`
- L91 `KEY_PAYLOADS: String = "payloads"` — The keys a *compiled* entry carries, which `StoneRunner` and `StoneText` read.
- L92 `KEY_ID: String = "id"`
- L93 `KEY_ECHO_CHANCE: String = "echo_chance"`
- L94 `KEY_SIGN: String = "sign"`

Public API:
- L100-101 `static is_op(op: String) -> bool` — True when `op` is an operator this build knows. An unknown operator is inert, so a hand edit that mistypes one leaves a socket that does nothing rather than an…
- L105-106 `static is_trigger(trigger: String) -> bool` — True when `trigger` is a beat this build announces.
- L110-111 `static is_action(action: String) -> bool` — True when `action` is something a payload can do.
- L116-117 `static is_stat(stat: String) -> bool` — True when `stat` is something a growth payload may grow: a modifier key, or one of the two names that are not keys (`primary`, `max_hp`).
- L121-129 `static block_of(stone: ItemDefinition, primary: bool) -> Dictionary` — The authored operator block for one role, or an empty dictionary when the stone declares none.
- L133-134 `static op_of(stone: ItemDefinition, primary: bool) -> String` — The operator a stone authors for one role, or an empty string when it declares none.
- L139-141 `static trigger_of(block: Dictionary) -> String` — The trigger an authored block names, defaulting to the start of the round so a block that omits it still lands somewhere a player can see.
- L145-148 `static stone_at(stones: Array[ItemDefinition], slot: int) -> ItemDefinition` — The stone in one slot, or null when the slot is empty or does not exist.
- L154-167 `static compile(host: ItemDefinition, stones: Array[ItemDefinition]) -> CompiledItemEffect` — Folds a completed item and its socket row into one effect. The item's own mechanic goes in first, then every socketed stone rewrites it in the order the player…
- L172-175 `static item_effect_of(host: ItemDefinition) -> Dictionary` — The compiled entry a completed item's own `item_effect` describes, or an empty dictionary for an item that has no mechanic of its own - which is every fragment.
- L181-190 `static entry_from(host: ItemDefinition, block: Dictionary, entry_id: String) -> Dictionary` — One authored block turned into a compiled trigger entry. Shared by the item's own mechanic and by every operator that opens an entry of its own, so a block mean…
- L196-206 `static effective_modifiers(host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}) -> Dictionary` — The numbers an item actually resolves with once its sockets are read: its own as the row grew them, plus every permanent number a capped proc has banked so far.…
- L211-217 `static banked_modifiers(bank: Dictionary) -> Dictionary` — Every permanent number a socket row has banked, as a plain modifier map. Used by the panel so the stats it lists match the ones the battle resolves with.
- L223-234 `static payload_from(host: ItemDefinition, block: Dictionary) -> Dictionary` — The payload an authored block names. A payload is either an action with an amount, or a permanent growth that names the number it grows and the ceiling it stops…
- L239-245 `static subject_of(host: ItemDefinition, named: String) -> String` — The stat a growth block grows, resolved against the host. An item that declares no numbers has nothing to be about, so the answer falls back to the first key of…
- L250-254 `static side_of(block: Dictionary, action: String) -> String` — Which side a payload lands on: what the block says, else the side the payload's own nature implies - a status is a thing you do to the enemy, a heal is a thing…
- L259-264 `static same_payload(first: Dictionary, second: Dictionary) -> bool` — True when two payloads pay the same thing to the same side, which is what makes them add up rather than stack up as two clauses.

Private:
- L268-279 `_apply`
- L284-294 `_growth`
- L300-307 `_empower`
- L310-324 `_ride`
- L329-339 `_attach`
- L342-348 `_echo`
- L351-362 `_scale_effect`
- L365-374 `_raise_caps`

Uses: CompiledItemEffect, ItemDefinition, ModifierKeys
Used by: Core/Hooks/ItemModifier.gd, Core/Inventory/CompiledItemEffect.gd, Core/Inventory/GridInventory.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryInspector.gd, Tools/ItemRules.gd
Loads: —

