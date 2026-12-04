class_name KeywordGlossary
extends RefCounted
## The keyword cards a skill callout chains into.
##
## One table names every term the interface can explain in prose, and one walk turns a
## skill into the ordered cards a stack draws: the terms its description actually
## mentions first, then the terms those definitions mention, depth by depth. A term is
## recorded before it is expanded, so a definition that names the term that named it
## cannot loop, and the first appearance fixes the reading order.
##
## Pure: text in, plain Dictionaries out, no nodes and no file system, so the extraction
## and the chaining are unit-testable headlessly (GDTest/KeywordGlossaryTest.gd).
##
## The numbers a body prints are read off `Unit.STATUS_DEFS` and the counters beside it
## instead of being retyped here, so a status whose value changes cannot leave the
## glossary explaining the old one.

#region Constants
## How many definition hops a chain follows ("Gloom" -> "True Damage" -> "Shield").
const MAX_DEPTH: int = 2
## The most cards one stack holds, so a long chain cannot cover the board.
const MAX_CARDS: int = 4
## The `[url]` meta prefix a linked term carries in a rich-text body.
const META_PREFIX: String = "kw:"
## The two shapes a prose term is matched in, matching TooltipIconCatalog's: a spaced script
## is bounded by a letter or digit on each side, a CJK one has to match as a substring.
const BOUNDED_PATTERN: String = "(?<![\\p{L}\\p{N}])(%s)(?![\\p{L}\\p{N}])"
const UNBOUNDED_PATTERN: String = "(%s)"
## The registry: term id -> `{title, body, values, icon_id, accent, aliases}`.
## `values` fills the body's `%d` placeholders in order; `aliases` are the prose forms
## the term is matched in, word-bounded for spaced scripts and plain substrings for CJK.
const KEYWORDS: Dictionary = {
	"gloom": {
		"title": "Gloom",
		"body": "Loses %d HP per stack at the end of every round. Stacks never wear off.",
		"values": [Unit.GLOOM_DAMAGE_PER_STACK],
		"icon_id": "gloom",
		"accent": Color(0.75, 0.52, 0.98),
		"aliases": ["gloom", "glooms"],
	},
	"regeneration": {
		"title": "Regeneration",
		"body": "Heals %d HP at the end of every round, then loses 1 round.",
		"values": [Unit.REGENERATION_HEAL_PER_TICK],
		"icon_id": "regeneration",
		"accent": Color(0.43, 0.91, 0.72),
		"aliases": ["regeneration"],
	},
	"shield": {
		"title": "Shield",
		"body": "Absorbs damage before HP. Any Shield left expires at the end of the round.",
		"values": [],
		"icon_id": "shield",
		"accent": Color(0.55, 0.80, 0.98),
		"aliases": ["shield", "shields", "shielded"],
	},
	"true_damage": {
		"title": "True Damage",
		"body": "Bypasses Shield and reduces HP directly. Shield is left untouched.",
		"values": [],
		"icon_id": "true_damage",
		"accent": Color(0.86, 0.32, 0.96),
		"aliases": ["true damage"],
	},
	"moxie": {
		"title": "Moxie",
		"body": "Charges as cards are played. At a full gauge the Ultimate casts for free.",
		"values": [],
		"icon_id": "moxie",
		"accent": Color(0.78, 0.49, 1.0),
		"aliases": ["moxie"],
	},
	"value_modifier": {
		"title": "Value Modifier",
		"body": "Added to every dice roll this unit makes. A negative modifier weakens it.",
		"values": [],
		"icon_id": "value_modifier",
		"accent": Color(0.95, 0.55, 0.45),
		"aliases": ["value modifier", "value modifiers"],
	},
}
#endregion

#region Private Variables
# Compiled alias patterns, keyed by alias: a hover asks for the same handful of words
# every time and a RegEx is not worth rebuilding per call.
static var _alias_patterns: Dictionary[String, RegEx] = {}
static var _link_pattern: RegEx = null
static var _alias_ids: Dictionary[String, String] = {}
#endregion


#region Public Methods
## The cards `skill` chains into, in the order they should be read.
## @param skill     - the skill about to resolve; null yields no cards
## @param is_merged - whether the merged half is the one that fires
## @param catalog   - the icon catalog, so a term can carry its glyph
## @return Array[Dictionary] each `{id, title, body, accent, icon, depth, is_debuff}`
static func collect(
	skill: SkillData, is_merged: bool, catalog: TooltipIconCatalog = null
) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if skill == null:
		return cards
	var visited: Dictionary[String, bool] = {}
	var queue: Array[Dictionary] = _seed_queue(skill, is_merged)
	var cursor: int = 0
	while cursor < queue.size() and cards.size() < MAX_CARDS:
		var item: Dictionary = queue[cursor]
		cursor += 1
		var id: String = str(item.get("id", ""))
		if id.is_empty() or visited.has(id) or not KEYWORDS.has(id):
			continue
		visited[id] = true
		var depth: int = _int_of(item, "depth")
		var entry: Dictionary = KEYWORDS[id]
		cards.append(_build_card(id, entry, depth, catalog))
		if depth >= MAX_DEPTH:
			continue
		for child_id: String in _mentioned_ids(_body(entry, id)):
			if not visited.has(child_id):
				queue.append({"id": child_id, "depth": depth + 1})
	return cards


## True when `text` names `status_id` in prose, so a test can hold the aliases to the
## copy the game draws.
static func names_status(text: String, status_id: String) -> bool:
	return _mentioned_ids(text).has(status_id.strip_edges().to_lower())


## The card explaining one term, or `{}` when the glossary has no entry for it.
## @param id      - a term id ("gloom", "shield", ...)
## @param catalog - the icon catalog, so the card carries its glyph
## @param depth   - how many definition hops from the hovered skill it sits at
static func card_for(id: String, catalog: TooltipIconCatalog = null, depth: int = 0) -> Dictionary:
	var key: String = id.strip_edges().to_lower()
	if not KEYWORDS.has(key):
		return {}
	var entry: Dictionary = KEYWORDS[key]
	return _build_card(key, entry, maxi(0, depth), catalog)


## The `[url]` meta id a linked term carries, so a rich-text body can name the card it wants.
static func meta_for(id: String) -> String:
	return META_PREFIX + id.strip_edges().to_lower()


## The term a `[url]` meta id names, or "" when the id is not one of ours.
static func id_of_meta(meta: Variant) -> String:
	if not (meta is String):
		return ""
	var text: String = meta
	if not text.begins_with(META_PREFIX):
		return ""
	return text.trim_prefix(META_PREFIX).strip_edges().to_lower()


## Wraps every term `text` names in a `[url=kw:<id>]` link, so the callout can open that
## term's card on hover or tap without listing every card up front.
##
## Walks the string tag by tag and only rewrites plain prose: an `[img]` payload is a file
## path, and a term already inside a `[url]` is already a link, so neither is touched. A term
## the catalog coloured stays coloured - the link goes around the colour, not through it.
static func linkify(text: String) -> String:
	var regex: RegEx = _link_regex()
	if regex == null or text.is_empty():
		return text
	return _linkify_walk(text, regex)
#endregion


#region Private Methods
# The terms the skill itself starts from: what its description says, then what its
# effects do, because a localized line may paraphrase a term the effect still applies.
static func _seed_queue(skill: SkillData, is_merged: bool) -> Array[Dictionary]:
	var queue: Array[Dictionary] = []
	for id: String in _mentioned_ids(skill.description):
		queue.append({"id": id, "depth": 0})
	if is_merged:
		for id: String in _mentioned_ids(skill.merged_description):
			queue.append({"id": id, "depth": 0})
	for id: String in _effect_ids(skill, is_merged):
		queue.append({"id": id, "depth": 0})
	return queue


# Mirrors GameManager._resolve_skill()'s order, so the glossary explains the effects in
# the order they will actually resolve.
static func _effect_ids(skill: SkillData, is_merged: bool) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for effect: SkillEffect in skill.get_active_effects(is_merged):
		var block: EffectBlock = effect as EffectBlock
		if block == null:
			continue
		for id: String in _block_ids(block):
			if not ids.has(id):
				ids.append(id)
	return ids


# The structural half of the extraction: an effect that strips shield explains Shield
# even when the sentence next to it never says the word.
static func _block_ids(block: EffectBlock) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	match block.action_type:
		EffectBlock.Action.DEAL_TRUE_DAMAGE:
			ids.append("true_damage")
		EffectBlock.Action.GAIN_SHIELD, EffectBlock.Action.REDUCE_SHIELD:
			ids.append("shield")
		EffectBlock.Action.APPLY_MODIFIER:
			ids.append("value_modifier")
		EffectBlock.Action.APPLY_STATUS:
			var status_id: String = block.status_id.strip_edges().to_lower()
			if not status_id.is_empty():
				ids.append(status_id)
	if block.value_source == EffectBlock.ValueSource.CASTER_SHIELD and not ids.has("shield"):
		ids.append("shield")
	return ids


static func _mentioned_ids(text: String) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	if text.strip_edges().is_empty():
		return ids
	for raw_id: Variant in KEYWORDS.keys():
		var id: String = str(raw_id)
		var entry: Dictionary = KEYWORDS[id]
		for alias: String in entry.get("aliases", []):
			if _mentions(text, alias):
				ids.append(id)
				break
	return ids


static func _mentions(text: String, alias: String) -> bool:
	var regex: RegEx = _alias_regex(alias)
	return regex != null and regex.search(text) != null


# A spaced script is bounded by a letter or digit on each side, which is what `\b` does
# for English and what keeps "Gloom" from linking inside "Glooms"; a CJK sentence has no
# spaces at all, so a term written in one has to match as a plain substring.
static func _alias_regex(alias: String) -> RegEx:
	if _alias_patterns.has(alias):
		return _alias_patterns[alias]
	var regex: RegEx = RegEx.new()
	if regex.compile("(?i)(?<![\\p{L}\\p{N}])%s(?![\\p{L}\\p{N}])" % alias) != OK:
		return null
	_alias_patterns[alias] = regex
	return regex


static func _build_card(
	id: String, entry: Dictionary, depth: int, catalog: TooltipIconCatalog
) -> Dictionary:
	var body: String = _body(entry, id)
	if catalog != null:
		body = catalog.format_description(body)
	return {
		"id": id,
		"title": _title(entry, id),
		"body": body,
		"accent": entry.get("accent", Color(0.49, 0.83, 0.99)),
		"icon": _icon_tag(entry, catalog),
		"is_debuff": _is_debuff(id),
		"depth": depth,
	}


static func _title(entry: Dictionary, id: String) -> String:
	return TranslationLoader.translate_key(
		"ui.keyword.%s.title" % id, str(entry.get("title", id.capitalize()))
	)


# Translated before the numbers are folded in, so a catalog entry keeps its `%d` token
# and Tools/validate_localization.py can hold a translator to it.
static func _body(entry: Dictionary, id: String) -> String:
	var english: String = str(entry.get("body", ""))
	var text: String = TranslationLoader.translate_key("ui.keyword.%s.body" % id, english)
	var values: Array = entry.get("values", [])
	return text % values if not values.is_empty() else text


static func _icon_tag(entry: Dictionary, catalog: TooltipIconCatalog) -> String:
	if catalog == null:
		return ""
	var icon_entry: TooltipIconEntry = catalog.find_entry(str(entry.get("icon_id", "")))
	return "" if icon_entry == null else icon_entry.build_icon_tag()


# A status that `Unit.STATUS_DEFS` already calls a debuff is drawn as one here too, so
# the card's colour cannot disagree with the badge beside the portrait.
static func _is_debuff(id: String) -> bool:
	if not Unit.STATUS_DEFS.has(id):
		return false
	var raw: Variant = Unit.STATUS_DEFS[id]
	if not (raw is Dictionary):
		return false
	var def: Dictionary = raw
	var flag: Variant = def.get("is_debuff", false)
	if flag is bool:
		var debuff: bool = flag
		return debuff
	return false


# JSON numbers arrive as floats, so a depth is narrowed here rather than cast at the call
# site: `int(dict["key"])` on a Variant is the call the project's warning gate rejects.
static func _int_of(source: Dictionary, key: String) -> int:
	var raw: Variant = source.get(key, 0)
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0


static func _link_regex() -> RegEx:
	if _link_pattern != null:
		return _link_pattern
	var aliases: Array[String] = []
	for raw_id: Variant in KEYWORDS.keys():
		var id: String = str(raw_id)
		var entry: Dictionary = KEYWORDS[id]
		for alias: String in entry.get("aliases", []):
			var key: String = alias.strip_edges().to_lower()
			if key == "" or _alias_ids.has(key):
				continue
			_alias_ids[key] = id
			aliases.append(key)
	if aliases.is_empty():
		return null
	aliases.sort_custom(_is_longer_key)
	var spaced: PackedStringArray = PackedStringArray()
	var unspaced: PackedStringArray = PackedStringArray()
	for alias: String in aliases:
		if _has_unspaced_script(alias):
			unspaced.append(_escape_regex(alias))
		else:
			spaced.append(_escape_regex(alias))
	var branches: PackedStringArray = PackedStringArray()
	if not spaced.is_empty():
		branches.append(BOUNDED_PATTERN % "|".join(spaced))
	if not unspaced.is_empty():
		branches.append(UNBOUNDED_PATTERN % "|".join(unspaced))
	var regex: RegEx = RegEx.new()
	if regex.compile("(?i)(?:%s)" % "|".join(branches)) != OK:
		return null
	_link_pattern = regex
	return regex


# Tag by tag, so an image payload and an existing link are both left exactly as they are.
static func _linkify_walk(text: String, regex: RegEx) -> String:
	var out: String = ""
	var length: int = text.length()
	var cursor: int = 0
	var url_depth: int = 0
	while cursor < length:
		var bracket_at: int = text.find("[", cursor)
		var run_end: int = length if bracket_at == -1 else bracket_at
		if run_end > cursor:
			var run: String = text.substr(cursor, run_end - cursor)
			out += run if url_depth > 0 else _link_plain_run(run, regex)
		if run_end >= length:
			break

		var tag_end: int = text.find("]", run_end)
		if tag_end == -1:
			out += text.substr(run_end)
			break
		var tag: String = text.substr(run_end, tag_end - run_end + 1)
		out += tag
		cursor = tag_end + 1

		var tag_name: String = _bbcode_tag_name(tag)
		if tag_name == "url":
			url_depth = maxi(0, url_depth + (-1 if tag.begins_with("[/") else 1))
		elif tag_name == "img":
			# The payload is a texture path, which can contain any word at all.
			var close_at: int = text.find("[/img]", cursor)
			if close_at == -1:
				out += text.substr(cursor)
				return out
			out += text.substr(cursor, close_at - cursor + "[/img]".length())
			cursor = close_at + "[/img]".length()
	return out


static func _link_plain_run(run: String, regex: RegEx) -> String:
	var matches: Array[RegExMatch] = regex.search_all(run)
	if matches.is_empty():
		return run
	var out: String = ""
	var cursor: int = 0
	for match_result: RegExMatch in matches:
		out += run.substr(cursor, match_result.get_start() - cursor)
		var matched: String = match_result.get_string(0)
		var id: String = str(_alias_ids.get(matched.strip_edges().to_lower(), ""))
		if id.is_empty():
			out += matched
		else:
			out += "[url=%s]%s[/url]" % [meta_for(id), matched]
		cursor = match_result.get_end()
	out += run.substr(cursor)
	return out


# The lowercase tag name for the two tags a link has to know about, "" for anything else.
static func _bbcode_tag_name(tag: String) -> String:
	if tag.length() < 3 or not tag.begins_with("[") or not tag.ends_with("]"):
		return ""
	var inner: String = tag.substr(1, tag.length() - 2).strip_edges()
	if inner.begins_with("/"):
		inner = inner.substr(1)
	var name: String = inner
	var equals_at: int = name.find("=")
	if equals_at != -1:
		name = name.substr(0, equals_at)
	var comma_at: int = name.find(",")
	if comma_at != -1:
		name = name.substr(0, comma_at)
	name = name.to_lower()
	if name == "url" or name == "img":
		return name
	return ""


static func _has_unspaced_script(text: String) -> bool:
	for index: int in range(text.length()):
		if _is_unspaced_codepoint(text.unicode_at(index)):
			return true
	return false


static func _is_unspaced_codepoint(code: int) -> bool:
	return (code >= 0x3040 and code <= 0x30FF) \
		or (code >= 0x3400 and code <= 0x4DBF) \
		or (code >= 0x4E00 and code <= 0x9FFF) \
		or (code >= 0xAC00 and code <= 0xD7AF) \
		or (code >= 0xF900 and code <= 0xFAFF) \
		or (code >= 0x20000 and code <= 0x2FA1F)


static func _is_longer_key(a: String, b: String) -> bool:
	return a.length() > b.length()


static func _escape_regex(text: String) -> String:
	var escaped: String = text
	for special: String in ["\\", ".", "^", "$", "|", "?", "*", "+", "(", ")", "[", "]", "{", "}", "-"]:
		escaped = escaped.replace(special, "\\" + special)
	return escaped
#endregion
