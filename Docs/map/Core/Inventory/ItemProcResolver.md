<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/ItemProcResolver.gd` — `class_name ItemProcResolver` extends `RefCounted`

`166` lines · [back to the map](../../../CODEBASE_MAP.md)

> What one item's single-attack proc resolves to once the stones socketed in it have had their say. The item declares the base proc (`chance_percent`, `bonus_dama…

Sections: Constants · Inner Classes · Public Methods · Private Methods
- L54 `class Plan extends ` (members are not indexed)

Constants:
- L22 `TRIGGER_SINGLE_ATTACK: String = "single_attack"` — The only trigger the combat side announces today: a hit that was the whole of one single-target attack, so a volley over several targets never procs an item onc…
- L24 `KIND_STATUS: String = "status"` — What a stone does in a slot.
- L25 `KIND_DAMAGE: String = "damage"`
- L26 `KIND_LUCK: String = "luck"`
- L27 `KINDS: PackedStringArray = [KIND_STATUS, KIND_DAMAGE, KIND_LUCK]`
- L29 `STONE_CHANCE_PERCENT: int = 30` — The chance an item that authored no proc gets once a stone is socketed in it.
- L30 `MAX_CHANCE_PERCENT: int = 100`
- L32 `STATUS_GLOOM: String = "gloom"` — The statuses a stone may name, and the names a player reads them by.
- L33 `STATUS_REGENERATION: String = "regeneration"`
- L34 `STATUS_GLOOM_SOURCE: String = "Gloom"`
- L35 `STATUS_REGENERATION_SOURCE: String = "Regeneration"`
- L36 `DEBUFF_STATUSES: PackedStringArray = [STATUS_GLOOM]`
- L38 `KEY_PROC: String = "ui.inventory.proc.single_attack"`
- L39 `SOURCE_PROC: String`
- L40 `KEY_CLAUSE_DAMAGE: String = "ui.inventory.proc.clause.damage"`
- L41 `SOURCE_CLAUSE_DAMAGE: String = "deal %d more damage"`
- L42 `KEY_CLAUSE_INFLICT: String = "ui.inventory.proc.clause.inflict"`
- L43 `SOURCE_CLAUSE_INFLICT: String = "inflict %d %s"`
- L44 `KEY_CLAUSE_GRANT: String = "ui.inventory.proc.clause.grant"`
- L45 `SOURCE_CLAUSE_GRANT: String = "grant %d %s"`
- L46 `KEY_JOIN: String = "ui.inventory.proc.join"`
- L47 `SOURCE_JOIN: String = " and "`
- L48 `KEY_STATUS_GLOOM: String = "ui.keyword.gloom.title"`
- L49 `KEY_STATUS_REGENERATION: String = "ui.keyword.regeneration.title"`

Public API:
- L73-94 `static resolve(definition: ItemDefinition, stones: Array[PlacedItem], definitions: Dictionary) -> Plan` — Folds `stones` - one entry per slot of `definition`, null for an empty slot - into the item's proc. An id that names no definition contributes nothing, so a bro…
- L99-118 `static apply_stone(plan: Plan, effect: ItemDefinition, primary: bool) -> void` — Folds one stone's declared effect into `plan`. `primary` is true for the first slot, which is the only one a status stone overrides the item's own damage from.
- L123-124 `static is_debuff(status_id: String) -> bool` — True when `status_id` is one the combat side treats as a debuff, so the proc lands it on the defender instead of on the attacker.
- L129-132 `static status_name(status_id: String) -> String` — The name a player reads for `status_id`: the keyword glossary's own title, so a proc names a status the same way the tooltip that explains it does.
- L137-150 `static sentence(plan: Plan) -> String` — The proc as one readable line - "Single attacks have a 30 percent chance to inflict 2 Gloom and grant 1 Regeneration." - or an empty string when the item procs…

Private:
- L154-155 `_amount`
- L158-164 `_status_clause`

Uses: ItemDefinition, ModifierKeys, PlacedItem, TranslationLoader
Used by: Core/Hooks/ItemModifier.gd, GDTest/ItemStoneSocketTest.gd, Scenes/HUD/InventoryItemVisuals.gd, Tools/ItemRules.gd
Loads: —

