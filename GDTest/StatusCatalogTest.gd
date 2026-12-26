class_name StatusCatalogTest
extends GdUnitTestSuite
## Tests for the buff/debuff status system: Unit.statuses + StatusIconCatalog.

const CATALOG_PATH: String = "res://Scenes/BattleScene/Assets/StatusIcons.tres"
## The model the tick table lives on, read as source for the audit below.
const UNIT_PATH: String = "res://Core/Unit.gd"

func _make_unit(max_hp: int = 20) -> Unit:
	var data: UnitData = UnitData.new()
	data.display_name = "Test Unit"
	data.max_hp = max_hp
	return Unit.new(data, 0)


func test_catalog_resolves_sample_icons() -> void:
	var catalog: StatusIconCatalog = load(CATALOG_PATH) as StatusIconCatalog
	assert_bool(catalog != null).is_true()
	assert_bool(catalog.get_status_icon("regeneration") != null).is_true()
	assert_bool(catalog.get_status_icon("gloom") != null).is_true()
	assert_bool(catalog.get_status_icon("brand_new_status") != null).is_true()
	assert_bool(catalog.is_debuff_id("gloom")).is_true()
	assert_bool(catalog.is_debuff_id("regeneration")).is_false()


func test_regeneration_counts_down_and_heals() -> void:
	var unit: Unit = _make_unit(20)
	assert_int(unit.apply_status("regeneration", 3)).is_equal(3)

	unit.current_hp = 10
	unit.tick_round_end_statuses()
	assert_int(unit.current_hp).is_equal(13)
	assert_int(unit.get_status_count("regeneration")).is_equal(2)

	unit.tick_round_end_statuses()
	unit.tick_round_end_statuses()
	assert_bool(unit.has_status("regeneration")).is_false()


func test_gloom_stacks_and_damages() -> void:
	var unit: Unit = _make_unit(20)
	unit.apply_status("gloom", 2)
	assert_int(unit.apply_status(" GLOOM ", 2)).is_equal(4)

	unit.current_hp = 12
	unit.tick_round_end_statuses()
	assert_int(unit.current_hp).is_equal(8)
	assert_int(unit.get_status_count("gloom")).is_equal(4)


func test_statuses_clear_when_a_unit_dies() -> void:
	var unit: Unit = _make_unit(5)
	unit.apply_status("gloom", 9)
	unit.tick_round_end_statuses()
	assert_bool(unit.is_dead).is_true()
	assert_int(unit.statuses.size()).is_equal(0)
	assert_int(unit.apply_status("regeneration", 3)).is_equal(0)


func test_catalog_extracts_buff_and_debuff() -> void:
	var catalog: StatusIconCatalog = load(CATALOG_PATH) as StatusIconCatalog
	var unit: Unit = _make_unit(12)
	unit.apply_status("regeneration", 3)
	unit.apply_status("gloom", 2)

	var statuses: Array[Dictionary] = catalog.extract_unit_statuses(unit)
	assert_int(statuses.size()).is_equal(2)
	for entry: Dictionary in statuses:
		var status_id: String = str(entry.get("id", ""))
		var count: int = entry.get("count", 0)
		var is_debuff: bool = entry.get("is_debuff", false)
		var icon_raw: Variant = entry.get("icon", null)
		assert_bool(icon_raw is Texture2D).is_true()
		if status_id == "gloom":
			assert_int(count).is_equal(2)
			assert_bool(is_debuff).is_true()
		elif status_id == "regeneration":
			assert_int(count).is_equal(3)
			assert_bool(is_debuff).is_false()

	unit.current_hp = 0
	assert_int(catalog.extract_unit_statuses(unit).size()).is_equal(0)


## A stand-in for a unit that carries flat buff properties instead of a status
## dictionary, so the flat-property path can be driven directly.
class FlatBuffUnit extends RefCounted:
	var attack_buff: int = 3
	var attack_buff_charges: int = 2
	var vulnerable: bool = true


## A stand-in for a unit whose custom properties are named like buffs, which is all the
## last-resort scan has to go on.
class SloppyBuffUnit extends RefCounted:
	var berserk_buff: int = 5
	var gloom_debuff: bool = true
	var unrelated_stat: int = 9


func test_catalog_reads_flat_buff_properties_and_their_charges() -> void:
	var catalog: StatusIconCatalog = load(CATALOG_PATH) as StatusIconCatalog
	var statuses: Array[Dictionary] = catalog.extract_unit_statuses(FlatBuffUnit.new())

	var by_id: Dictionary = {}
	for entry: Dictionary in statuses:
		by_id[str(entry["id"])] = entry
	assert_int(statuses.size()).is_equal(2)

	var attack: Dictionary = by_id["attack_up"]
	assert_int(attack["count"]).is_equal(2)
	assert_bool(attack["is_debuff"]).is_false()

	var vulnerable: Dictionary = by_id["vulnerable"]
	assert_int(vulnerable["count"]).is_equal(1)
	assert_bool(vulnerable["is_debuff"]).is_true()


func test_catalog_falls_back_to_properties_named_like_a_buff() -> void:
	var catalog: StatusIconCatalog = load(CATALOG_PATH) as StatusIconCatalog
	var statuses: Array[Dictionary] = catalog.extract_unit_statuses(SloppyBuffUnit.new())

	var by_id: Dictionary = {}
	for entry: Dictionary in statuses:
		by_id[str(entry["id"])] = entry
	assert_int(statuses.size()).is_equal(2)
	assert_int(by_id["berserk_buff"]["count"]).is_equal(1)
	assert_bool(by_id["berserk_buff"]["is_debuff"]).is_false()
	assert_bool(by_id["gloom_debuff"]["is_debuff"]).is_true()


#region The tick table
## A malformed entry is a data bug that would otherwise read as a silent no-op: the round
## would tick the status, find no usable effect and move on without an error anywhere.
func test_every_status_def_is_well_formed() -> void:
	var problems: PackedStringArray = PackedStringArray()
	var defs: Dictionary = StatusRegistry.all_defs()
	assert_int(defs.size()).is_greater(0)

	for raw_id: Variant in defs.keys():
		var status_id: String = str(raw_id)
		var raw_def: Variant = defs[raw_id]
		if not (raw_def is Dictionary):
			problems.append("%s: definition is not a dictionary" % status_id)
			continue
		var def: Dictionary = raw_def

		if not (def.get("is_debuff", null) is bool):
			problems.append("%s: is_debuff is not a bool" % status_id)
		var count_mode: String = str(def.get("count_mode", ""))
		if count_mode != Unit.COUNT_MODE_DURATION and count_mode != Unit.COUNT_MODE_STACKS:
			problems.append("%s: count_mode '%s' is not duration or stacks" % [status_id, count_mode])
		var tick_kind: String = str(def.get("tick_kind", Unit.TICK_NONE))
		if not Unit.TICK_KINDS.has(tick_kind):
			problems.append("%s: tick_kind '%s' is not on Unit.TICK_KINDS" % [status_id, tick_kind])
			continue
		var tick_scale: String = str(def.get("tick_scale", Unit.TICK_SCALE_FLAT))
		if not Unit.TICK_SCALES.has(tick_scale):
			problems.append("%s: tick_scale '%s' is not on Unit.TICK_SCALES" % [status_id, tick_scale])
		if tick_kind == Unit.TICK_NONE:
			continue
		var amount_raw: Variant = def.get("tick_amount", null)
		var amount: int = 0
		if amount_raw is int:
			var int_amount: int = amount_raw
			amount = int_amount
		elif amount_raw is float:
			var float_amount: float = amount_raw
			amount = int(float_amount)
		else:
			problems.append("%s: tick_amount must be a number" % status_id)
			continue
		if amount <= 0:
			problems.append("%s: tick_amount must be positive (found %d)" % [status_id, amount])

	assert_str("\n".join(problems)).is_equal("")


## Unit re-states the vocabulary StatusRegistry owns, so the two copies must not drift.
func test_the_vocabulary_matches_the_registry() -> void:
	assert_array(Unit.TICK_KINDS).contains_exactly(StatusRegistry.TICK_KINDS)
	assert_array(Unit.TICK_SCALES).contains_exactly(StatusRegistry.TICK_SCALES)
	assert_str(Unit.DEFAULT_COUNT_MODE).is_equal(StatusRegistry.DEFAULT_COUNT_MODE)
	assert_str(Unit.COUNT_MODE_DURATION).is_equal(StatusRegistry.COUNT_MODE_DURATION)
	assert_str(Unit.COUNT_MODE_STACKS).is_equal(StatusRegistry.COUNT_MODE_STACKS)


## An id the table does not know still applies and keeps its counter - it just does nothing
## at the end of the round, which is the TICK_NONE default rather than a crash.
func test_an_unknown_status_ticks_without_an_effect_and_keeps_its_badge() -> void:
	var unit: Unit = _make_unit(20)
	assert_int(unit.apply_status("mystery_badge", 2)).is_equal(2)

	var events: Array[Dictionary] = unit.tick_round_end_statuses()
	assert_int(events.size()).is_equal(0)
	assert_int(unit.current_hp).is_equal(20)
	assert_int(unit.get_status_count("mystery_badge")).is_equal(2)


## The point of the table is that a new status is an entry, not a branch - so the loop that
## applies them may never name one. Without this, the dispatch can rot back into the chain it
## replaced while every behaviour case above still passes, because they only cover the
## statuses that exist.
func test_the_tick_loop_names_no_status_id() -> void:
	var source: String = FileAccess.get_file_as_string(UNIT_PATH)
	assert_int(source.length()).is_greater(1000)

	var body: String = _body_of(source, "func tick_round_end_statuses(")
	assert_bool(body.is_empty()).is_false()

	var offenders: PackedStringArray = PackedStringArray()
	for line: String in body.split("\n"):
		var trimmed: String = line.strip_edges()
		if trimmed.begins_with("#"):
			continue
		if trimmed.contains("STATUS_"):
			offenders.append(trimmed)
	assert_str("\n".join(offenders)).is_equal("")
#endregion


func _body_of(source: String, signature: String) -> String:
	var start: int = source.find(signature)
	if start < 0:
		return ""
	var end: int = source.find("\nfunc ", start + signature.length())
	if end < 0:
		end = source.length()
	return source.substr(start, end - start)
