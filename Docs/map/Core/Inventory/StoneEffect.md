<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneEffect.gd` — `class_name StoneEffect` extends `RefCounted`

`422` lines · [back to the map](../../../CODEBASE_MAP.md)

> What the stones socketed into one item do, and what the item does once they are there. A stone authors two strengths, `stone_effect.primary` and `stone_effect.s…

Sections: Constants · Copy · Public Methods · Effects · Copy Output · Private Methods · Apply Helpers

Constants:
- L23 `KIND_MODIFIER: String = "modifier"` — The four things a stone can do once socketed.
- L24 `KIND_ROUND_HEAL: String = "round_start_heal"`
- L25 `KIND_ROUND_STATUS: String = "round_start_status"`
- L26 `KIND_ON_HIT_MAX_HP: String = "on_hit_max_hp"`
- L27 `KINDS: PackedStringArray`
- L29 `KEY_KIND: String = "kind"` — The keys a stone's authored block may hold.
- L30 `KEY_AMOUNT: String = "amount"`
- L31 `KEY_STATUS: String = "status_id"`
- L32 `KEY_SIDE: String = "side"`
- L33 `KEY_CHANCE: String = "chance_percent"`
- L34 `KEY_CAP: String = "cap"`
- L36 `MAX_CHANCE_PERCENT: int = 100` — The die an on-hit proc rolls on, so a percent chance is a percent.
- L38 `SLOT_PRIMARY: int = 0` — Slot 0 is the one that overrides; every later slot adds.
- L43 `KEY_SOCKET_PRIMARY: String = "ui.inventory.socket.primary"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L44 `SOURCE_SOCKET_PRIMARY: String`
- L45 `KEY_SOCKET_SECONDARY: String = "ui.inventory.socket.secondary"`
- L46 `SOURCE_SOCKET_SECONDARY: String = "Secondary slot - adds a smaller bonus"`
- L47 `KEY_SOCKET_EMPTY: String = "ui.inventory.socket.empty"`
- L48 `SOURCE_SOCKET_EMPTY: String = "Empty socket"`
- L49 `KEY_SOCKET_FILL: String = "ui.inventory.socket.fill"`
- L50 `SOURCE_SOCKET_FILL: String = "Socket the held stone here"`
- L51 `KEY_SOCKET_TAKE: String = "ui.inventory.socket.take"`
- L52 `SOURCE_SOCKET_TAKE: String = "Click to take this stone back"`
- L53 `KEY_ROUND_HEAL: String = "ui.inventory.stone.round_heal"`
- L54 `SOURCE_ROUND_HEAL: String`
- L55 `KEY_ROUND_STATUS: String = "ui.inventory.stone.round_status"`
- L56 `SOURCE_ROUND_STATUS: String`
- L57 `KEY_ON_HIT: String = "ui.inventory.stone.on_hit"`
- L58 `SOURCE_ON_HIT: String`
- L59 `KEY_ON_HIT_MORE: String = "ui.inventory.stone.on_hit.more"`
- L60 `SOURCE_ON_HIT_MORE: String`
- L61 `KEY_SIDE_ALLIES: String = "ui.inventory.stone.side.allies"`
- L62 `SOURCE_SIDE_ALLIES: String = "allies"`
- L63 `KEY_SIDE_ENEMIES: String = "ui.inventory.stone.side.enemies"`
- L64 `SOURCE_SIDE_ENEMIES: String = "enemies"`
- L65 `KEY_GAIN: String = "ui.inventory.stone.gain"`
- L66 `SOURCE_GAIN: String = "%s: %+d"`

Public API:
- L71-72 `static is_kind(kind: String) -> bool` — True when `kind` is a mechanic this build knows. An unknown kind is inert, so a hand edit that mistypes one leaves a socket that does nothing rather than an exc…
- L76-84 `static block_of(stone: ItemDefinition, primary: bool) -> Dictionary` — The authored block for one role, or an empty dictionary when the stone declares none.
- L88-89 `static kind_of(stone: ItemDefinition, primary: bool) -> String` — The mechanic a stone runs at one role, or an empty string when it declares none.
- L93-94 `static is_round_kind(kind: String) -> bool` — True when the mechanic lands at the start of a round rather than on a hit.
- L98-99 `static amount_of(stone: ItemDefinition, primary: bool) -> int` — A whole number one block declares, never negative.
- L103-104 `static chance_of(stone: ItemDefinition, primary: bool) -> int` — The percent chance an on-hit block fires, clamped to the die it is rolled on.
- L108-109 `static cap_of(stone: ItemDefinition, primary: bool) -> int` — How much an on-hit block may bank in total.
- L113-114 `static status_of(stone: ItemDefinition, primary: bool) -> String` — The status a round-start block inflicts.
- L118-125 `static modifiers_of(stone: ItemDefinition, primary: bool) -> Dictionary` — The modifier keys a `modifier` block declares, in the vocabulary an item speaks.
- L129-132 `static stone_at(stones: Array[ItemDefinition], slot: int) -> ItemDefinition` — The stone in one slot, or null when the slot is empty or does not exist.
- L138-146 `static effective_modifiers(host: ItemDefinition, stones: Array[ItemDefinition]) -> Dictionary` — The numbers an item actually resolves with once its sockets are read: the primary stone's own numbers when it overrides, the item's own otherwise, plus every `m…
- L150-161 `static round_effects(stones: Array[ItemDefinition]) -> Array[Dictionary]` — The round-start effects the sockets produce, as `{stone, primary}` entries. A round-start stone in a later slot rides the hit instead when the primary slot over…
- L167-176 `static hit_effects(stones: Array[ItemDefinition]) -> Array[Dictionary]` — The on-hit effects the sockets produce. The primary slot's on-hit stone carries every later stone's contribution on the same proc; with no on-hit stone in the p…
- L181-191 `static apply_round_start(event: HookEvent, host: ItemDefinition, stones: Array[ItemDefinition]) -> void` — Runs the round-start effects for one socketed item. A heal lands on the item's own side; a status lands on the side its block names, or on the other side when i…
- L196-205 `static apply_attack_hit(event: HookEvent, host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary) -> void` — Runs the on-hit effects for one socketed item, for a hit that landed on a unit the item speaks for. `bank` is the item instance's own progress, so a capped effe…
- L209-226 `static sentence(stone: ItemDefinition, primary: bool) -> String` — The line a player reads for one stone in one slot, in their own language.
- L230-232 `static role_label(slot: int) -> String` — What one slot is for, as the words the panel draws above it.

Private:
- L237-245 `_merged`
- L250-267 `_ridden_hit`
- L270-282 `_entry`
- L285-294 `_heal_side`
- L297-311 `_status_side`
- L314-318 `_roll`
- L321-334 `_apply_hit`
- L338-348 `_bank`
- L351-359 `_apply_status_to`
- L362-367 `_units_on`
- L370-375 `_status_entry`
- L378-379 `_side_of`
- L382-385 `_side_name`
- L388-391 `_status_name`
- L394-400 `_modifiers_sentence`
- L403-408 `_stone_of`
- L411-416 `_flag`
- L419-420 `_copy`

Uses: DiceRoller, GameState, HookEvent, ItemDefinition, ModifierKeys, RunRng, TranslationLoader, Unit
Used by: Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemSocketTest.gd, Scenes/HUD/InventoryInspector.gd, Tools/ItemRules.gd
Loads: —

