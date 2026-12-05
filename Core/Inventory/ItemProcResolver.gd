class_name ItemProcResolver
extends RefCounted
## What one item's single-attack proc resolves to once the stones socketed in it have had their say.
##
## The item declares the base proc (`chance_percent`, `bonus_damage`) and every stone declares what
## it does in one slot, so nothing here names a stone. The rules the slots follow:
##
## - the **first** slot is the primary one. A status stone there *replaces* the item's damage with
##   its status ("30 percent chance to inflict 2 Gloom"); a damage or luck stone there *sharpens* the
##   same proc rather than replacing it (+3 damage, +25 percent), because a basic stone is meant to
##   make the item better at what it already does;
## - the **second** slot only adds. A status stone there appends "and inflict 1 Gloom" instead of
##   overriding the primary, so a finished item can carry two stones without losing the first one.
##
## An item with no authored proc and a socketed stone still procs, at `STONE_CHANCE_PERCENT`, so a
## stone is never a dead socket. Everything is pure: the resolver decides, `ItemModifier` rolls and
## applies, and the window draws `sentence()`.

#region Constants
## The only trigger the combat side announces today: a hit that was the whole of one single-target
## attack, so a volley over several targets never procs an item once per target.
const TRIGGER_SINGLE_ATTACK: String = "single_attack"
## What a stone does in a slot.
const KIND_STATUS: String = "status"
const KIND_DAMAGE: String = "damage"
const KIND_LUCK: String = "luck"
const KINDS: PackedStringArray = [KIND_STATUS, KIND_DAMAGE, KIND_LUCK]
## The chance an item that authored no proc gets once a stone is socketed in it.
const STONE_CHANCE_PERCENT: int = 30
const MAX_CHANCE_PERCENT: int = 100
## The statuses a stone may name, and the names a player reads them by.
const STATUS_GLOOM: String = "gloom"
const STATUS_REGENERATION: String = "regeneration"
const STATUS_GLOOM_SOURCE: String = "Gloom"
const STATUS_REGENERATION_SOURCE: String = "Regeneration"
const DEBUFF_STATUSES: PackedStringArray = [STATUS_GLOOM]

const KEY_PROC: String = "ui.inventory.proc.single_attack"
const SOURCE_PROC: String = "Single attacks have a %d percent chance to %s."
const KEY_CLAUSE_DAMAGE: String = "ui.inventory.proc.clause.damage"
const SOURCE_CLAUSE_DAMAGE: String = "deal %d more damage"
const KEY_CLAUSE_INFLICT: String = "ui.inventory.proc.clause.inflict"
const SOURCE_CLAUSE_INFLICT: String = "inflict %d %s"
const KEY_CLAUSE_GRANT: String = "ui.inventory.proc.clause.grant"
const SOURCE_CLAUSE_GRANT: String = "grant %d %s"
const KEY_JOIN: String = "ui.inventory.proc.join"
const SOURCE_JOIN: String = " and "
const KEY_STATUS_GLOOM: String = "ui.keyword.gloom.title"
const KEY_STATUS_REGENERATION: String = "ui.keyword.regeneration.title"
#endregion

#region Inner Classes
## One item's proc with every socketed stone folded in, as the pipeline rolls it.
class Plan:
	extends RefCounted
	## The percent chance the proc fires, 0 when the item procs nothing at all.
	var chance_percent: int = 0
	## Extra damage the proc lands on top of the hit.
	var bonus_damage: int = 0
	## Statuses the proc applies, as `{id: String, amount: int}`, in slot order.
	var statuses: Array[Dictionary] = []

	## True when the proc applies nothing, whatever its chance says.
	func is_empty() -> bool:
		return bonus_damage <= 0 and statuses.is_empty()
#endregion


#region Public Methods
## Folds `stones` - one entry per slot of `definition`, null for an empty slot - into the item's
## proc. An id that names no definition contributes nothing, so a broken save is inert rather than
## dangerous, and the data gate is what refuses a bad entry.
static func resolve(
	definition: ItemDefinition, stones: Array[PlacedItem], definitions: Dictionary
) -> Plan:
	var plan: Plan = Plan.new()
	if definition == null:
		return plan
	plan.chance_percent = _amount(definition.proc, ItemDefinition.KEY_PROC_CHANCE)
	plan.bonus_damage = _amount(definition.proc, ItemDefinition.KEY_PROC_BONUS)
	var socketed: bool = false
	for slot: int in stones.size():
		var stone: PlacedItem = stones[slot]
		if stone == null:
			continue
		var effect: ItemDefinition = ItemDefinition.find(definitions, stone.item_id)
		if effect == null or not effect.has_stone_effect():
			continue
		socketed = true
		apply_stone(plan, effect, slot == 0)
	if socketed and plan.chance_percent <= 0:
		plan.chance_percent = STONE_CHANCE_PERCENT
	plan.chance_percent = clampi(plan.chance_percent, 0, MAX_CHANCE_PERCENT)
	return plan


## Folds one stone's declared effect into `plan`. `primary` is true for the first slot, which is
## the only one a status stone overrides the item's own damage from.
static func apply_stone(plan: Plan, effect: ItemDefinition, primary: bool) -> void:
	var kind: String = str(
		effect.stone_effect.get(ItemDefinition.KEY_STONE_KIND, "")
	).strip_edges().to_lower()
	var key: String = ItemDefinition.KEY_STONE_PRIMARY if primary else ItemDefinition.KEY_STONE_SECONDARY
	var amount: int = _amount(effect.stone_effect, key)
	if amount <= 0:
		return
	match kind:
		KIND_STATUS:
			if primary:
				plan.bonus_damage = 0
			plan.statuses.append({
				"id": str(effect.stone_effect.get(ItemDefinition.KEY_STONE_STATUS, "")).strip_edges(),
				"amount": amount,
			})
		KIND_DAMAGE:
			plan.bonus_damage += amount
		KIND_LUCK:
			plan.chance_percent += amount


## True when `status_id` is one the combat side treats as a debuff, so the proc lands it on the
## defender instead of on the attacker.
static func is_debuff(status_id: String) -> bool:
	return DEBUFF_STATUSES.has(status_id)


## The name a player reads for `status_id`: the keyword glossary's own title, so a proc names a status
## the same way the tooltip that explains it does.
static func status_name(status_id: String) -> String:
	if status_id == STATUS_REGENERATION:
		return TranslationLoader.translate_key(KEY_STATUS_REGENERATION, STATUS_REGENERATION_SOURCE)
	return TranslationLoader.translate_key(KEY_STATUS_GLOOM, STATUS_GLOOM_SOURCE)


## The proc as one readable line - "Single attacks have a 30 percent chance to inflict 2 Gloom and
## grant 1 Regeneration." - or an empty string when the item procs nothing.
static func sentence(plan: Plan) -> String:
	if plan == null or plan.chance_percent <= 0 or plan.is_empty():
		return ""
	var clauses: PackedStringArray = PackedStringArray()
	if plan.bonus_damage > 0:
		clauses.append(
			TranslationLoader.translate_key(KEY_CLAUSE_DAMAGE, SOURCE_CLAUSE_DAMAGE) % plan.bonus_damage
		)
	for entry: Dictionary in plan.statuses:
		clauses.append(_status_clause(entry))
	if clauses.is_empty():
		return ""
	var joined: String = TranslationLoader.translate_key(KEY_JOIN, SOURCE_JOIN).join(clauses)
	return TranslationLoader.translate_key(KEY_PROC, SOURCE_PROC) % [plan.chance_percent, joined]
#endregion

#region Private Methods
static func _amount(declared: Dictionary, key: String) -> int:
	return maxi(0, ModifierKeys.count(declared.get(key, 0)))


static func _status_clause(entry: Dictionary) -> String:
	var status_id: String = str(entry.get("id", ""))
	var amount: int = ModifierKeys.count(entry.get("amount", 0))
	var debuff: bool = is_debuff(status_id)
	var key: String = KEY_CLAUSE_INFLICT if debuff else KEY_CLAUSE_GRANT
	var source: String = SOURCE_CLAUSE_INFLICT if debuff else SOURCE_CLAUSE_GRANT
	return TranslationLoader.translate_key(key, source) % [amount, status_name(status_id)]
#endregion
