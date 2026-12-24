class_name SkillPreviewFormatter
extends RefCounted

const COL_NUM := "#FFD966"
const COL_MOXIE := "#C77DFF"
const COL_ULT := "#FF6B6B"
const COL_OK := "#6EE7B7"
const COL_MUTED := "#9CA3AF"
## Slightly smaller inline icons for the dimmed "Merged" reminder line (font_size=12).
const MUTED_ICON_SIZE: int = 14
## Staged flag that bounds the chained keyword cards (Core/FeatureFlags.gd). Off for a
## run means the callout shows exactly the prose it shipped with.
const KEYWORD_FLAG: String = "chained_keyword_tooltips"
## Softer gold for the dimmed bonus line: subordinate to the base prose, still scannable.
const MERGED_INK: String = "#C9B06B"
const KEY_MERGED: String = "ui.skill.merge.merged"
const SOURCE_MERGED: String = "Merged"
## A `MergedMode.OR` copy replaces the base prose, and the badge has to say so.
const KEY_MERGED_INSTEAD: String = "ui.skill.merge.merged_instead"
const SOURCE_MERGED_INSTEAD: String = "Merged (Instead)"
const KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"
const SOURCE_BONUS_THRESHOLD: String = "Roll %d+"

## Returns structured data for the Sketch-2 callout when dragging a Card onto an Ally.
static func build_card_on_ally_data(
	ally: Unit, card: Card, state: GameState, tooltip_catalog: TooltipIconCatalog = null
) -> Dictionary:
	if ally == null or card == null or ally.data == null:
		return {}

	var is_odd := card.is_odd()
	var is_merged := card.is_merged or card.is_double_merged
	var skill: SkillData = ally.data.skill_1 if is_odd else ally.data.skill_2
	if skill == null:
		return {}

	var slot_idx := 1 if is_odd else 2
	var parity_txt := "Odd" if is_odd else "Even"
	var merge_txt := "Unmerged"
	if card.is_double_merged:
		merge_txt = "Double Merged (0 Act)"
	elif card.is_merged:
		merge_txt = "Merged"

	var header := "Skill %d (%s)" % [slot_idx, parity_txt]
	var card_val := card.get_effective_value()
	var bonus := state.next_skill_bonus if state != null else 0
	var skill_val := card_val + bonus
	if state != null:
		skill_val = state.modified_value(ModifierQuery.CARD_VALUE, skill_val, ally, null, card)

	var subtitle: String
	if bonus != 0:
		subtitle = "%s  •  %d (%d%+d) Value" % [merge_txt, skill_val, card_val, bonus]
	else:
		subtitle = "%s  •  %d Value" % [merge_txt, skill_val]

	var body_lines := _resolve_description_lines(
		skill, ally, skill_val, is_merged, state, tooltip_catalog, card
	)

	if not is_merged and skill.merged_description.strip_edges() != "":
		var no_blocks: Array[SkillEffect] = []
		var merged_preview := _substitute_tokens(
			_localized(skill, "merged_desc", skill.merged_description), skill_val, state, no_blocks,
			ally, tooltip_catalog, MUTED_ICON_SIZE
		)
		body_lines.append("\n[color=%s][font_size=12]%s[/font_size][/color]" % [COL_MUTED, merged_preview])

	var moxie_gain: int = card_val
	if state != null:
		moxie_gain = state.modified_value(ModifierQuery.MOXIE, card_val, ally, ally, card)
	var next_moxie := mini(ally.max_moxie, ally.moxie + moxie_gain)
	var ready_tag := "  [b][color=%s]ULT READY![/color][/b]" % COL_OK if next_moxie >= ally.max_moxie else ""
	var footer := "[color=%s]Moxie: %d → %d/%d (+%d)[/color]%s" % [
		COL_MOXIE, ally.moxie, next_moxie, ally.max_moxie, moxie_gain, ready_tag
	]

	var accent := Color(0.49, 0.83, 0.99) if ally.is_ally else Color(0.95, 0.55, 0.45)

	return {
		"header": header,
		"subtitle": subtitle,
		"categories": skill.get_active_categories(is_merged),
		"body": _linked_body(state, body_lines),
		"footer": footer,
		"accent": accent,
		"keywords": _keywords(skill, is_merged, state, tooltip_catalog),
	}


## Returns structured data for an ally's kit: both skill slots in one panel, so an ally can be
## read - and the terms it names followed - without a card being held over it.
##
## No card is being played here, so `[Value]` keeps its own words instead of printing a number
## no card has decided yet: the footer points at the drag preview, which is where a card's own
## value is shown. `badge_code` is the rail's A1/A2/A3, matching the Ultimate callout's header.
## Nothing is listed that the two slot headings do not already say - the panel is opened by a
## click, so every line it carries is a line the player asked to read.
static func build_ally_skills_data(
	ally: Unit,
	state: GameState,
	tooltip_catalog: TooltipIconCatalog = null,
	badge_code: String = ""
) -> Dictionary:
	if ally == null or ally.data == null:
		return {}

	var name_line: String = ally.data.display_name.strip_edges()
	var header: String = badge_code
	if not name_line.is_empty():
		header = name_line if badge_code.is_empty() else "%s • %s" % [badge_code, name_line]

	var blocks: PackedStringArray = PackedStringArray()
	var keywords: Array[Dictionary] = []
	for slot: int in [1, 2]:
		var skill: SkillData = ally.data.skill_1 if slot == 1 else ally.data.skill_2
		if skill == null:
			continue
		if not blocks.is_empty():
			blocks.append("")
		blocks.append(_kit_block(skill, slot, tooltip_catalog))
		_absorb_keywords(keywords, _keywords(skill, false, state, tooltip_catalog))
	if blocks.is_empty():
		return {}

	return {
		"header": header,
		"categories": PackedStringArray(),
		"body": _linked_body(state, blocks),
		"footer": "[color=%s]Hold a card over an ally to see its value.[/color]" % COL_MUTED,
		"accent": Color(0.49, 0.83, 0.99),
		"keywords": keywords,
	}


## One entry per skill slot of `unit`, base prose first and the bonus rule split out.
##
## Returns [] when the unit has no data or no skills. Each entry carries the keys "slot",
## "categories", "base_body", "bonus_kind", "bonus_threshold", "bonus_body" and "keywords";
## `bonus_kind` is "merged", "threshold" or "". Tokens stay unresolved: this surface teaches
## the rule, the card-drag callout resolves the number.
static func build_unit_kit(
	unit: Unit, state: GameState, tooltip_catalog: TooltipIconCatalog = null
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if unit == null or unit.data == null:
		return out
	var slots: Array[SkillData] = [unit.data.skill_1, unit.data.skill_2, unit.data.ultimate]
	var ids: PackedStringArray = ["skill_1", "skill_2", "ultimate"]
	for i: int in ids.size():
		var skill: SkillData = slots[i]
		if skill == null:
			continue
		out.append(_unit_kit_entry(ids[i], skill, state, tooltip_catalog))
	return out


static func _unit_kit_entry(
	slot: String, skill: SkillData, state: GameState, catalog: TooltipIconCatalog
) -> Dictionary:
	var merged: String = _localized(skill, "merged_desc", skill.merged_description)
	var bonus_kind: String = ""
	var bonus_body: String = ""
	if not merged.strip_edges().is_empty():
		bonus_kind = "threshold" if skill.condition_threshold > 0 else _bonus_kind_of(skill)
		bonus_body = _readable(
			KitProseFormatter.strip_bonus_label(merged), catalog, MUTED_ICON_SIZE, MERGED_INK
		)
	var keywords: Array[Dictionary] = _keywords(skill, false, state, catalog)
	_absorb_keywords(keywords, _keywords(skill, true, state, catalog))
	return {
		"slot": slot,
		"categories": skill.get_active_categories(false),
		"base_body": _readable(_localized(skill, "desc", skill.description), catalog, 0),
		"bonus_kind": bonus_kind,
		"bonus_label": _bonus_label_of(skill) if not bonus_kind.is_empty() else "",
		"bonus_threshold": skill.condition_threshold,
		"bonus_body": bonus_body,
		"keywords": keywords,
	}


static func _bonus_kind_of(skill: SkillData) -> String:
	return "merged_instead" if skill.merged_mode == SkillData.MergedMode.OR else "merged"


static func _bonus_label_of(skill: SkillData) -> String:
	if skill.condition_threshold > 0:
		var template: String = TranslationLoader.translate_key(KEY_BONUS_THRESHOLD, SOURCE_BONUS_THRESHOLD)
		if template.contains("%d"):
			return template % skill.condition_threshold
		return "%s %d+" % [template, skill.condition_threshold]
	if _bonus_kind_of(skill) == "merged_instead":
		return TranslationLoader.translate_key(KEY_MERGED_INSTEAD, SOURCE_MERGED_INSTEAD)
	return TranslationLoader.translate_key(KEY_MERGED, SOURCE_MERGED)


## Returns structured data when hovering an Enemy's Dice IntentLabel.
static func build_enemy_intent_data(
	intent: EnemyIntent, state: GameState, tooltip_catalog: TooltipIconCatalog = null
) -> Dictionary:
	if intent == null or intent.enemy == null or intent.skill == null:
		return {}

	var enemy := intent.enemy
	var skill := intent.skill
	var val := intent.effective_value
	var is_odd := (val % 2 == 1)
	var slot_idx := 1 if is_odd else 2
	var parity_txt := "Odd" if is_odd else "Even"

	var header := "Skill %d (%s)" % [slot_idx, parity_txt]

	var cond_txt := ""
	if skill.condition_threshold > 0:
		cond_txt = "≥%d Active" % skill.condition_threshold if intent.condition_met \
			else "<%d Base" % skill.condition_threshold

	var mod_txt := ""
	if enemy.value_modifier != 0:
		mod_txt = " (Roll %d %+d)" % [intent.raw_dice_value, enemy.value_modifier]

	var value_txt := "%d Value%s" % [val, mod_txt]
	var subtitle := "%s  •  %s" % [cond_txt, value_txt] if cond_txt != "" else value_txt

	var body_lines := _resolve_description_lines(
		skill, enemy, val, intent.condition_met, state, tooltip_catalog
	)

	if intent.will_trigger_ultimate() and enemy.data.ultimate != null:
		var ult := enemy.data.ultimate
		var ult_lines := _resolve_description_lines(ult, enemy, 0, false, state, tooltip_catalog)
		body_lines.append("\n[b][color=%s]CHAINS ULTIMATE — %s:[/color][/b]" % [
			COL_ULT, _localized(ult, "name", ult.skill_name)
		])
		body_lines.append_array(ult_lines)

	var gain: int = intent.moxie_gain()
	var next_moxie := mini(enemy.max_moxie, enemy.moxie + gain)
	var ult_warn := "  [b][color=%s]CASTS ULT![/color][/b]" % COL_ULT if intent.will_trigger_ultimate() else ""
	var footer := "[color=%s]Moxie after roll: %d → %d/%d (+%d)[/color]%s" % [
		COL_MOXIE, enemy.moxie, next_moxie, enemy.max_moxie, gain, ult_warn
	]

	return {
		"header": header,
		"subtitle": subtitle,
		"categories": skill.get_active_categories(intent.condition_met),
		"body": _linked_body(state, body_lines),
		"footer": footer,
		"accent": Color(1.0, 0.36, 0.36) if intent.will_trigger_ultimate() else Color(0.95, 0.55, 0.45),
		"keywords": _keywords(skill, intent.condition_met, state, tooltip_catalog),
	}


## Returns structured data when hovering an Ally or Enemy Moxie/Ultimate Orb (A1-A3 / E1-E3).
static func build_orb_ultimate_data(
	unit: Unit,
	badge_code: String,
	state: GameState,
	intent: EnemyIntent = null,
	tooltip_catalog: TooltipIconCatalog = null
) -> Dictionary:
	if unit == null or unit.data == null:
		return {}

	var ult: SkillData = unit.data.ultimate
	var header := "%s • %s Ultimate" % [badge_code, unit.data.display_name]
	if ult == null:
		return {
			"header": header,
			"subtitle": "Moxie %d / %d" % [unit.moxie, unit.max_moxie],
			"categories": PackedStringArray(),
			"body": "[color=%s]No Ultimate configured in res://Data/json/skills.json.[/color]" % COL_MUTED,
			"footer": "",
			"accent": Color(0.6, 0.65, 0.75),
		}

	var subtitle := "%s  •  %d Moxie" % [_localized(ult, "name", ult.skill_name), unit.max_moxie]
	var body_lines := _resolve_description_lines(ult, unit, 0, false, state, tooltip_catalog)

	var footer: String
	var accent: Color
	if unit.is_ally:
		if unit.ult_used_this_turn:
			footer = "[color=%s]Already unleashed this turn (%d/%d Moxie)[/color]" % [COL_MUTED, unit.moxie, unit.max_moxie]
			accent = Color(0.55, 0.60, 0.70)
		elif unit.can_cast_ultimate:
			footer = "[b][color=%s]READY — Click orb to unleash (0 Action)![/color][/b]" % COL_OK
			accent = Color(1.0, 0.84, 0.32)
		else:
			var need := maxi(0, unit.max_moxie - unit.moxie)
			footer = "[color=%s]Moxie: %d / %d (Play +%d Card Value to charge)[/color]" % [COL_MOXIE, unit.moxie, unit.max_moxie, need]
			accent = Color(0.72, 0.52, 0.98)
	else:
		if intent != null and intent.will_trigger_ultimate():
			footer = "[b][color=%s]DANGER: Roll %d fills %d/%d → Casts this turn![/color][/b]" % [
				COL_ULT, intent.effective_value, unit.max_moxie, unit.max_moxie
			]
			accent = Color(1.0, 0.32, 0.36)
		else:
			footer = "[color=%s]Enemy Moxie: %d / %d (Casts immediately at %d)[/color]" % [
				COL_MOXIE, unit.moxie, unit.max_moxie, unit.max_moxie
			]
			accent = Color(0.90, 0.38, 0.44)

	return {
		"header": header,
		"subtitle": subtitle,
		"categories": ult.get_active_categories(false),
		"body": _linked_body(state, body_lines),
		"footer": footer,
		"accent": accent,
		"keywords": _keywords(ult, false, state, tooltip_catalog),
	}


static func _resolve_description_lines(
	skill: SkillData,
	caster: Unit,
	initial_val: int,
	is_merged: bool,
	state: GameState,
	tooltip_catalog: TooltipIconCatalog = null,
	exclude_card: Card = null
) -> PackedStringArray:
	var out: PackedStringArray = []

	var base_txt := _substitute_tokens(
		_localized(skill, "desc", skill.description).strip_edges(), initial_val, state,
		skill.base_effects, caster, tooltip_catalog, 0, exclude_card
	)
	var merged_txt := _substitute_tokens(
		_localized(skill, "merged_desc", skill.merged_description).strip_edges(), initial_val, state,
		skill.merged_effects, caster, tooltip_catalog, 0, exclude_card
	)

	if not is_merged:
		if base_txt != "":
			out.append(base_txt)
	else:
		match skill.merged_mode:
			SkillData.MergedMode.OR:
				out.append(merged_txt if merged_txt != "" else base_txt)
			SkillData.MergedMode.AND_MERGED_FIRST, SkillData.MergedMode.AND_BASE_FIRST:
				if base_txt != "":
					out.append(base_txt)
				if merged_txt != "":
					var sep := "\n" if not out.is_empty() else ""
					out.append(sep + "[color=#FDE68A]%s[/color]" % merged_txt)

	if out.is_empty():
		out.append(TranslationLoader.translate_key("ui.skill.no_description", "No description."))
	return out


static func _localized(skill: SkillData, suffix: String, english: String) -> String:
	if skill == null or skill.skill_id.is_empty():
		return english
	return TranslationLoader.translate_key("skill.%s.%s" % [skill.skill_id, suffix], english)


static func _substitute_tokens(
	text: String,
	val: int,
	state: GameState,
	blocks: Array[SkillEffect] = [],
	caster: Unit = null,
	tooltip_catalog: TooltipIconCatalog = null,
	icon_size: int = 0,
	exclude_card: Card = null
) -> String:
	if text == "":
		return ""

	var primary_computed: int = _compute_primary_value(val, state, blocks, caster)
	var result: String = text
	result = _substitute_shield_token(result, val, caster)
	result = _substitute_half_card_token(result, val, state, exclude_card)
	result = _substitute_arithmetic_tokens(result, val)
	result = _substitute_bracket_tokens(result, val)
	result = _substitute_highest_card_token(result, state, exclude_card)
	result = _substitute_value_phrases(result, val, primary_computed, blocks)
	if tooltip_catalog != null:
		result = tooltip_catalog.format_description(result, icon_size)
	return result


static func _compute_primary_value(val: int, state: GameState, blocks: Array[SkillEffect], caster: Unit) -> int:
	if blocks.is_empty():
		return val
	var first_eb := blocks[0] as EffectBlock
	if first_eb == null or not first_eb.has_method("compute_value_from_inputs"):
		return val
	var sample_target := _pick_sample_target(caster, state)
	return first_eb.compute_value_from_inputs(val, 0, state, sample_target, caster)


static func _substitute_shield_token(text: String, val: int, caster: Unit) -> String:
	if caster == null:
		return text
	var rx := RegEx.new()
	rx.compile("\\[Value\\s*\\+\\s*(?:Caster's\\s+)?Shield\\]")
	var result: String = text
	for shield_match: RegExMatch in rx.search_all(text):
		var shield_val: int = caster.shield
		var total: int = val + shield_val
		var shield_hint: String = "(+%d from Shield)" % shield_val if shield_val > 0 else "(+Shield)"
		result = _place_clause_hint(result, shield_match.get_string(0), _num_bb(total), shield_hint)
	return result


static func _substitute_half_card_token(text: String, val: int, state: GameState, exclude_card: Card) -> String:
	var rx := RegEx.new()
	rx.compile("\\[Value\\s*\\+\\s*Highest\\s+Card(?:\\s+in\\s+Hand)?\\s*/\\s*(\\d+)\\]")
	var result: String = text
	for hand_match: RegExMatch in rx.search_all(text):
		var divisor: int = int(hand_match.get_string(1))
		var hand_val: int = 0
		if state != null:
			var hi_card: Card = state.get_highest_card_in_hand(exclude_card)
			if hi_card != null:
				hand_val = hi_card.get_effective_value()
		var bonus: int = maxi(1, int(float(hand_val) / float(maxi(1, divisor)))) if hand_val > 0 else 0
		var hand_hint: String = "(+half of highest card in hand)" if divisor == 2 \
			else "(+1/%d of highest card in hand)" % divisor
		result = _place_clause_hint(result, hand_match.get_string(0), _num_bb(val + bonus), hand_hint)
	return result

static func _substitute_arithmetic_tokens(text: String, val: int) -> String:
	var result: String = text
	var div_add_rx := RegEx.new()
	div_add_rx.compile("\\[Value\\s*/\\s*(\\d+)\\s*\\+\\s*(\\d+)\\]")
	for div_add_match: RegExMatch in div_add_rx.search_all(text):
		var divisor: int = int(div_add_match.get_string(1))
		var add: int = int(div_add_match.get_string(2))
		var divided: int = maxi(1, int(float(val) / float(maxi(1, divisor)))) if val > 0 else 0
		result = result.replace(div_add_match.get_string(0), _num_bb(divided + add))

	var times_rx := RegEx.new()
	times_rx.compile("\\[Value\\s*(?:x|\\*)\\s*(\\d+)\\]")
	for times_match: RegExMatch in times_rx.search_all(result):
		var mult: int = int(times_match.get_string(1))
		result = result.replace(times_match.get_string(0), _num_bb(val * mult))
	return result


static func _substitute_bracket_tokens(text: String, val: int) -> String:
	var rx := RegEx.new()
	rx.compile("\\[\\s*[Vv]alue\\s*(?:([+\\-*/])\\s*(\\d+))?\\s*\\]")
	var result: String = text
	for m: RegExMatch in rx.search_all(text):
		var op := m.get_string(1)
		var rhs := int(m.get_string(2)) if m.get_string(2) != "" else 0
		var n := val
		match op:
			"+": n = val + rhs
			"-": n = maxi(0, val - rhs)
			"*": n = val * rhs
			"/": n = maxi(1, int(float(val) / float(maxi(1, rhs))))
		result = result.replace(m.get_string(0), _num_bb(n))
	return result

static func _substitute_highest_card_token(text: String, state: GameState, exclude_card: Card) -> String:
	if state == null:
		return text
	var hi_card := state.get_highest_card_in_hand(exclude_card)
	var hi_val := hi_card.get_effective_value() if hi_card != null else 0
	var rx := RegEx.new()
	rx.compile("\\[?(\\d+)\\s*\\+\\s*Highest Card(?:\\s+in\\s+Hand)?\\]?")
	var result: String = text
	for hm: RegExMatch in rx.search_all(text):
		var total := int(hm.get_string(1)) + hi_val
		result = _place_clause_hint(result, hm.get_string(0), _num_bb(total), "(+highest card in hand)")
	return result


static func _substitute_value_phrases(text: String, val: int, primary_computed: int, blocks: Array[SkillEffect]) -> String:
	var rx := RegEx.new()
	rx.compile("(?i)(\\{value\\}|card's value|card value|dice value|rolled value)")
	var result: String = text
	for pm: RegExMatch in rx.search_all(text):
		result = result.replace(pm.get_string(0), _num_bb(primary_computed if blocks.size() == 1 else val))
	return result


static func _place_clause_hint(text: String, token: String, number_bb: String, hint: String) -> String:
	var idx: int = text.find(token)
	if idx < 0:
		return text
	var before: String = text.substr(0, idx)
	var after: String = text.substr(idx + token.length())
	var hint_bb: String = " [color=%s]%s[/color]" % [COL_MUTED, hint]
	var dot_idx: int = after.find(".")
	var nl_idx: int = after.find("\n")
	var cut: int = -1
	if dot_idx >= 0 and nl_idx >= 0:
		cut = mini(dot_idx, nl_idx)
	elif dot_idx >= 0:
		cut = dot_idx
	elif nl_idx >= 0:
		cut = nl_idx
	if cut >= 0:
		return before + number_bb + after.substr(0, cut) + hint_bb + after.substr(cut)
	return before + number_bb + after + hint_bb


static func _pick_sample_target(caster: Unit, state: GameState) -> Unit:
	if caster == null or state == null:
		return null
	var pool: Array[Unit] = state.get_living_enemies() if caster.is_ally else state.get_living_allies()
	return pool[0] if not pool.is_empty() else null


static func _num_bb(n: int) -> String:
	return "[color=%s]%d[/color]" % [COL_NUM, n]


static func _keywords(
	skill: SkillData, is_merged: bool, state: GameState, catalog: TooltipIconCatalog
) -> Array[Dictionary]:
	if state == null or not FeatureFlags.is_active(state.flags, KEYWORD_FLAG):
		return []
	return KeywordGlossary.collect(skill, is_merged, catalog)


static func _linked_body(state: GameState, lines: PackedStringArray) -> String:
	var text: String = "\n".join(lines)
	if state == null or not FeatureFlags.is_active(state.flags, KEYWORD_FLAG):
		return text
	return KeywordGlossary.linkify(text)


static func _kit_block(skill: SkillData, slot: int, catalog: TooltipIconCatalog) -> String:
	var parity: String = "Odd" if slot == 1 else "Even"
	var lines: PackedStringArray = PackedStringArray()
	lines.append("[b]Skill %d (%s)[/b]" % [slot, parity])
	lines.append(_readable(_localized(skill, "desc", skill.description), catalog, 0))
	var merged: String = _readable(
		_localized(skill, "merged_desc", skill.merged_description), catalog, MUTED_ICON_SIZE
	)
	if not merged.is_empty():
		lines.append("[color=%s][font_size=12]%s[/font_size][/color]" % [COL_MUTED, merged])
	return "\n".join(lines)


static func _readable(
	text: String, catalog: TooltipIconCatalog, icon_size: int, num_ink: String = COL_NUM
) -> String:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return ""
	var result: String = KitProseFormatter.humanize(trimmed, num_ink)
	if catalog != null:
		result = catalog.format_description(result, icon_size)
	return result


static func _absorb_keywords(into: Array[Dictionary], more: Array[Dictionary]) -> void:
	for card: Dictionary in more:
		var id: String = str(card.get("id", ""))
		if id.is_empty() or _has_keyword(into, id):
			continue
		into.append(card)


static func _has_keyword(cards: Array[Dictionary], id: String) -> bool:
	for card: Dictionary in cards:
		if str(card.get("id", "")) == id:
			return true
	return false
