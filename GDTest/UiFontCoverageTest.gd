class_name UiFontCoverageTest
extends GdUnitTestSuite
## Locks the interface's font chain: the project theme must draw every script the
## translations will bring, and the saved theme must still be the one
## `Core/Localization/FontFallbackPlan.gd` declares.
##
## The failure this exists for is silent. A theme that only sets `Theme.default_font` looks
## right in the inspector and renders the engine's own face anyway (measured: a `Label` with
## a project `default_font` resolved Open Sans), and a face that lost its Vietnamese coverage
## draws a row of missing-glyph boxes that no gate, snapshot or playtest reads as an error.
## So every text type is checked by name, and every script the plan declares is checked for
## a glyph it actually needs.
##
## The CJK scripts are carried by the player's own system families, so on a machine with no
## Korean face the Korean check prints a skipped notice instead of failing: the platform
## cannot be installed by this repository, and the other scripts must still be drawn.

const THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"
const THEME_SETTING: String = "gui/theme/custom"
const BASE_FACE_NAME: String = "Noto Sans"
## `体`, one codepoint that every CJK script draws as a different glyph: Han unification is
## why the chain has to lead with the language's own face instead of always with Japanese.
const SHARED_HANZI: int = 0x4F53


# The saved theme, with a failed load reported as the assertion it is instead of a null
# dereference in the next line.
func _theme() -> Theme:
	var theme: Theme = load(THEME_PATH) as Theme
	assert_object(theme).is_not_null()
	return theme


func _rich_text_font(theme: Theme, item: StringName) -> Font:
	return theme.get_font(item, FontFallbackPlan.RICH_TEXT_TYPE)


# The weight a theme item draws at, read back from the variation the generator saved.
func _weight_of(theme: Theme, item: StringName) -> float:
	var font: FontVariation = _rich_text_font(theme, item) as FontVariation
	if font == null:
		return 0.0
	var raw: Variant = font.variation_opentype.get("wght")
	if raw is float:
		var weight: float = raw
		return weight
	return 0.0


## The theme the game ships is the theme the project setting points at, and it is the one
## the running tree draws with - a saved theme nobody assigned changes nothing.
func test_the_project_theme_is_the_saved_ui_theme() -> void:
	assert_str(str(ProjectSettings.get_setting(THEME_SETTING, ""))).is_equal(THEME_PATH)
	assert_object(_theme()).is_not_null()
	var root_font: Font = get_tree().root.get_theme_font(&"font", &"Label")
	assert_str(root_font.get_font_name()).is_equal(BASE_FACE_NAME)


## Every type that draws text carries the chain itself. The built-in theme gives each of
## these its own `font` item, so a project theme that skips one silently keeps Open Sans.
func test_every_text_type_draws_with_the_bundled_face() -> void:
	var theme: Theme = _theme()
	if theme == null:
		return
	for type_name: StringName in FontFallbackPlan.TEXT_TYPES:
		var font: Font = theme.get_font(&"font", type_name)
		assert_object(font).override_failure_message(
			"%s has no font in the project theme, so it renders the engine's face." % type_name
		).is_not_null()
		if font == null:
			continue
		assert_str(font.get_font_name()).override_failure_message(
			"%s resolves %s instead of the bundled face." % [type_name, font.get_font_name()]
		).is_equal(BASE_FACE_NAME)


## A translated string with a `[b]` in it needs a bold font of its own, and a `[i]`, a
## `[s]` or a mono run resolves through items a theme can forget to fill.
func test_every_rich_text_item_is_filled() -> void:
	var theme: Theme = _theme()
	if theme == null:
		return
	for item: StringName in FontFallbackPlan.RICH_TEXT_ITEMS:
		assert_object(_rich_text_font(theme, item)).override_failure_message(
			"RichTextLabel/%s is missing, so that run falls back to the engine's face." % item
		).is_not_null()
	assert_float(_weight_of(theme, &"normal_font")).is_equal(float(FontFallbackPlan.UI_WEIGHT))
	assert_float(_weight_of(theme, &"bold_font")).is_equal(float(FontFallbackPlan.BOLD_WEIGHT))



## The two bundled faces carry the scripts they are shipped for, read from the assets
## themselves: a face that silently lost its Vietnamese or symbol coverage fails here even
## if the chain around it still resolves.
func test_the_bundled_faces_cover_every_script_they_carry() -> void:
	var base: FontFile = load(FontFallbackPlan.BASE_FONT_PATH) as FontFile
	assert_object(base).is_not_null()
	if base == null:
		return
	assert_array(FontFallbackPlan.missing_codepoints(base, &"latin_vi")).override_failure_message(
		"the bundled face lost a Vietnamese glyph"
	).is_empty()
	assert_array(FontFallbackPlan.missing_codepoints(base, &"cyrillic")).override_failure_message(
		"the bundled face lost a Cyrillic glyph"
	).is_empty()
	var symbols: FontFile = load(FontFallbackPlan.MARK_FONT_PATH) as FontFile
	assert_object(symbols).is_not_null()
	if symbols == null:
		return
	assert_array(FontFallbackPlan.missing_codepoints(symbols, &"symbols")).override_failure_message(
		"the symbols face lost one of the marks the game's own copy uses"
	).is_empty()


## The chain a translation is drawn with covers every script once the platform's own CJK
## families are consulted. A script this machine has no family for is reported, because the
## repository cannot install a font the operating system does not ship.
func test_the_chain_draws_every_script_the_ui_ships() -> void:
	var theme: Theme = _theme()
	if theme == null:
		return
	var chain: Font = _rich_text_font(theme, &"normal_font")
	assert_object(chain).is_not_null()
	if chain == null:
		return
	for script_id: StringName in FontFallbackPlan.scripts():
		var missing: PackedStringArray = FontFallbackPlan.missing_codepoints(chain, script_id)
		if missing.is_empty():
			continue
		if not FontFallbackPlan.SYSTEM_SCRIPTS.has(script_id):
			assert_array(missing).override_failure_message(
				"the bundled chain cannot draw %s" % "".join(missing)
			).is_empty()
			continue
		print("UiFontCoverageTest: SKIPPED %s - no installed family for it (missing %s)"
			% [script_id, "".join(missing)])


## The chain's fallback layers are the ones the plan names, so a theme saved before a family
## was added to the plan fails instead of quietly drawing one script short.
func test_every_cjk_script_declares_its_platform_families() -> void:
	var theme: Theme = _theme()
	if theme == null:
		return
	var chain: FontVariation = _rich_text_font(theme, &"normal_font") as FontVariation
	assert_object(chain).is_not_null()
	if chain == null:
		return
	var declared: PackedStringArray = PackedStringArray()
	for layer: Font in chain.fallbacks:
		var system_layer: SystemFont = layer as SystemFont
		if system_layer == null:
			continue
		for family: String in system_layer.font_names:
			declared.append(family)
	for script_id: StringName in FontFallbackPlan.SYSTEM_SCRIPTS:
		var families: PackedStringArray = FontFallbackPlan.families_for(script_id)
		assert_int(families.size()).override_failure_message(
			"the plan declares no family for %s" % script_id
		).is_greater(0)
		for family: String in families:
			assert_bool(declared.has(family)).override_failure_message(
				"%s is not a fallback layer of the saved theme; regenerate it with Tools/gen_ui_theme.gd"
					% family
			).is_true()


## Every CJK layer asks the platform for the weight of the chain it sits in. A layer that
## asked for nothing drew at its own 400 default, so `[b]偶像[/b]` came out exactly like
## `偶像` and - worse - the Japanese half of a Simplified Chinese sentence was visibly thinner
## than the Chinese half, because the two families' Regular cuts are not the same weight.
func test_every_cjk_layer_asks_for_the_weight_of_its_chain() -> void:
	var theme: Theme = _theme()
	if theme == null:
		return
	var items: Array[StringName] = [&"normal_font", &"bold_font"]
	for item: StringName in items:
		var expected: int = FontFallbackPlan.SYSTEM_WEIGHT
		if item == &"bold_font":
			expected = FontFallbackPlan.SYSTEM_BOLD_WEIGHT
		var chain: FontVariation = _rich_text_font(theme, item) as FontVariation
		assert_object(chain).is_not_null()
		if chain == null:
			continue
		for layer: Font in chain.fallbacks:
			var platform_layer: SystemFont = layer as SystemFont
			if platform_layer == null:
				continue
			assert_int(platform_layer.font_weight).override_failure_message(
				"RichTextLabel/%s asks %s for weight %d instead of %d; regenerate the theme"
					% [item, platform_layer.font_names, platform_layer.font_weight, expected]
			).is_equal(expected)


## A locale puts its own face first and keeps every other layer behind it, so the result is the
## same chain in a different order and no script can lose its family to the reorder.
func test_a_locale_leads_with_its_own_face_and_keeps_every_other() -> void:
	var expected: Dictionary = {
		"en": "ja", "ru": "ja", "vi": "ja", "ja": "ja", "ko": "ko",
		"zh_CN": "sc", "zh_SG": "sc", "zh_TW": "tc", "zh_HK": "tc",
	}
	for locale: String in expected.keys():
		var order: Array[StringName] = FontFallbackPlan.scripts_for_locale(locale)
		var leading: String = str(expected[locale])
		assert_int(order.size()).override_failure_message(
			"%s reorders to %d layers instead of %d"
				% [locale, order.size(), FontFallbackPlan.SYSTEM_SCRIPTS.size()]
		).is_equal(FontFallbackPlan.SYSTEM_SCRIPTS.size())
		assert_str(str(order[0])).override_failure_message(
			"%s does not lead with its own face" % locale
		).is_equal(leading)
		for script_id: StringName in FontFallbackPlan.SYSTEM_SCRIPTS:
			assert_bool(order.has(script_id)).override_failure_message(
				"%s dropped the %s layer" % [locale, script_id]
			).is_true()


## A copy of the chain leads with the locale's own face, and the chain it came from is left
## exactly as it was. That second half is the load-bearing one: `体` has to come out of the
## Chinese face in a Chinese preview *without* the font every other control in the window draws
## with being rewritten while the window is open.
func test_the_ordered_copy_leads_with_the_locale_and_leaves_the_original_alone() -> void:
	var theme: Theme = _theme()
	if theme == null:
		return
	var chain: FontVariation = _rich_text_font(theme, &"normal_font") as FontVariation
	assert_object(chain).is_not_null()
	if chain == null:
		return
	var chain_before: String = _chain_order(chain)
	var expected: Dictionary = {"zh_CN": "sc", "ja": "ja", "ko": "ko"}
	for locale: String in expected.keys():
		var copy: FontVariation = FontFallbackPlan.ordered(chain, locale)
		assert_object(copy).is_not_null()
		if copy == null:
			continue
		assert_bool(copy != chain).override_failure_message(
			"ordering the chain for %s handed back the shared chain" % locale
		).is_true()
		assert_int(copy.fallbacks.size()).is_equal(FontFallbackPlan.SYSTEM_SCRIPTS.size() + 1)
		assert_str(_chain_order(copy)).override_failure_message(
			"%s did not order the copy to its plan" % locale
		).is_equal(_planned_order(locale))
		var wanted: String = str(expected[locale])
		var wanted_layer: Font = _layer_for(copy, wanted)
		if wanted_layer == null or not wanted_layer.has_char(SHARED_HANZI):
			print("UiFontCoverageTest: SKIPPED %s - no installed family draws 体" % locale)
			continue
		assert_str(String(_drawer_of(copy, SHARED_HANZI))).override_failure_message(
			"%s draws a shared Hanzi out of the wrong face" % locale
		).is_equal(wanted)
	assert_str(_chain_order(chain)).override_failure_message(
		"ordering a copy rewrote the chain it came from"
	).is_equal(chain_before)


# The platform scripts the chain tries, in order, with the bundled symbol layer left out - it
# carries the star and the arrow, not a CJK script.
func _chain_order(chain: FontVariation) -> String:
	var order: PackedStringArray = PackedStringArray()
	for layer: Font in chain.fallbacks:
		var script_id: StringName = FontFallbackPlan.script_of(layer)
		if script_id != &"":
			order.append(String(script_id))
	return ",".join(order)


func _planned_order(locale: String) -> String:
	var order: PackedStringArray = PackedStringArray()
	for script_id: StringName in FontFallbackPlan.scripts_for_locale(locale):
		order.append(String(script_id))
	return ",".join(order)


func _layer_for(chain: FontVariation, script_id: String) -> Font:
	for layer: Font in chain.fallbacks:
		if String(FontFallbackPlan.script_of(layer)) == script_id:
			return layer
	return null


# The script whose face would draw `code` first, which is the order the engine consults the
# chain in.
func _drawer_of(chain: FontVariation, code: int) -> StringName:
	for layer: Font in chain.fallbacks:
		if layer.has_char(code):
			return FontFallbackPlan.script_of(layer)
	return &""
