class_name GeneralTabView
extends VBoxContainer
## The General page of the options window: the interface language and the sample words
## it draws.
##
## View-only, like every other page here: it renders the LanguageSettings it is handed
## and asks for a change with a typed signal. Scenes/BattleScene/GeneralOptionBinding.gd
## owns the record and applies it, so Cancel can put the previous language back. Every
## row and its chrome comes from Scenes/HUD/SettingsRowChrome.gd, so the selector is the
## same widget as the Graphics page's dropdowns.
##
## The preview block is the page's reason to exist: the game has no translations yet, so
## the fastest way to find out whether a face draws Vietnamese, Cyrillic or Korean is to
## put the words on screen and look. The three samples are drawn at heading, caption and
## body size, and the body carries a `[b]` run plus a star and an arrow, because those
## resolve through theme items (RichTextLabel/bold_font, the symbols face) that a page
## skipping them would otherwise never exercise.

#region Signals
## The player picked a language. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
signal language_changed(locale: String)
#endregion

#region Constants
## The tab title, and the node name the TabContainer shows as the tab label.
const TAB_TITLE: String = "General"
const LANGUAGE_SECTION: String = "Language"
const PREVIEW_SECTION: String = "Script Preview"
const PREVIEW_TITLE_SIZE: int = 14
const PREVIEW_TEXT_SIZE: int = 12
const PREVIEW_PADDING: int = 8
const PREVIEW_ROW_SEPARATION: int = 3
const PREVIEW_BORDER_WIDTH: int = 1
const PREVIEW_BG: Color = Color(0.07, 0.09, 0.12, 1.0)
const PREVIEW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER
const NOTE_COLOR: Color = Color(0.62, 0.67, 0.75, 0.9)
## What the block is for, said on the page: a player who reads Korean and finds English
## sample words has to know the selector is a preview, not a shipped translation.
const NOTE_TEXT: String = (
	"These are placeholder words, not a translation: they show how each script draws "
	+ "in the interface while the real copy is written."
)
#endregion

#region Public Variables
## The language selector, exposed so a test or the playtest runner opens the list with a
## real click instead of reaching into private state.
var language_dropdown: CanvasDropdown
## The three preview controls, exposed so a test can read the words back.
var preview_heading: Label
var preview_tags: Label
var preview_body: RichTextLabel
## The note under the preview block.
var preview_note: Label
#endregion

#region Private Variables
# True while `refresh()` is writing into the widgets: a programmatic selection must not
# echo back out as a player edit.
var _syncing: bool = false
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = TAB_TITLE
	add_theme_constant_override("separation", HudOptionsChrome.PAGE_SEPARATION)
	_build_layout()
#endregion

#region Public Methods
## Pushes a record into the controls without emitting any change signal.
func refresh(settings: LanguageSettings) -> void:
	_syncing = true
	language_dropdown.select(settings.index())
	_apply_preview(settings.locale)
	_syncing = false
#endregion


#region Private Methods
func _build_layout() -> void:
	SettingsRowChrome.add_section(self, LANGUAGE_SECTION)
	_build_language_row()
	SettingsRowChrome.add_section(self, PREVIEW_SECTION)
	_build_preview_block()
	_build_note()


func _build_language_row() -> void:
	var tip: String = (
		"Language\nWhich language the interface would read in. The sample words below "
		+ "redraw in the chosen script."
	)
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Language", tip)
	language_dropdown = SettingsRowChrome.make_dropdown(tip)
	for locale: String in LanguageSettings.ALL_LOCALES:
		language_dropdown.add_item(LanguageSettings.title_for(locale))
	language_dropdown.item_selected.connect(_on_language_selected)
	row.add_child(language_dropdown)


func _build_preview_block() -> void:
	var panel := PanelContainer.new()
	panel.name = "ScriptPreview"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _preview_box())
	add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", PREVIEW_ROW_SEPARATION)
	panel.add_child(column)

	preview_heading = _make_label(PREVIEW_TITLE_SIZE, SettingsRowChrome.SECTION_COLOR)
	column.add_child(preview_heading)
	preview_tags = _make_label(PREVIEW_TEXT_SIZE, SettingsRowChrome.CAPTION_COLOR)
	column.add_child(preview_tags)
	preview_body = _make_body()
	column.add_child(preview_body)


func _build_note() -> void:
	preview_note = _make_label(SettingsRowChrome.CAPTION_SIZE, NOTE_COLOR)
	preview_note.text = NOTE_TEXT
	add_child(preview_note)


func _apply_preview(locale: String) -> void:
	var sample: Dictionary = LanguageSettings.samples_for(locale)
	var native: String = _sample_text(sample, "name")
	var heading: String = _sample_text(sample, "heading")
	preview_heading.text = "%s · %s" % [native, heading]
	preview_tags.text = _sample_text(sample, "tags")
	preview_body.text = _sample_text(sample, "body")
	_apply_face(locale)


# The three preview controls take a copy of the theme's chain with this script's own face first.
# `体`, `言` and `直` are one codepoint each whose glyph differs per CJK script, so the chain the
# rest of the interface draws with mixes the Japanese and Chinese faces inside one sentence - and
# on Windows the two Regular cuts are different weights, which is what made half of it look
# blurred. The copy is local to this page on purpose: the game has no other CJK copy, and
# reassigning the fallbacks of the shared project chain stalls the engine at runtime.
func _apply_face(locale: String) -> void:
	var theme: Theme = ThemeDB.get_project_theme()
	if theme == null:
		return
	var normal: Font = FontFallbackPlan.ordered(
		theme.get_font(&"normal_font", FontFallbackPlan.RICH_TEXT_TYPE) as FontVariation, locale
	)
	var bold: Font = FontFallbackPlan.ordered(
		theme.get_font(&"bold_font", FontFallbackPlan.RICH_TEXT_TYPE) as FontVariation, locale
	)
	if normal == null or bold == null:
		return
	preview_heading.add_theme_font_override(&"font", normal)
	preview_tags.add_theme_font_override(&"font", normal)
	preview_body.add_theme_font_override(&"normal_font", normal)
	preview_body.add_theme_font_override(&"bold_font", bold)


func _make_label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


# The body is rich text because the bold run is the point: a `[b]` resolves through
# RichTextLabel/bold_font, and a theme that forgot that item draws the run at the
# normal weight without failing any other gate.
func _make_body() -> RichTextLabel:
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", PREVIEW_TEXT_SIZE)
	body.add_theme_font_size_override("bold_font_size", PREVIEW_TEXT_SIZE)
	body.add_theme_color_override("default_color", SettingsRowChrome.CAPTION_COLOR)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return body


func _preview_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PREVIEW_BG
	box.border_color = PREVIEW_BORDER
	box.set_border_width_all(PREVIEW_BORDER_WIDTH)
	box.set_corner_radius_all(0)
	box.content_margin_left = float(PREVIEW_PADDING)
	box.content_margin_right = float(PREVIEW_PADDING)
	box.content_margin_top = float(PREVIEW_PADDING)
	box.content_margin_bottom = float(PREVIEW_PADDING)
	return box


func _sample_text(sample: Dictionary, key: String) -> String:
	var raw: Variant = sample.get(key)
	if raw is String:
		var text: String = raw
		return text
	return ""
#endregion


#region Signal Handlers
func _on_language_selected(index: int) -> void:
	if _syncing:
		return
	language_changed.emit(LanguageSettings.locale_at(index))
#endregion
