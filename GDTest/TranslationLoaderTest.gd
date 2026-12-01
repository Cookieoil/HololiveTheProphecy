class_name TranslationLoaderTest
extends GdUnitTestSuite
## Locks the runtime translation loader: the `.po` parser, the registration with Godot's
## TranslationServer, the English fallback and the fuzzy skip.
##
## The failure this exists for is silent. A parser that mis-reads a multi-line `msgid`
## registers a translation under the wrong source text, so `tr()` finds nothing and the
## game quietly stays English; a `#, fuzzy` attributed to the wrong entry ships a stale
## translation as if it were current; and a catalog whose `locale` was never set is
## registered but matches nothing at all. None of those raise. So the parser is driven
## with hand-written catalogs, then read back through `TranslationServer` itself.

const SCRATCH_DIR: String = "user://_translation_loader_test"

const CATALOG: String = (
	"msgid \"\"\n"
	+ "msgstr \"\"\n"
	+ "\"Content-Type: text/plain; charset=UTF-8\\n\"\n"
	+ "\n"
	+ "#. Skill strength.\n"
	+ "msgctxt \"skill.striker_1.desc\"\n"
	+ "msgid \"\"\n"
	+ "\"Deal [Value] damage.\\n\"\n"
	+ "\"Draw a card.\"\n"
	+ "msgstr \"\"\n"
	+ "\"Infilge [Value] dégâts.\\n\"\n"
	+ "\"Pioche une carte.\"\n"
	+ "\n"
	+ "#, fuzzy\n"
	+ "#, c-format\n"
	+ "msgctxt \"skill.striker_2.desc\"\n"
	+ "msgid \"Heal 3.\"\n"
	+ "msgstr \"Soigne 3.\"\n"
	+ "\n"
	+ "msgctxt \"ui.options.title\"\n"
	+ "msgid \"SETTINGS\"\n"
	+ "msgstr \"RÉGLAGES\"\n"
	+ "\n"
	+ "#, fuzzy\n"
	+ "#| msgid \"Old source text.\"\n"
	+ "msgctxt \"skill.striker_3.desc\"\n"
	+ "msgid \"Break 4 Shield.\"\n"
	+ "msgstr \"Brise 4 boucliers.\"\n"
)

## A catalog saved by an editor that writes a byte-order mark, with no header block in front
## of it - so the mark sits directly on the first `msgctxt` the parser has to read.
const BOM_CATALOG: String = (
	TranslationLoader.BOM
	+ "msgctxt \"ui.options.title\"\n"
	+ "msgid \"SETTINGS\"\n"
	+ "msgstr \"RÉGLAGES\"\n"
)


func after_test() -> void:
	TranslationLoader.reset()
	TranslationServer.set_locale(LanguageSettings.DEFAULT_LOCALE)
	var path: String = ProjectSettings.globalize_path(SCRATCH_DIR)
	if DirAccess.dir_exists_absolute(path):
		DirAccess.remove_absolute(path.path_join("xx.po"))
		DirAccess.remove_absolute(path)


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH_DIR)


## A multi-line `msgid`/`msgstr` written as adjacent chunks reads back as one value, and
## the translation is reachable through `TranslationServer` once the locale is set.
func test_a_multiline_catalog_round_trips() -> void:
	_write(true)
	TranslationLoader.load_all(SCRATCH_DIR, PackedStringArray(["xx"]))
	TranslationServer.set_locale("xx")
	var source: String = "Deal [Value] damage.\nDraw a card."
	assert_str(TranslationLoader.translate_key("skill.striker_1.desc", source)).is_equal(
		"Infilge [Value] dégâts.\nPioche une carte."
	)


## Two identical English strings under different keys resolve to different translations,
## which is the whole reason the key is the gettext context rather than the source text.
func test_the_key_is_the_context() -> void:
	_write(true)
	TranslationLoader.load_all(SCRATCH_DIR, PackedStringArray(["xx"]))
	TranslationServer.set_locale("xx")
	assert_str(TranslationLoader.translate_key("ui.options.title", "SETTINGS")).is_equal("RÉGLAGES")


## An entry the merge marked `#, fuzzy` keeps its old text on disk but is not registered,
## so the game falls back to English instead of showing a translation nobody confirmed.
func test_a_fuzzy_entry_is_not_registered() -> void:
	_write(true)
	TranslationLoader.load_all(SCRATCH_DIR, PackedStringArray(["xx"]))
	TranslationServer.set_locale("xx")
	assert_str(TranslationLoader.translate_key("skill.striker_2.desc", "Heal 3.")).is_equal("Heal 3.")


## A `#, fuzzy` entry also carries a `#| msgid` line, which is what a re-merge writes to
## show the source it replaced. Only a `#,` line may set the flag: letting any other comment
## clear it is how a stale translation ends up in front of a player.
func test_a_fuzzy_entry_with_a_previous_msgid_is_not_registered() -> void:
	_write(true)
	TranslationLoader.load_all(SCRATCH_DIR, PackedStringArray(["xx"]))
	TranslationServer.set_locale("xx")
	assert_str(TranslationLoader.translate_key("skill.striker_3.desc", "Break 4 Shield.")).is_equal(
		"Break 4 Shield."
	)


## A byte-order mark is not whitespace to `strip_edges`, so a parser that does not drop it
## reads the first line as garbage and loses the entry that line belonged to.
func test_a_byte_order_mark_does_not_hide_the_first_entry() -> void:
	_write_text(BOM_CATALOG)
	TranslationLoader.load_all(SCRATCH_DIR, PackedStringArray(["xx"]))
	TranslationServer.set_locale("xx")
	assert_str(TranslationLoader.translate_key("ui.options.title", "SETTINGS")).is_equal("RÉGLAGES")


## A catalog with no translations registers nothing, so `load_all` reports that honestly
## rather than counting ten empty files as a successful load.
func test_an_untranslated_catalog_registers_nothing() -> void:
	_write(false)
	assert_int(TranslationLoader.load_all(SCRATCH_DIR, PackedStringArray(["xx"]))).is_equal(0)


## A directory that does not exist is not an error: a build without catalogs still runs,
## in English, instead of failing on a missing folder.
func test_a_missing_directory_is_not_an_error() -> void:
	assert_int(TranslationLoader.load_all("user://_no_such_directory", PackedStringArray(["xx"]))).is_equal(0)


## A key with no catalog behind it falls back to the English source, and an empty source
## stays empty rather than turning into a lookup of the empty string.
func test_an_unknown_key_falls_back_to_the_source() -> void:
	assert_str(TranslationLoader.translate_key("nothing.here", "Untranslated")).is_equal("Untranslated")
	assert_str(TranslationLoader.translate_key("nothing.here", "")).is_empty()


## The shipped catalogs are what the pipeline actually produces, so they must parse. The
## count is not pinned - strings are added every patch - but the key names are the
## contract the runtime resolves against, so those are.
func test_the_shipped_catalogs_parse() -> void:
	var text: String = FileAccess.get_file_as_string(
		TranslationLoader.DEFAULT_DIR.path_join("ja" + TranslationLoader.PO_EXTENSION)
	)
	assert_str(text).is_not_empty()
	var entries: Array[Dictionary] = TranslationLoader._parse(text)
	assert_int(entries.size()).is_greater(0)
	var keys: PackedStringArray = PackedStringArray()
	for entry: Dictionary in entries:
		keys.append(str(entry.get("msgctxt", "")))
	assert_bool(keys.has("skill.striker_1.desc")).is_true()
	assert_bool(keys.has("ui.options.tab.general")).is_true()


func _write(translated: bool) -> void:
	_write_text(CATALOG if translated else _untranslated())


func _write_text(text: String) -> void:
	var file: FileAccess = FileAccess.open(SCRATCH_DIR.path_join("xx.po"), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()


func _untranslated() -> String:
	return (
		"msgid \"\"\n"
		+ "msgstr \"\"\n"
		+ "\"Content-Type: text/plain; charset=UTF-8\\n\"\n"
		+ "\n"
		+ "msgctxt \"skill.striker_1.desc\"\n"
		+ "msgid \"Deal [Value] damage.\"\n"
		+ "msgstr \"\"\n"
	)
