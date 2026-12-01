class_name LanguageSettingsTest
extends GdUnitTestSuite
## Locks the language record: the ten shipped locales, the sample copy the General page
## previews, and the fallback a corrupt file gets.
##
## The failure this exists for is quiet. A locale whose sample lost a character draws a
## missing-glyph box that no gate reads as an error, and a record that accepted an unknown
## locale would leave the selector pointing at a row that does not exist. So the list is
## checked by name, every sample is asked of the theme's own font chain, and an unreadable
## file is checked to land back on the shipped language.

const THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"
const STORAGE_PATH: String = "user://_language_settings_test.json"
## The scripts the sample copy has to draw that a machine may have no family for: the
## platform owns those, so a missing one is reported rather than failed.
const LOCALE_SCRIPTS: Dictionary = {"ja": &"ja", "ko": &"ko", "zh_CN": &"sc"}


func after_test() -> void:
	if FileAccess.file_exists(STORAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORAGE_PATH))


## The ten languages the window offers, in the order it lists them: five Latin (with their
## own diacritics), Russian, two CJK and Vietnamese.
func test_the_selector_offers_the_ten_shipped_languages() -> void:
	assert_array(LanguageSettings.ALL_LOCALES).contains_exactly([
		"en", "zh_CN", "ru", "es", "pt", "de", "fr", "ja", "ko", "vi",
	])
	for locale: String in LanguageSettings.ALL_LOCALES:
		assert_str(LanguageSettings.title_for(locale)).override_failure_message(
			"%s has no name in the selector" % locale
		).is_not_empty()


## Every locale carries its own sample copy - a name, a title, a row of labels and a
## sentence - and the sentence keeps a `[b]` run, because the bold font is one of the
## theme items a preview exists to exercise.
func test_every_locale_carries_preview_copy() -> void:
	for locale: String in LanguageSettings.ALL_LOCALES:
		var sample: Dictionary = LanguageSettings.samples_for(locale)
		for key: String in ["name", "heading", "tags", "body"]:
			var raw: Variant = sample.get(key)
			assert_bool(raw is String).override_failure_message(
				"%s has no '%s' sample" % [locale, key]
			).is_true()
			if not raw is String:
				continue
			var text: String = raw
			assert_str(text).override_failure_message(
				"%s's '%s' sample is empty" % [locale, key]
			).is_not_empty()
		var body: String = sample.get("body", "")
		assert_bool(body.contains("[b]")).override_failure_message(
			"%s's sentence lost its bold run, so the bold font is never drawn" % locale
		).is_true()


## The sample copy of every locale is drawn by the project theme's own chain. A bundled
## script must be covered outright; a CJK one is reported when the machine ships no family
## for it, because the repository cannot install a font the platform does not have.
func test_every_sample_is_drawable_by_the_project_theme() -> void:
	var theme: Theme = load(THEME_PATH) as Theme
	assert_object(theme).is_not_null()
	if theme == null:
		return
	var chain: Font = theme.get_font(&"normal_font", FontFallbackPlan.RICH_TEXT_TYPE)
	assert_object(chain).is_not_null()
	if chain == null:
		return
	for locale: String in LanguageSettings.ALL_LOCALES:
		var missing: PackedStringArray = _missing(chain, _sample_text(locale))
		if missing.is_empty():
			continue
		if not FontFallbackPlan.SYSTEM_SCRIPTS.has(_script_for(locale)):
			assert_array(missing).override_failure_message(
				"%s draws %s as missing glyphs" % [locale, "".join(missing)]
			).is_empty()
			continue
		print("LanguageSettingsTest: SKIPPED %s - no installed family for it (missing %s)"
			% [locale, "".join(missing)])


## A locale the file names but this build does not know reads as the shipped one, so a
## hand-edited or future-locale file cannot leave the selector on an empty row.
func test_an_unknown_locale_falls_back_to_the_shipped_one() -> void:
	var record: LanguageSettings = LanguageSettings.new(STORAGE_PATH)
	record.set_locale("xx_YY")
	assert_str(record.locale).is_equal(LanguageSettings.DEFAULT_LOCALE)
	assert_int(record.index()).is_equal(0)
	record.apply_dict({"locale": "klingon"})
	assert_str(record.locale).is_equal(LanguageSettings.DEFAULT_LOCALE)


## Apply writes the choice and the next launch reads it back; a corrupt file leaves the
## shipped language in place instead of taking the record down with it.
func test_the_choice_round_trips_through_its_file() -> void:
	var record: LanguageSettings = LanguageSettings.new(STORAGE_PATH)
	record.set_locale("vi")
	assert_bool(record.save_to_path()).is_true()

	var reloaded: LanguageSettings = LanguageSettings.new(STORAGE_PATH)
	reloaded.load_from_path()
	assert_str(reloaded.locale).is_equal("vi")
	assert_int(reloaded.index()).is_equal(LanguageSettings.ALL_LOCALES.find("vi"))

	var file: FileAccess = FileAccess.open(STORAGE_PATH, FileAccess.WRITE)
	assert_object(file).is_not_null()
	if file == null:
		return
	file.store_string("[1, 2, 3]")
	file.close()
	var corrupt: LanguageSettings = LanguageSettings.new(STORAGE_PATH)
	corrupt.set_locale("ja")
	corrupt.load_from_path()
	assert_str(corrupt.locale).is_equal("ja")
	corrupt.apply_dict({"locale": 42})
	assert_str(corrupt.locale).is_equal(LanguageSettings.DEFAULT_LOCALE)


func _script_for(locale: String) -> StringName:
	var raw: Variant = LOCALE_SCRIPTS.get(locale)
	if raw is StringName:
		var script_id: StringName = raw
		return script_id
	return &"latin_vi"


func _sample_text(locale: String) -> String:
	var sample: Dictionary = LanguageSettings.samples_for(locale)
	var parts: PackedStringArray = PackedStringArray()
	for key: String in ["name", "heading", "tags", "body"]:
		var raw: Variant = sample.get(key)
		if raw is String:
			var text: String = raw
			parts.append(text)
	return "".join(parts)


func _missing(font: Font, text: String) -> PackedStringArray:
	var missing: PackedStringArray = PackedStringArray()
	for index: int in range(text.length()):
		var code: int = text.unicode_at(index)
		if font.has_char(code):
			continue
		var glyph: String = text.substr(index, 1)
		missing.append(glyph)
	return missing
