class_name KitProseFormatter
extends RefCounted
## Rewrites an authored skill description into the prose a kit panel reads.
##
## A kit row is scanned, not studied, so `[Value / 2 + 1]` becomes `+(½ Value + 1)` before
## the panel sees it: an operator expression is grouped, an operator is a human glyph
## (`½`, `×`, `−`) instead of code syntax, a scaling formula keeps only its core number and
## states its rule as a muted hint at the end of the sentence, and a signed delta takes the
## number ink so every magnitude on the panel reads at one weight. `Data/json/skills.json`
## stays the single place the rule itself is authored.

#region Constants
## The hint ink a scaling rule wears, matching the card-drag callout's own muted clause.
const COL_HINT: String = "#9CA3AF"
const HINT_HIGHEST_CARD: String = "highest card in hand"
const FRACTIONS: Dictionary = {"2": "½", "3": "⅓", "4": "¼"}
const TIMES: String = "×"
const MINUS: String = "−"
const SENTENCE_ENDS: String = ".\n。！？"
#endregion


#region Public Methods
## Humanizes every value token in `text` and inks a signed delta with `num_ink`.
static func humanize(text: String, num_ink: String) -> String:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return text
	var result: String = _place_scaling_hints(trimmed, num_ink)
	result = _group_formulas(result, num_ink)
	result = _phrase_value(result, num_ink)
	return _ink_deltas(result, num_ink)


## Removes the authored rule label (`Merged (Instead): `, `Roll ≥ 5: `) from a bonus line so
## the panel prints its own localized badge in front of the remaining prose.
static func strip_bonus_label(text: String) -> String:
	var trimmed: String = text.strip_edges()
	var rx: RegEx = RegEx.new()
	rx.compile("^[^:\\n]{1,40}:\\s*")
	var hit: RegExMatch = rx.search(trimmed)
	if hit == null:
		return trimmed
	return trimmed.substr(hit.get_end()).strip_edges()
#endregion


#region Private Methods
static func _place_scaling_hints(text: String, num_ink: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile(
		"\\[\\s*([Vv]alue|\\d+)\\s*\\+\\s*Highest\\s+Card(?:\\s+in\\s+Hand)?(?:\\s*/\\s*(\\d+))?\\s*\\]"
	)
	var result: String = text
	for m: RegExMatch in rx.search_all(text):
		var core: String = m.get_string(1)
		var divisor: String = m.get_string(2)
		var hint: String = "(+%s)" % HINT_HIGHEST_CARD if divisor.is_empty() \
			else "(+%s %s)" % [_fraction(divisor), HINT_HIGHEST_CARD]
		result = _place_before_sentence_end(result, m.get_string(0), _ink(core, num_ink), hint)
	return result


static func _place_before_sentence_end(
	text: String, token: String, replacement: String, hint: String
) -> String:
	var idx: int = text.find(token)
	if idx < 0:
		return text
	var after: String = text.substr(idx + token.length())
	var head: String = text.substr(0, idx) + replacement
	var cut: int = _sentence_end(after)
	if cut < 0:
		return "%s %s" % [head + after, _ink_hint(hint)]
	return "%s %s%s" % [head + after.substr(0, cut), _ink_hint(hint), after.substr(cut)]


static func _group_formulas(text: String, num_ink: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("\\[\\s*([Vv]alue[^\\[\\]\\n]{0,40}?)\\s*\\]")
	var result: String = text
	for m: RegExMatch in rx.search_all(text):
		var token: String = m.get_string(0)
		var idx: int = result.find(token)
		if idx < 0:
			continue
		var start: int = idx
		var sign_prefix: String = ""
		if idx > 0 and _is_sign(result.substr(idx - 1, 1)) and _opens_clause(result, idx):
			sign_prefix = result.substr(idx - 1, 1)
			start = idx - 1
		var inner: String = _humanize_expression(m.get_string(1))
		var body: String = "(%s)" % inner if _is_compound(inner) else inner
		var repl: String = _ink(sign_prefix + body, num_ink)
		result = result.substr(0, start) + repl + result.substr(idx + token.length())
	return result


static func _humanize_expression(inner: String) -> String:
	var out: String = inner.strip_edges()
	out = _replace_ci(out, "Highest Card in Hand", HINT_HIGHEST_CARD)
	out = _replace_ci(out, "Highest Card", HINT_HIGHEST_CARD)
	out = _apply_times(out)
	out = _apply_fraction(out)
	out = _collapse(out.replace("-", " %s " % MINUS))
	return _collapse(out.replace("+", " + "))


static func _apply_times(text: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("(?i)([A-Za-z' ]{3,24}?)\\s*(?:\\*|x|×)\\s*(\\d+)")
	var result: String = text
	for m: RegExMatch in rx.search_all(text):
		var subject: String = m.get_string(1).strip_edges()
		result = result.replace(m.get_string(0), "%s%s %s" % [m.get_string(2), TIMES, subject])
	return result


static func _apply_fraction(text: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("(?i)([A-Za-z' ]{3,24}?)\\s*/\\s*(\\d+)")
	var result: String = text
	for m: RegExMatch in rx.search_all(text):
		var subject: String = m.get_string(1).strip_edges()
		result = result.replace(m.get_string(0), "%s %s" % [_fraction(m.get_string(2)), subject])
	return result


static func _phrase_value(text: String, num_ink: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("(?i)\\{value\\}")
	return rx.sub(text, _ink("Value", num_ink), true)


static func _ink_deltas(text: String, num_ink: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("(?<![\\w\\]=\\-])([+\\-])(\\d+)\\b")
	var result: String = text
	for m: RegExMatch in rx.search_all(text):
		var written: String = m.get_string(0)
		if result.find(written) < 0:
			continue
		result = result.replace(written, _ink(written.replace("-", MINUS), num_ink))
	return result


static func _fraction(divisor: String) -> String:
	if FRACTIONS.has(divisor):
		return str(FRACTIONS[divisor])
	return "1/%s" % divisor


static func _sentence_end(text: String) -> int:
	for i: int in range(text.length()):
		if SENTENCE_ENDS.contains(text.substr(i, 1)):
			return i
	return -1


static func _opens_clause(text: String, idx: int) -> bool:
	if idx < 2:
		return idx == 1 and text.substr(0, 1) == " "
	var before: String = text.substr(idx - 2, 1)
	return before == " " or before == "("


static func _is_sign(glyph: String) -> bool:
	return glyph == "+" or glyph == "-"


static func _is_compound(inner: String) -> bool:
	return inner.contains(" + ") or inner.contains(" %s " % MINUS)


static func _replace_ci(text: String, needle: String, replacement: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("(?i)%s" % needle.replace(" ", "\\s+"))
	return rx.sub(text, replacement, true)


static func _collapse(text: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile(" {2,}")
	return rx.sub(text, " ", true).strip_edges()


static func _ink(text: String, num_ink: String) -> String:
	return "[color=%s]%s[/color]" % [num_ink, text]


static func _ink_hint(hint: String) -> String:
	return "[color=%s]%s[/color]" % [COL_HINT, hint]
#endregion
