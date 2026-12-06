<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneText.gd` — `class_name StoneText` extends `RefCounted`

`350` lines · [back to the map](../../../CODEBASE_MAP.md)

> Turns a compiled item effect into the sentence the inventory panel draws. The wording is generated, never authored per pair: the same code writes the line for a…

Sections: Constants · Public Methods · Role Copy · Stone Copy · Private Methods

Constants:
- L21 `STAT_LABELS: Dictionary = {` — The stat each modifier key is called in a generated line, as `[key, english]` so the sentence reads in the player's language while the number stays the number t…
- L34 `RULES: Dictionary = {` — The rule that says *when* an effect fires. Each is a sentence with the effect's own clause in the `%s`, so the trigger reads as prose instead of as a bracket in…
- L45 `KEY_TWICE: String = "ui.inventory.rule.trigger_twice"`
- L46 `SOURCE_TWICE: String = "(%d%% chance to trigger twice)"`
- L47 `KEY_CHANCE: String = "ui.inventory.rule.chance"`
- L48 `SOURCE_CHANCE: String = "(%d%% chance)"`
- L49 `KEY_HEAL: String = "ui.inventory.effect.heal"`
- L50 `SOURCE_HEAL: String = "heal %s for %d"`
- L51 `KEY_SHIELD: String = "ui.inventory.effect.shield"`
- L52 `SOURCE_SHIELD: String = "give %s %d Shield"`
- L53 `KEY_STATUS: String = "ui.inventory.effect.status"`
- L54 `SOURCE_STATUS: String = "apply %d %s to %s"`
- L55 `KEY_MOXIE: String = "ui.inventory.effect.moxie"`
- L56 `SOURCE_MOXIE: String = "give %s %d Moxie"`
- L57 `KEY_GROW: String = "ui.inventory.effect.grow"`
- L58 `SOURCE_GROW: String = "permanently gain %+d %s (up to %+d)"`
- L59 `KEY_GROW_HP: String = "ui.inventory.effect.grow_hp"`
- L60 `SOURCE_GROW_HP: String`
- L61 `KEY_GAIN: String = "ui.inventory.effect.gain"`
- L62 `SOURCE_GAIN: String = "%+d %s"`
- L63 `KEY_ALL_ALLIES: String = "ui.inventory.side.all_allies"`
- L64 `SOURCE_ALL_ALLIES: String = "all allies"`
- L65 `KEY_ALL_ENEMIES: String = "ui.inventory.side.all_enemies"`
- L66 `SOURCE_ALL_ENEMIES: String = "all enemies"`
- L67 `KEY_ENEMY_NUMBERS: String = "ui.inventory.side.enemy_numbers"`
- L68 `SOURCE_ENEMY_NUMBERS: String = "Enemies: %s"`
- L69 `KEY_SLOT_PRIMARY: String = "ui.inventory.socket.slot.primary"`
- L70 `SOURCE_SLOT_PRIMARY: String = "Primary"`
- L71 `KEY_SLOT_SECONDARY: String = "ui.inventory.socket.slot.secondary"`
- L72 `SOURCE_SLOT_SECONDARY: String = "Support"`
- L73 `KEY_SOCKET_PRIMARY: String = "ui.inventory.socket.primary"`
- L74 `SOURCE_SOCKET_PRIMARY: String`
- L75 `KEY_SOCKET_SECONDARY: String = "ui.inventory.socket.secondary"`
- L76 `SOURCE_SOCKET_SECONDARY: String`
- L77 `KEY_SOCKET_FILL: String = "ui.inventory.socket.fill"`
- L78 `SOURCE_SOCKET_FILL: String = "Socket the held stone here"`
- L79 `KEY_OP_EMPOWER: String = "ui.inventory.stone.op.empower"`
- L80 `SOURCE_OP_EMPOWER: String = "makes this item's numbers %d%% bigger"`
- L81 `KEY_OP_RIDE: String = "ui.inventory.stone.op.ride"`
- L82 `SOURCE_OP_RIDE: String = "also %s when this item triggers"`
- L83 `KEY_OP_ECHO: String = "ui.inventory.stone.op.echo"`
- L84 `SOURCE_OP_ECHO: String`
- L85 `KEY_OP_ECHO_ONLY: String = "ui.inventory.stone.op.echo_only"`
- L86 `SOURCE_OP_ECHO_ONLY: String = "adds %d%% chance to trigger twice"`
- L87 `KEY_ROLE_LINE: String = "ui.inventory.stone.role"`
- L88 `SOURCE_ROLE_LINE: String = "%s: %s."`

Public API:
- L93-98 `static describe(host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}) -> String` — What one item does *now*: its authored line while every socket is empty, and the composed effect once a stone is in it, so the panel never promises a number the…
- L104-118 `static describe_effect(host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}) -> String` — What the item resolves to as a sentence, whatever its socket row holds. The authored line is a promise this has to keep, which is exactly what the catalogue's o…
- L123-136 `static passive_line(passive: Dictionary, bank: Dictionary = {}) -> String` — One item's always-on numbers as a single line - `+6 Damage`, `+3 Shield, -2 Damage taken` - with whatever a capped proc has banked folded in, so the panel's lin…
- L140-156 `static effect_line(effect: Dictionary) -> String` — One compiled trigger entry as the sentence a player reads and the battle log prints.
- L161-176 `static payload_clause(payload: Dictionary) -> String` — One payload as the clause it reads as inside a sentence: `heal all allies for 2`, `permanently gain +2 Damage (up to +12)`, `apply 1 Gloom to all enemies`.
- L182-192 `static describe_socket(host: ItemDefinition, stone: ItemDefinition, primary: bool, slot: int) -> String` — What a stone would do in the slot it is aimed at, shown as the item's whole line with that stone already in it - so a hover on slot 0 answers "what will this it…
- L197-199 `static role_label(slot: int) -> String` — What one slot is for, as the words the panel draws above it.
- L203-205 `static slot_label(slot: int) -> String` — The one-word name of a slot, for a line of prose that prefixes an effect with its role.
- L212-220 `static describe_stone(stone: ItemDefinition) -> String` — What a stone does in each role, in its own words - the line the panel adds under the stone's own numbers so a player can see where it is worth putting before th…
- L225-231 `static describe_op(stone: ItemDefinition, primary: bool) -> String` — One role's operator, as prose sized by the block alone (no host, so the numbers are the stone's own constants rather than a particular item's).
- L236-240 `static has_stone(stones: Array[ItemDefinition]) -> bool` — True when at least one slot holds a stone, which is what decides between an item's authored line and the effect its sockets actually compile to.
- L319-323 `static stat_name(key: String) -> String` — The name a stat is written as in a generated line. An unmapped key falls back to the key itself, so a hand edit that names a new modifier still reads as somethi…
- L328-334 `static sorted_keys(numbers: Dictionary) -> PackedStringArray` — The keys of one modifier map, sorted: a readout that reordered itself between two reads of the same bag would look like the item had changed.
- L339-342 `static capitalise(text: String) -> String` — Upper-cases the first letter of a generated sentence, so a clause written as a verb can be glued behind a rule without the rule having to know which word comes…

Private:
- L246-249 `_scoped_numbers`
- L252-259 `_growth_clause`
- L262-269 `_rule_template`
- L272-275 `_side_word`
- L278-284 `_status_name`
- L288-297 `_op_verb`
- L302-306 `_empower_percent`
- L309-314 `_echo_verb`
- L345-346 `_copy`

Uses: CompiledItemEffect, ItemDefinition, ModifierKeys, StoneEffect, TranslationLoader, Unit
Used by: Core/Inventory/StoneRunner.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryInspector.gd
Loads: —

