<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneEffect.gd` — `class_name StoneEffect` extends `RefCounted`

`435` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L55 `KEY_SLOT_PRIMARY: String = "ui.inventory.socket.slot.primary"` — Short forms of the two roles, for a line of prose in the item panel: the long labels above are a tooltip on a socket button, where there is room for the whole s…
- L56 `SOURCE_SLOT_PRIMARY: String = "Primary"`
- L57 `KEY_SLOT_SECONDARY: String = "ui.inventory.socket.slot.secondary"`
- L58 `SOURCE_SLOT_SECONDARY: String = "Secondary"`
- L59 `KEY_ROUND_HEAL: String = "ui.inventory.stone.round_heal"`
- L60 `SOURCE_ROUND_HEAL: String`
- L61 `KEY_ROUND_STATUS: String = "ui.inventory.stone.round_status"`
- L62 `SOURCE_ROUND_STATUS: String`
- L63 `KEY_ON_HIT: String = "ui.inventory.stone.on_hit"`
- L64 `SOURCE_ON_HIT: String`
- L65 `KEY_ON_HIT_MORE: String = "ui.inventory.stone.on_hit.more"`
- L66 `SOURCE_ON_HIT_MORE: String`
- L67 `KEY_SIDE_ALLIES: String = "ui.inventory.stone.side.allies"`
- L68 `SOURCE_SIDE_ALLIES: String = "allies"`
- L69 `KEY_SIDE_ENEMIES: String = "ui.inventory.stone.side.enemies"`
- L70 `SOURCE_SIDE_ENEMIES: String = "enemies"`
- L71 `KEY_GAIN: String = "ui.inventory.stone.gain"`
- L72 `SOURCE_GAIN: String = "%s: %+d"`

Public API:
- L77-78 `static is_kind(kind: String) -> bool` — True when `kind` is a mechanic this build knows. An unknown kind is inert, so a hand edit that mistypes one leaves a socket that does nothing rather than an exc…
- L82-90 `static block_of(stone: ItemDefinition, primary: bool) -> Dictionary` — The authored block for one role, or an empty dictionary when the stone declares none.
- L94-95 `static kind_of(stone: ItemDefinition, primary: bool) -> String` — The mechanic a stone runs at one role, or an empty string when it declares none.
- L99-100 `static is_round_kind(kind: String) -> bool` — True when the mechanic lands at the start of a round rather than on a hit.
- L104-105 `static amount_of(stone: ItemDefinition, primary: bool) -> int` — A whole number one block declares, never negative.
- L109-110 `static chance_of(stone: ItemDefinition, primary: bool) -> int` — The percent chance an on-hit block fires, clamped to the die it is rolled on.
- L114-115 `static cap_of(stone: ItemDefinition, primary: bool) -> int` — How much an on-hit block may bank in total.
- L119-120 `static status_of(stone: ItemDefinition, primary: bool) -> String` — The status a round-start block inflicts.
- L124-131 `static modifiers_of(stone: ItemDefinition, primary: bool) -> Dictionary` — The modifier keys a `modifier` block declares, in the vocabulary an item speaks.
- L135-138 `static stone_at(stones: Array[ItemDefinition], slot: int) -> ItemDefinition` — The stone in one slot, or null when the slot is empty or does not exist.
- L144-152 `static effective_modifiers(host: ItemDefinition, stones: Array[ItemDefinition]) -> Dictionary` — The numbers an item actually resolves with once its sockets are read: the primary stone's own numbers when it overrides, the item's own otherwise, plus every `m…
- L156-167 `static round_effects(stones: Array[ItemDefinition]) -> Array[Dictionary]` — The round-start effects the sockets produce, as `{stone, primary}` entries. A round-start stone in a later slot rides the hit instead when the primary slot over…
- L173-182 `static hit_effects(stones: Array[ItemDefinition]) -> Array[Dictionary]` — The on-hit effects the sockets produce. The primary slot's on-hit stone carries every later stone's contribution on the same proc; with no on-hit stone in the p…
- L187-197 `static apply_round_start(event: HookEvent, host: ItemDefinition, stones: Array[ItemDefinition]) -> void` — Runs the round-start effects for one socketed item. A heal lands on the item's own side; a status lands on the side its block names, or on the other side when i…
- L202-211 `static apply_attack_hit(event: HookEvent, host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary) -> void` — Runs the on-hit effects for one socketed item, for a hit that landed on a unit the item speaks for. `bank` is the item instance's own progress, so a capped effe…
- L215-232 `static sentence(stone: ItemDefinition, primary: bool) -> String` — The line a player reads for one stone in one slot, in their own language.
- L236-238 `static role_label(slot: int) -> String` — What one slot is for, as the words the panel draws above it.
- L243-245 `static slot_label(slot: int) -> String` — The one-word name of a slot, for a line of prose that prefixes an effect with the role it lands in. `slot_label(0)` is "Primary" and every later slot is "Second…

Private:
- L250-258 `_merged`
- L263-280 `_ridden_hit`
- L283-295 `_entry`
- L298-307 `_heal_side`
- L310-324 `_status_side`
- L327-331 `_roll`
- L334-347 `_apply_hit`
- L351-361 `_bank`
- L364-372 `_apply_status_to`
- L375-380 `_units_on`
- L383-388 `_status_entry`
- L391-392 `_side_of`
- L395-398 `_side_name`
- L401-404 `_status_name`
- L407-413 `_modifiers_sentence`
- L416-421 `_stone_of`
- L424-429 `_flag`
- L432-433 `_copy`

Uses: DiceRoller, GameState, HookEvent, ItemDefinition, ModifierKeys, RunRng, TranslationLoader, Unit
Used by: Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemSocketTest.gd, Scenes/HUD/InventoryInspector.gd, Tools/ItemRules.gd
Loads: —

