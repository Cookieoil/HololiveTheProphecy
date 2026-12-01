class_name FontFallbackPlan
extends RefCounted
## The scripts the interface has to draw, and the font layers that carry them.
##
## The audience is the languages Steam players actually read, plus Vietnamese: English,
## Simplified Chinese, Russian, Spanish, Portuguese, German, French, Japanese, Korean and
## Vietnamese. Of those, the Latin and Cyrillic pairs (including every Vietnamese
## diacritic) are carried by the bundled face, and the CJK pairs are carried by system
## families, because a CJK face is ten to twenty megabytes per weight and every platform
## that can run the game already ships one.
##
## The bundled faces are placeholders. They are Noto Sans and Noto Sans Math - both SIL Open
## Font Licence 1.1, whose text sits beside them in `Data/Fonts/OFL.txt` - chosen because
## Noto Sans at weight 600 measured within three pixels of the engine's own Open Sans
## SemiBold on every label size the game draws, so the swap to a commissioned face is a
## visible change but not a re-layout. Changing the face is this file's path constants plus
## `godot --headless --path . --script res://Tools/gen_ui_theme.gd`, which rewrites
## `Scenes/HUD/UiTheme.tres`; `GDTest/UiFontCoverageTest.gd` fails if the saved theme and
## this plan ever disagree.
##
## A theme cannot fix this from `Theme.default_font` alone. The built-in theme gives
## `Label`, `Button`, `RichTextLabel`, `CheckBox` and `TabBar` their own `font` item, and a
## `Label` with a project `default_font` set still resolved Open Sans (measured), so every
## text-bearing type is overridden one by one and that list lives in `text_types()`.

#region Constants
## The bundled face every Latin, Greek, Cyrillic and Vietnamese glyph starts from.
const BASE_FONT_PATH: String = "res://Data/Fonts/NotoSans-Variable.ttf"
## The bundled face for the punctuation and symbols the game's own copy uses: the star a
## merged card wears, the arrow in a Moxie readout, "at least" in a threshold and the
## identical-to sign in the options window's title. It is Noto Sans Math rather than a
## symbols face because one family carries all of them: Noto Sans Symbols 2 measured
## without the arrow and both relations, and this one draws every mark the copy contains.
const MARK_FONT_PATH: String = "res://Data/Fonts/NotoSansMath-Regular.ttf"
## The weight the interface draws at. 600 is the engine's own SemiBold reading, so the
## bundled placeholder keeps the face's weight unchanged.
const UI_WEIGHT: int = 600
## The weight a `[b]` run draws at, because a bold run is a separate font in a theme.
const BOLD_WEIGHT: int = 700
## The weight a CJK fallback layer is asked for by the ordinary chain. The platform families
## ship a Regular and a Bold cut and nothing between, so asking for the Latin chain's 600
## snaps every translated line to Bold; 400 is the cut that exists. It is not the thin cut it
## used to be either: `Yu Gothic UI`, which now leads the Japanese list, resolves its 400 to
## the Medium face, where plain `Yu Gothic` resolved a Regular that dissolved into the
## background at 12-14 px.
const SYSTEM_WEIGHT: int = 400
## The weight a `[b]` run's CJK layer is asked for. Measured: a layer left at its 400 default
## drew `[b]偶像[/b]` exactly like `偶像`, because the variation's own weight never reached
## the platform face.
const SYSTEM_BOLD_WEIGHT: int = 700
## Script ids of every bundled face's own coverage, in the order the coverage test checks
## them.
const BUNDLED_SCRIPTS: Array[StringName] = [&"latin_vi", &"cyrillic", &"symbols"]
## Script ids carried by a system family, in the order the fallback chain tries them.
const SYSTEM_SCRIPTS: Array[StringName] = [&"ja", &"ko", &"sc", &"tc"]
## One family list per script, the platform's own names first. An entry that resolves to
## nothing is skipped rather than fatal: a player whose machine has no Korean face reads
## the other scripts normally instead of the whole interface failing.
const SYSTEM_FAMILIES: Dictionary = {
	&"ja": [
		"Yu Gothic UI", "Yu Gothic", "Meiryo", "MS Gothic", "Noto Sans CJK JP",
		"Hiragino Sans", "Noto Sans JP",
	],
	&"ko": [
		"Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans CJK KR", "Noto Sans KR",
	],
	&"sc": [
		"Microsoft YaHei", "Noto Sans CJK SC", "Noto Sans SC", "PingFang SC", "SimSun",
	],
	&"tc": [
		"Microsoft JhengHei", "Noto Sans CJK TC", "Noto Sans TC", "PingFang TC", "PMingLiU",
	],
}
## One sample per script. The coverage test asks the theme's font to draw every character
## of these, so a face that silently lost its Vietnamese or Korean coverage fails instead
## of shipping a row of missing-glyph boxes.
const SCRIPT_SAMPLES: Dictionary = {
	&"latin_vi": "ĐẶNG Việt ế ữ ơ ạ ỹ",
	&"cyrillic": "Съешь ещё Ж ё",
	&"symbols": "★☆→≥≡•—…",
	&"ja": "撃ウ日本語の",
	&"ko": "궁한국어",
	&"sc": "击龙简体中文",
	&"tc": "龍繁體中文",
}
## The theme types that draw text. Each one owns a `font` item in the built-in theme, so
## the project theme has to override every one of them.
const TEXT_TYPES: Array[StringName] = [
	&"Label", &"Button", &"CheckBox", &"RichTextLabel", &"TabBar", &"PopupMenu",
	&"TooltipLabel", &"LineEdit",
]
## The one text type that also owns a family of weight and style items, so a `[b]` or a
## `[i]` run is a separate font the theme has to supply.
const RICH_TEXT_TYPE: StringName = &"RichTextLabel"
## The rich-text items, in the order the theme fills them.
const RICH_TEXT_ITEMS: Array[StringName] = [
	&"normal_font", &"bold_font", &"italics_font", &"bold_italics_font", &"mono_font",
]
#endregion


#region Public Methods
## Every bundled face the theme needs, so a missing asset fails before a theme is saved
## that would quietly fall back to the engine's face.
static func bundled_paths() -> PackedStringArray:
	return PackedStringArray([BASE_FONT_PATH, MARK_FONT_PATH])


## Every script the plan declares, bundled first and system-carried after.
static func scripts() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for script_id: StringName in BUNDLED_SCRIPTS:
		all.append(String(script_id))
	for script_id: StringName in SYSTEM_SCRIPTS:
		all.append(String(script_id))
	return all


## The platform family names a script is carried by, most specific first.
static func families_for(script_id: StringName) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	var raw: Variant = SYSTEM_FAMILIES.get(script_id)
	if not (raw is Array):
		return names
	var listed: Array = raw
	for entry: Variant in listed:
		if entry is String:
			var family: String = entry
			names.append(family)
	return names


## A ready fallback layer for one script: a `SystemFont` the engine resolves against the
## platform, so the theme carries no CJK bytes of its own.
##
## `weight` is asked of the platform face itself. A `SystemFont` left at its own default
## declares nothing, so a layer under a 700-weight variation still drew the Regular cut.
static func system_layer(script_id: StringName, weight: int = SYSTEM_WEIGHT) -> SystemFont:
	var layer := SystemFont.new()
	layer.font_names = families_for(script_id)
	layer.font_weight = weight
	layer.allow_system_fallback = true
	return layer


## The order the CJK layers are tried for `locale`, the language's own face first.
##
## Han unification is why this exists: `体`, `言`, `直` and `骨` are one codepoint each with a
## different glyph in every CJK script, so a chain that always tries Japanese first drew most
## of a Simplified Chinese sentence out of the Japanese face and the rest out of the Chinese
## one. On Windows the two ends landed in different families at different weights, which read
## as half the sentence being blurred.
static func scripts_for_locale(locale: String) -> Array[StringName]:
	var language: String = locale.to_lower()
	if language.begins_with("ja"):
		return _leading_with(&"ja")
	if language.begins_with("ko"):
		return _leading_with(&"ko")
	if language.begins_with("zh"):
		return _leading_with(&"tc" if _is_traditional(language) else &"sc")
	return _leading_with(&"ja")


## Which script a fallback layer was built for, or an empty id for a layer that is not one of
## the platform's CJK layers (the bundled symbols face, say).
static func script_of(layer: Font) -> StringName:
	var platform_layer: SystemFont = layer as SystemFont
	if platform_layer == null:
		return &""
	for script_id: StringName in SYSTEM_SCRIPTS:
		if platform_layer.font_names == families_for(script_id):
			return script_id
	return &""


## Every weight-and-style chain the theme holds, each once. A theme shares one chain across
## all its text types, so reordering it here moves every label, button and rich-text run.
static func chains_of(theme: Theme) -> Array[FontVariation]:
	var found: Array[FontVariation] = []
	if theme == null:
		return found
	_remember(found, theme.default_font)
	for type_name: StringName in TEXT_TYPES:
		_remember(found, theme.get_font(&"font", type_name))
	for item: StringName in RICH_TEXT_ITEMS:
		_remember(found, theme.get_font(item, RICH_TEXT_TYPE))
	return found


## Points every chain in `theme` at the face `locale` writes in.
##
## The layers themselves are untouched - this is the same chain in a different order - so no
## script loses its face and no glyph becomes a missing box. Called whenever the interface
## language changes, and once at start-up with the stored one.
static func apply_locale(theme: Theme, locale: String) -> void:
	var order: Array[StringName] = scripts_for_locale(locale)
	for chain: FontVariation in chains_of(theme):
		var reordered: Array[Font] = _in_order(chain.fallbacks, order)
		if reordered == chain.fallbacks:
			continue
		chain.fallbacks = reordered


## The characters of `script_id`'s sample that `font` cannot draw. An empty answer means
## the face covers that script.
static func missing_codepoints(font: Font, script_id: StringName) -> PackedStringArray:
	var missing: PackedStringArray = PackedStringArray()
	if font == null:
		return missing
	var raw: Variant = SCRIPT_SAMPLES.get(script_id)
	if not (raw is String):
		return missing
	var sample: String = raw
	for index: int in range(sample.length()):
		var code: int = sample.unicode_at(index)
		if not font.has_char(code):
			missing.append(sample.substr(index, 1))
	return missing
#endregion


#region Private Methods
# The declared order with one script moved to the front: every layer is kept, so the result is
# a permutation of SYSTEM_SCRIPTS and never a shorter chain.
static func _leading_with(first: StringName) -> Array[StringName]:
	var order: Array[StringName] = [first]
	for script_id: StringName in SYSTEM_SCRIPTS:
		if script_id != first:
			order.append(script_id)
	return order


static func _is_traditional(language: String) -> bool:
	return (
		language.contains("tw") or language.contains("hk")
		or language.contains("mo") or language.contains("hant")
	)


static func _remember(found: Array[FontVariation], font: Font) -> void:
	if font == null:
		return
	var chain: FontVariation = font as FontVariation
	if chain == null or found.has(chain):
		return
	found.append(chain)


# The bundled symbol layer stays where it is - it carries the star and the arrow, and it is
# not a CJK face - and the platform layers follow it in `order`. A layer the order does not
# name is kept at the end rather than dropped, so an extra family in a hand-built theme is
# reordered instead of lost.
static func _in_order(layers: Array[Font], order: Array[StringName]) -> Array[Font]:
	var ordered: Array[Font] = []
	var carried: Dictionary = {}
	for layer: Font in layers:
		var script_id: StringName = script_of(layer)
		if script_id == &"":
			ordered.append(layer)
		else:
			carried[script_id] = layer
	for script_id: StringName in order:
		var raw: Variant = carried.get(script_id)
		if not (raw is Font):
			continue
		var leading: Font = raw
		ordered.append(leading)
		carried.erase(script_id)
	for raw: Variant in carried.values():
		if raw is Font:
			var leftover: Font = raw
			ordered.append(leftover)
	return ordered
#endregion
