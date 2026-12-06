<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneText.gd` — `class_name StoneText` extends `RefCounted`

`317` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L50 `SOURCE_HEAL: String = "heal %d"`
- L51 `KEY_SHIELD: String = "ui.inventory.effect.shield"`
- L52 `SOURCE_SHIELD: String = "gain %d Shield"`
- L53 `KEY_STATUS: String = "ui.inventory.effect.status"`
- L54 `SOURCE_STATUS: String = "apply %d %s to all enemies"`
- L55 `KEY_STATUS_SELF: String = "ui.inventory.effect.status_self"`
- L56 `SOURCE_STATUS_SELF: String = "gain %d %s"`
- L57 `KEY_MOXIE: String = "ui.inventory.effect.moxie"`
- L58 `SOURCE_MOXIE: String = "gain %d Moxie"`
- L59 `KEY_GROW: String = "ui.inventory.effect.grow"`
- L60 `SOURCE_GROW: String = "permanently gain %+d %s (up to %+d)"`
- L61 `KEY_GROW_HP: String = "ui.inventory.effect.grow_hp"`
- L62 `SOURCE_GROW_HP: String`
- L63 `KEY_SLOT_PRIMARY: String = "ui.inventory.socket.slot.primary"`
- L64 `SOURCE_SLOT_PRIMARY: String = "Primary"`
- L65 `KEY_SLOT_SECONDARY: String = "ui.inventory.socket.slot.secondary"`
- L66 `SOURCE_SLOT_SECONDARY: String = "Support"`
- L67 `KEY_SOCKET_PRIMARY: String = "ui.inventory.socket.primary"`
- L68 `SOURCE_SOCKET_PRIMARY: String`
- L69 `KEY_SOCKET_SECONDARY: String = "ui.inventory.socket.secondary"`
- L70 `SOURCE_SOCKET_SECONDARY: String`
- L71 `KEY_SOCKET_FILL: String = "ui.inventory.socket.fill"`
- L72 `SOURCE_SOCKET_FILL: String = "Socket the held stone here"`
- L73 `KEY_OP_EMPOWER: String = "ui.inventory.stone.op.empower"`
- L74 `SOURCE_OP_EMPOWER: String = "makes this item's numbers %d%% bigger"`
- L75 `KEY_OP_TWIST: String = "ui.inventory.stone.op.twist"`
- L76 `SOURCE_OP_TWIST: String = "replaces this item's mechanic - %s"`
- L77 `KEY_OP_RIDE: String = "ui.inventory.stone.op.ride"`
- L78 `SOURCE_OP_RIDE: String = "also %s when this item triggers"`
- L79 `KEY_OP_ECHO: String = "ui.inventory.stone.op.echo"`
- L80 `SOURCE_OP_ECHO: String`
- L81 `KEY_OP_ECHO_ONLY: String = "ui.inventory.stone.op.echo_only"`
- L82 `SOURCE_OP_ECHO_ONLY: String = "adds %d%% chance to trigger twice"`
- L83 `KEY_ROLE_LINE: String = "ui.inventory.stone.role"`
- L84 `SOURCE_ROLE_LINE: String = "%s: %s."`

Public API:
- L89-94 `static describe(host: ItemDefinition, stones: Array[ItemDefinition]) -> String` — What one item does *now*: its authored line while every socket is empty, and the composed mechanic once a stone is in it, so the panel never promises a mechanic…
- L100-109 `static describe_effect(host: ItemDefinition, stones: Array[ItemDefinition]) -> String` — The mechanic the item resolves to as a sentence, whatever its socket row holds. The numbers are not part of it: `InventoryItemVisuals.stat_row` draws those as `…
- L113-129 `static effect_line(effect: Dictionary) -> String` — One compiled trigger entry as the sentence a player reads and the battle log prints.
- L136-151 `static payload_clause(payload: Dictionary) -> String` — One payload as the clause it reads as inside a sentence: `heal 2`, `gain 2 Shield`, `permanently gain +2 Damage (up to +12)`, `apply 1 Gloom to all enemies`. Th…
- L157-167 `static describe_socket(host: ItemDefinition, stone: ItemDefinition, primary: bool, slot: int) -> String` — What a stone would do in the slot it is aimed at, shown as the item's whole line with that stone already in it - so a hover on slot 0 answers "what will this it…
- L172-174 `static role_label(slot: int) -> String` — What one slot is for, as the words the panel draws above it.
- L178-180 `static slot_label(slot: int) -> String` — The one-word name of a slot, for a line of prose that prefixes an effect with its role.
- L187-195 `static describe_stone(stone: ItemDefinition) -> String` — What a stone does in each role, in its own words - the line the panel adds under the stone's own numbers so a player can see where it is worth putting before th…
- L200-206 `static describe_op(stone: ItemDefinition, primary: bool) -> String` — One role's operator, as prose sized by the block alone (no host, so the numbers are the stone's own constants rather than a particular item's).
- L211-215 `static has_stone(stones: Array[ItemDefinition]) -> bool` — True when at least one slot holds a stone, which is what decides between an item's authored line and the effect its sockets actually compile to.
- L287-291 `static stat_name(key: String) -> String` — The name a stat is written as in a generated line. An unmapped key falls back to the key itself, so a hand edit that names a new modifier still reads as somethi…
- L296-299 `static capitalise(text: String) -> String` — Upper-cases the first letter of a generated sentence, so a clause written as a verb can be glued behind a rule without the rule having to know which word comes…

Private:
- L219-226 `_growth_clause`
- L229-236 `_rule_template`
- L239-240 `_side_of`
- L243-249 `_status_name`
- L253-265 `_op_verb`
- L270-274 `_empower_percent`
- L277-282 `_echo_verb`
- L305-309 `_inline`
- L312-313 `_copy`

Uses: CompiledItemEffect, ItemDefinition, ModifierKeys, StoneEffect, TranslationLoader, Unit
Used by: Core/Inventory/StoneRunner.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/StoneTextTest.gd, Scenes/HUD/InventoryInspector.gd
Loads: —

