<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneEffect.gd` — `class_name StoneEffect` extends `RefCounted`

`420` lines · [back to the map](../../../CODEBASE_MAP.md)

> The vocabulary a stone speaks, and the compiler that folds one socket row into a `CompiledItemEffect`. A stone authors two roles. `stone_effect.primary` is the…

Sections: Constants · Authoring Keys · Public Methods · Compiler · Twist Operators · Support Operators · Payload Builders

Constants:
- L22 `OP_AMPLIFY: String = "amplify"` — The primary operators, each a different way of twisting a skeleton. Grow the skeleton's own numbers: the item stays itself, only stronger.
- L24 `OP_ESCALATE: String = "escalate"` — Turn one of the skeleton's numbers into a proc that permanently grows it on a trigger.
- L26 `OP_CONVERT: String = "convert"` — Re-express the skeleton's power as a different payload (a round-start heal, Shield or status).
- L29 `OP_BOOST: String = "boost"` — The support operators, which land in slot 1 and later and compound on the row. Grow everything the row already built by a percentage, then add a flat number of…
- L31 `OP_ATTACH: String = "attach"` — Ride the row's active trigger with a payload of its own.
- L33 `OP_ECHO: String = "echo"` — Widen the row's proc chance and cap, and give it a chance to fire twice.
- L35 `PRIMARY_OPS: PackedStringArray = [OP_AMPLIFY, OP_ESCALATE, OP_CONVERT]` — The operators each role may use, so the data gate can refuse the other role's vocabulary.
- L36 `SUPPORT_OPS: PackedStringArray = [OP_BOOST, OP_ATTACH, OP_ECHO]`
- L37 `OPS: PackedStringArray`
- L40 `TRIGGER_TURN_START: String = "turn_start"` — When a trigger entry may fire. Every one of these is a `HookEvent` the game already announces, so a stone can move an item onto any beat of the turn without a l…
- L41 `TRIGGER_ON_DAMAGE_TAKEN: String = "on_damage_taken"`
- L42 `TRIGGER_ON_DAMAGE_DEALT: String = "on_damage_dealt"`
- L43 `TRIGGER_CARD_PLAYED: String = "card_played"`
- L44 `TRIGGER_CARD_MERGED: String = "card_merged"`
- L45 `TRIGGER_ULTIMATE_CAST: String = "ultimate_cast"`
- L46 `TRIGGER_UNIT_DIED: String = "unit_died"`
- L47 `TRIGGER_WAVE_START: String = "wave_start"`
- L48 `TRIGGER_PLAYER_PHASE_END: String = "player_phase_end"`
- L49 `TRIGGERS: PackedStringArray = [`
- L55 `ACTION_HEAL: String = "heal"` — What one trigger entry may do when it fires.
- L56 `ACTION_SHIELD: String = "shield"`
- L57 `ACTION_STATUS: String = "status"`
- L58 `ACTION_MOXIE: String = "moxie"`
- L59 `ACTION_PERMANENT_STAT: String = "permanent_stat"`
- L60 `ACTION_PERMANENT_MAX_HP: String = "permanent_max_hp"`
- L61 `ACTIONS: PackedStringArray = [`
- L67 `STAT_PRIMARY: String = "primary"` — The two stats a block can name that are not ordinary modifier keys. `primary` means "whatever this item is about", which is how one stone escalates Damage on on…
- L68 `STAT_MAX_HP: String = "max_hp"`
- L70 `SLOT_PRIMARY: int = 0` — Slot 0 is the one that twists; every later slot compounds.
- L72 `MAX_CHANCE_PERCENT: int = 100` — The die a percent chance is rolled on, so a percent chance is a percent.
- L76 `BANK_STAT: String = "stat:"` — The prefix a banked permanent number is stored under inside `PlacedItem.socket_gain`, and the prefix its cap accounting uses. Both are flat `String -> int` entr…
- L77 `BANK_SPENT: String = "spent:"`
- L84 `KEY_OP: String = "op"` — The keys an authored block is written with. A block is a small program: which operator, what it lands on, how hard and how often.
- L85 `KEY_SCALE: String = "scale"`
- L86 `KEY_EXTRA: String = "extra"`
- L87 `KEY_TRIGGER: String = "trigger"`
- L88 `KEY_CHANCE: String = "chance_percent"`
- L89 `KEY_STEP: String = "step"`
- L90 `KEY_CAP_SCALE: String = "cap_scale"`
- L91 `KEY_STAT: String = "stat"`
- L92 `KEY_TO: String = "to"`
- L93 `KEY_STATUS: String = "status_id"`
- L94 `KEY_SIDE: String = "side"`
- L95 `KEY_POWER_MULTIPLIER: String = "power_multiplier"`
- L96 `KEY_PERCENT: String = "percent"`
- L97 `KEY_FLAT: String = "flat"`
- L98 `KEY_ACTION: String = "action"`
- L99 `KEY_AMOUNT: String = "amount"`
- L100 `KEY_PROC_CHANCE: String = "proc_chance"`
- L101 `KEY_CAP_PERCENT: String = "cap_percent"`
- L102 `KEY_GRANT: String = "grant"`
- L104 `KEY_PAYLOADS: String = "payloads"` — The keys a *compiled* entry carries, which `StoneRunner` and `StoneText` read.
- L105 `KEY_ID: String = "id"`
- L106 `KEY_ECHO_CHANCE: String = "echo_chance"`
- L107 `KEY_CAP: String = "cap"`
- L108 `KEY_SIGN: String = "sign"`

Public API:
- L114-115 `static is_op(op: String) -> bool` — True when `op` is an operator this build knows. An unknown operator is inert, so a hand edit that mistypes one leaves a socket that does nothing rather than an…
- L119-120 `static is_trigger(trigger: String) -> bool` — True when `trigger` is a beat this build announces.
- L124-125 `static is_action(action: String) -> bool` — True when `action` is something a payload can do.
- L130-131 `static is_stat(stat: String) -> bool` — True when `stat` is something a growth block may permanently bank: a modifier key, or one of the two names that are not keys (`primary`, `max_hp`).
- L135-143 `static block_of(stone: ItemDefinition, primary: bool) -> Dictionary` — The authored block for one role, or an empty dictionary when the stone declares none.
- L147-148 `static op_of(stone: ItemDefinition, primary: bool) -> String` — The operator a stone authors for one role, or an empty string when it declares none.
- L153-155 `static trigger_of(block: Dictionary) -> String` — The trigger an authored block names, defaulting to the start of the round so a block that omits it still lands somewhere a player can see.
- L159-162 `static stone_at(stones: Array[ItemDefinition], slot: int) -> ItemDefinition` — The stone in one slot, or null when the slot is empty or does not exist.
- L167-181 `static compile(host: ItemDefinition, stones: Array[ItemDefinition]) -> CompiledItemEffect` — Folds a host item and its socket row into one effect. The skeleton goes in first, the primary slot twists it, and every later slot compounds in the order the pl…
- L187-197 `static effective_modifiers(host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}) -> Dictionary` — The numbers an item actually resolves with once its sockets are read: the skeleton as the row twisted it, plus every permanent number a capped proc has banked s…
- L202-208 `static banked_modifiers(bank: Dictionary) -> Dictionary` — Every permanent number a socket row has banked, as a plain modifier map. Used by the panel so the stats it lists match the ones the battle resolves with.
- L347-360 `static effect_from(host: ItemDefinition, stone: ItemDefinition, slot: int, block: Dictionary) -> Dictionary` — One authored block turned into a compiled trigger entry. Every operator shares this, so a block means the same thing wherever it is written - including inside a…
- L366-382 `static payload_from(host: ItemDefinition, block: Dictionary) -> Dictionary` — The payload a `convert` or an `attach` block names. A `convert` sizes itself from the host's power, so the same block pays out more on a bigger item; an `attach…
- L401-407 `static subject_of(host: ItemDefinition, named: String) -> String` — The stat a growth block grows, resolved against the host. An item that declares no numbers has nothing to grow from, so the answer falls back to the first key o…
- L412-416 `static side_of(block: Dictionary, action: String) -> String` — Which side a payload lands on: what the block says, else the side the payload's own nature implies - a status is a thing you do to the enemy, a heal is a thing…

Private:
- L212-220 `_apply_primary`
- L226-234 `_amplify`
- L239-249 `_apply_support`
- L252-262 `_boost`
- L265-279 `_attach`
- L282-297 `_echo`
- L302-314 `_grant`
- L317-328 `_scale_effect`
- L331-340 `_raise_caps`
- L387-396 `_growth`

Uses: CompiledItemEffect, ItemDefinition, ModifierKeys
Used by: Core/Hooks/ItemModifier.gd, Core/Inventory/CompiledItemEffect.gd, Core/Inventory/GridInventory.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryInspector.gd, Tools/ItemRules.gd
Loads: —

