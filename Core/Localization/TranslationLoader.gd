class_name TranslationLoader
extends RefCounted
## Registers the catalogs in `Data/Localization/` with Godot's `TranslationServer`.
##
## The catalogs are GNU gettext `.po` files: the format Weblate and Crowdin both speak,
## so a translator works in a browser and never opens this repository. They are read here
## with `FileAccess`, exactly as `Core/DataLoader.gd` reads the game data, because Godot
## 4 does not import `.po` on its own - a `load()` would hand back nothing.
##
## Pure on purpose, like the rest of `Core/`: no nodes, so the parser, the registration
## and the fallback are all unit-testable headlessly. Nothing here is gated on a feature
## flag - loading a catalog is inert until something asks for a key, and a catalog whose
## translations are empty (every locale, until translators fill it in) registers nothing.
## `Scenes/BattleScene/GeneralOptionBinding.gd` is the one caller that runs on a language
## change, so the feature flag that bounds the General page bounds this too.

#region Constants
const DEFAULT_DIR: String = "res://Data/Localization"
const PO_EXTENSION: String = ".po"
## The three gettext keywords an entry is built from, in the order a reader may meet them.
const KEYWORDS: Array[String] = ["msgctxt", "msgid", "msgstr"]
## A byte-order mark a Windows editor may leave in front of the file. `strip_edges()` does
## not treat it as whitespace, so left in place it makes the first line unreadable.
const BOM: String = "\uFEFF"
## The escapes a `.po` file may carry. A backslash that is not one of these is passed
## through rather than swallowing the character after it.
const ESCAPES: Dictionary = {"n": "\n", "t": "\t", "r": "\r", "\"": "\"", "\\": "\\"}
#endregion

#region Private Variables
static var _directory: String = ""
static var _catalog_count: int = 0
#endregion

#region Public Methods
## Registers every catalog for `locales` (or the shipped list) under `dir_path`.
##
## Returns how many catalogs carried at least one translation, so a caller can tell
## "loaded nothing" from "loaded ten empty files" without parsing a `.po` itself.
static func load_all(
	dir_path: String = DEFAULT_DIR, locales: PackedStringArray = PackedStringArray()
) -> int:
	if _directory == dir_path and locales.is_empty():
		return _catalog_count
	var wanted: PackedStringArray = locales
	if wanted.is_empty():
		wanted = PackedStringArray(LanguageSettings.ALL_LOCALES)
	var loaded: int = 0
	for locale: String in wanted:
		var translation: Translation = _load_catalog(dir_path.path_join(locale + PO_EXTENSION), locale)
		if translation == null or translation.get_message_count() == 0:
			continue
		TranslationServer.add_translation(translation)
		loaded += 1
	_directory = dir_path
	_catalog_count = loaded
	return loaded


## The translation of `source` under `key`, or `source` when there is none.
##
## `key` is the catalog's `msgctxt`, which is what lets two identical English strings
## translate to different words; `source` is the `msgid`, so a key with no translation
## falls back to the English the game already draws.
static func translate_key(key: String, source: String) -> String:
	if source.is_empty():
		return source
	var translated: String = TranslationServer.translate(source, key)
	if translated.is_empty():
		return source
	return translated


## Forgets the catalog set, so the next `load_all` re-reads it. For tests and tooling.
static func reset() -> void:
	_directory = ""
	_catalog_count = 0
#endregion

#region Private Methods
static func _load_catalog(path: String, locale: String) -> Translation:
	if not FileAccess.file_exists(path):
		return null
	var text: String = FileAccess.get_file_as_string(path)
	if text.strip_edges().is_empty():
		return null
	var translation: Translation = _to_translation(_parse(text))
	translation.locale = locale
	return translation


static func _to_translation(entries: Array[Dictionary]) -> Translation:
	var translation: Translation = Translation.new()
	for entry: Dictionary in entries:
		var target: String = str(entry.get("msgstr", ""))
		if target.is_empty() or _as_bool(entry.get("fuzzy")):
			continue
		var source: StringName = StringName(str(entry.get("msgid", "")))
		translation.add_message(source, StringName(target), StringName(str(entry.get("msgctxt", ""))))
	return translation


# A JSON-free parser still deals in Variants, so every read is narrowed here rather than
# cast at the call site: `bool(variant)` is an unsafe call the project treats as an error.
static func _as_bool(raw: Variant) -> bool:
	if raw is bool:
		var value: bool = raw
		return value
	return false


# One entry per `msgctxt`/`msgid`/`msgstr` group. A comment line closes whatever is being
# assembled, so a `#, fuzzy` written above an entry belongs to that entry and not to the
# one before it - the mistake that would ship a stale translation as if it were current.
# Only a `#,` line may *set* the flag, though: `#|` carries the previous msgid a re-merge
# leaves behind and every tool writes it directly under `#, fuzzy`, so clearing the flag on
# any other comment would drop the one signal that says the text is unconfirmed.
static func _parse(text: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var current: Dictionary = {}
	var field: String = ""
	var pending_fuzzy: bool = false
	var after_msgstr: bool = false
	for raw: String in text.trim_prefix(BOM).split("\n", true):
		var line: String = raw.strip_edges()
		if line.begins_with("#"):
			if not current.is_empty():
				_append(entries, current)
				current = {}
			if line.begins_with("#,"):
				pending_fuzzy = pending_fuzzy or line.contains("fuzzy")
			field = ""
			after_msgstr = false
			continue
		if line.begins_with("\""):
			if not current.is_empty() and not field.is_empty():
				current[field] = str(current[field]) + _unescape(_unquote(line))
			continue
		var name: String = _keyword(line)
		if name.is_empty():
			continue
		if not current.is_empty() and (name == "msgctxt" or (name == "msgid" and after_msgstr)):
			_append(entries, current)
			current = {}
		if current.is_empty():
			current = {"msgid": "", "msgstr": "", "msgctxt": "", "fuzzy": pending_fuzzy}
			pending_fuzzy = false
		current[name] = _unescape(_unquote(line.substr(name.length())))
		field = name
		after_msgstr = name == "msgstr"
	_append(entries, current)
	return entries


static func _keyword(line: String) -> String:
	for name: String in KEYWORDS:
		if line.begins_with(name + " "):
			return name
	return ""


static func _append(entries: Array[Dictionary], entry: Dictionary) -> void:
	if entry.is_empty():
		return
	if str(entry.get("msgid", "")).is_empty() and str(entry.get("msgctxt", "")).is_empty():
		return
	entries.append(entry)


static func _unquote(text: String) -> String:
	return text.strip_edges().trim_prefix("\"").trim_suffix("\"")


static func _unescape(text: String) -> String:
	var out: String = ""
	var index: int = 0
	while index < text.length():
		var character: String = text[index]
		if character != "\\" or index + 1 >= text.length():
			out += character
			index += 1
			continue
		var next_character: String = text[index + 1]
		out += str(ESCAPES.get(next_character, next_character))
		index += 2
	return out
#endregion
