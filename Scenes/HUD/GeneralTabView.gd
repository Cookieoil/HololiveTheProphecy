class_name GeneralTabView
extends VBoxContainer
## The General page of the options window: the interface language and the sample words
## it draws, plus the Gameplay group that holds the Battle Speed gauge.
##
## View-only, like every other page here: it renders the LanguageSettings and
## GameplaySettings it is handed and asks for a change with a typed signal.
## Scenes/BattleScene/GeneralOptionBinding.gd owns both records and applies them, so Cancel
## can put the previous language and the previous pacing back. Every row and its chrome
## comes from Scenes/HUD/SettingsRowChrome.gd, so the selector is the same widget as the
## Graphics page's dropdowns and the speed gauge is the same lit-chip tone as the Hotkeys
## page's quick-cast chips.
##
## The page is two groups rather than one flat column, and each is stated separately
## (`set_language_visible`, `set_gameplay_visible`): the two halves ship behind their own
## staged flags, so a run can be in the language canary without the pacing experiment, and
## a group that is off has to take its heading band with it.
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
## The player picked a stop on the Battle Speed gauge. `speed` is one of
## GameplaySettings.SPEEDS.
signal battle_speed_changed(speed: float)
#endregion

#region Constants
## The tab title, and the node name the TabContainer shows as the tab label.
const TAB_TITLE: String = "General"
const LANGUAGE_SECTION: String = "Language"
const PREVIEW_SECTION: String = "Script Preview"
const GAMEPLAY_SECTION: String = "Gameplay"
const SPEED_CAPTION: String = "Battle Speed"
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
## The Battle Speed gauge's stops, exposed so a test can click one like a player would.
var speed_buttons: Array[Button] = []
#endregion

#region Private Variables
# True while `refresh()` is writing into the widgets: a programmatic selection must not
# echo back out as a player edit.
var _syncing: bool = false
var _selected_speed_index: int = -1
# The two groups of rows, each in its own container so a staged flag can take one out
# without leaving its heading band behind. The gap that separates them lives on the page
# rather than inside the group, because a group that is hidden must not open the page on
# the space it used to keep.
var _language_group: VBoxContainer
var _gameplay_group: VBoxContainer
var _gameplay_gap: Control
var _language_visible: bool = true
var _gameplay_visible: bool = true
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


## Pushes the gameplay record into its gauge without emitting any change signal. Every stop
## is written rather than only the chosen one, because the stops are a ButtonGroup and a
## silent set does not go through the group to unpaint the previous stop. The stop the record
## names is also remembered, because the group still reports `pressed` for the stop that is
## already lit and a click there must not be mistaken for an edit.
func refresh_gameplay(settings: GameplaySettings) -> void:
	_syncing = true
	var chosen: int = settings.speed_index()
	_selected_speed_index = chosen
	for index: int in range(speed_buttons.size()):
		speed_buttons[index].set_pressed_no_signal(index == chosen)
	_syncing = false


## Shows or hides the language half of the page. A staged flag that is off leaves the
## page's other group where it was, so the tab still opens on something a player can use.
func set_language_visible(shown: bool) -> void:
	_language_visible = shown
	_language_group.visible = shown
	_refresh_group_gap()


## Shows or hides the gameplay half of the page.
func set_gameplay_visible(shown: bool) -> void:
	_gameplay_visible = shown
	_gameplay_group.visible = shown
	_refresh_group_gap()
#endregion


#region Private Methods
func _build_layout() -> void:
	_language_group = _make_group(LANGUAGE_SECTION)
	SettingsRowChrome.add_section(_language_group, LANGUAGE_SECTION)
	_build_language_row()
	SettingsRowChrome.add_section(_language_group, PREVIEW_SECTION)
	_build_preview_block()
	_build_note()
	_build_gameplay_group()


func _make_group(title: String) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.name = title
	group.add_theme_constant_override("separation", HudOptionsChrome.PAGE_SEPARATION)
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(group)
	return group


# The gameplay group is added by hand rather than through SettingsRowChrome.add_section,
# because the gap above a group has to hang off the page: a gap inside the group would
# scroll away with it and leave the page's first heading against the tab strip.
func _build_gameplay_group() -> void:
	_gameplay_gap = HudOptionsChrome.make_gap()
	add_child(_gameplay_gap)
	_gameplay_group = _make_group(GAMEPLAY_SECTION)
	SettingsRowChrome.add_section(_gameplay_group, GAMEPLAY_SECTION)
	_build_speed_row()


func _build_speed_row() -> void:
	var shipped: String = GameplaySettings.label_for(GameplaySettings.DEFAULT_SPEED)
	var tip: String = (
		SPEED_CAPTION
		+ "\nHow fast the battle's own animations and the waits between them play. "
		+ shipped + " is the pace the battle shipped at; nothing about the turn, the rolls "
		+ "or the rules changes."
	)
	var row: HBoxContainer = SettingsRowChrome.add_row(_gameplay_group, SPEED_CAPTION, tip)
	var labels: Array[String] = []
	for speed: float in GameplaySettings.SPEEDS:
		labels.append(GameplaySettings.label_for(speed))
	speed_buttons = SettingsRowChrome.make_segment_bar(row, tip, labels, _on_speed_selected)


func _refresh_group_gap() -> void:
	_gameplay_gap.visible = _gameplay_visible and _language_visible


func _build_language_row() -> void:
	var tip: String = (
		"Language\nWhich language the interface would read in. The sample words below "
		+ "redraw in the chosen script."
	)
	var row: HBoxContainer = SettingsRowChrome.add_row(_language_group, "Language", tip)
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
	_language_group.add_child(panel)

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
	_language_group.add_child(preview_note)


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
	var project_theme: Theme = ThemeDB.get_project_theme()
	if project_theme == null:
		return
	var normal: Font = FontFallbackPlan.ordered(
		project_theme.get_font(&"normal_font", FontFallbackPlan.RICH_TEXT_TYPE) as FontVariation, locale
	)
	var bold: Font = FontFallbackPlan.ordered(
		project_theme.get_font(&"bold_font", FontFallbackPlan.RICH_TEXT_TYPE) as FontVariation, locale
	)
	if normal == null or bold == null:
		return
	preview_heading.add_theme_font_override(&"font", normal)
	preview_tags.add_theme_font_override(&"font", normal)
	preview_body.add_theme_font_override(&"normal_font", normal)
	preview_body.add_theme_font_override(&"bold_font", bold)


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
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


func _on_speed_selected(index: int) -> void:
	if _syncing or index == _selected_speed_index:
		return
	battle_speed_changed.emit(GameplaySettings.speed_at(index))
#endregion