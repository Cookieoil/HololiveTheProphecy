class_name GeneralTabView
extends VBoxContainer
## The General page of the options window: interface language and its sample words, plus
## the Gameplay group holding the Battle Speed gauge.
##
## View-only, like every page here: it renders the LanguageSettings and GameplaySettings it
## is handed and asks for a change with a typed signal.
## Scenes/BattleScene/GeneralOptionBinding.gd owns both records and applies them, so Cancel
## can put the previous language and pacing back. Rows come from SettingsRowChrome.gd, so
## the selector is the Graphics page's dropdown and the gauge the Hotkeys page's chip.
##
## Two separately-stated groups (`set_language_visible`, `set_gameplay_visible`) because
## the halves ship behind their own staged flags, and a group that is off takes its heading
## band with it. The preview block is the page's reason to exist: three samples at heading,
## caption and body size, the body carrying a `[b]` run plus a star and an arrow so the
## theme's bold and symbol fonts are exercised.

#region Signals
## The player picked a language. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
signal language_changed(locale: String)
## The player picked a stop on the Battle Speed gauge. `speed` is one of
## GameplaySettings.SPEEDS.
signal battle_speed_changed(speed: float)
## The player picked a Tooltip Delay stop. `delay` is one of TooltipSettings.DELAYS.
signal tooltip_delay_changed(delay: float)
## The Minimal Tooltips switch was flipped.
signal minimal_tooltips_toggled(enabled: bool)
#endregion

#region Constants
## The tab title, and the node name the TabContainer shows as the tab label.
const TAB_TITLE: String = "General"
const LANGUAGE_SECTION: String = "Language"
const PREVIEW_SECTION: String = "Script Preview"
const GAMEPLAY_SECTION: String = "Gameplay"
const SPEED_CAPTION: String = "Battle Speed"
const TOOLTIPS_SECTION: String = "Tooltips"
const TOOLTIP_DELAY_CAPTION: String = "Tooltip Delay"
const MINIMAL_CAPTION: String = "Minimal Tooltips"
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
## The Tooltip Delay gauge's stops, exposed so a test can click one like a player would.
var tooltip_delay_buttons: Array[Button] = []
## The Minimal Tooltips switch, exposed so a test can flip it like a player would.
var minimal_check: CheckBox
#endregion

#region Private Variables
# SYNC: refresh() writes widgets; a programmatic selection must not echo as an edit.
var _syncing: bool = false
var _selected_speed_index: int = -1
# LAYOUT: two groups, own containers so a staged flag hides its heading; gap on page.
var _language_group: VBoxContainer
var _gameplay_group: VBoxContainer
var _gameplay_gap: Control
var _language_visible: bool = true
var _gameplay_visible: bool = true
var _tooltip_group: VBoxContainer
var _tooltip_gap: Control
var _tooltip_visible: bool = true
var _selected_delay_index: int = -1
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


## Shows or hides the Tooltips group. A staged flag that is off leaves the page's other
## groups where they were.
func set_tooltips_visible(shown: bool) -> void:
	_tooltip_visible = shown
	_tooltip_group.visible = shown
	_refresh_group_gap()


## Pushes the tooltip record into its controls without emitting any change signal. Every stop
## is written rather than only the chosen one, because the stops are a ButtonGroup and a
## silent set does not go through the group to unpaint the previous stop.
func refresh_tooltips(settings: TooltipSettings) -> void:
	_syncing = true
	var chosen: int = settings.delay_index()
	_selected_delay_index = chosen
	for index: int in range(tooltip_delay_buttons.size()):
		tooltip_delay_buttons[index].set_pressed_no_signal(index == chosen)
	if minimal_check != null:
		minimal_check.set_pressed_no_signal(settings.minimal)
	_syncing = false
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
	_build_tooltip_group()


func _make_group(title: String) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.name = title
	group.add_theme_constant_override("separation", HudOptionsChrome.PAGE_SEPARATION)
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(group)
	return group


func _build_gameplay_group() -> void:
	_gameplay_gap = HudOptionsChrome.make_gap()
	add_child(_gameplay_gap)
	_gameplay_group = _make_group(GAMEPLAY_SECTION)
	SettingsRowChrome.add_section(_gameplay_group, GAMEPLAY_SECTION)
	_build_speed_row()


func _build_speed_row() -> void:
	var tip: String = SPEED_CAPTION + "\nAnimation speed only. Rules stay unchanged."
	var row: HBoxContainer = SettingsRowChrome.add_row(_gameplay_group, SPEED_CAPTION, tip)
	var labels: Array[String] = []
	for speed: float in GameplaySettings.SPEEDS:
		labels.append(GameplaySettings.label_for(speed))
	speed_buttons = SettingsRowChrome.make_segment_bar(row, tip, labels, _on_speed_selected)


func _build_tooltip_group() -> void:
	_tooltip_gap = HudOptionsChrome.make_gap()
	add_child(_tooltip_gap)
	_tooltip_group = _make_group(TOOLTIPS_SECTION)
	SettingsRowChrome.add_section(_tooltip_group, TOOLTIPS_SECTION)
	_build_tooltip_delay_row()
	_build_minimal_row()


func _build_tooltip_delay_row() -> void:
	var tip: String = TOOLTIP_DELAY_CAPTION + "\nHow long a hover rests before its hint opens."
	var row: HBoxContainer = SettingsRowChrome.add_row(_tooltip_group, TOOLTIP_DELAY_CAPTION, tip)
	var labels: Array[String] = []
	for delay: float in TooltipSettings.DELAYS:
		labels.append(TooltipSettings.label_for(delay))
	tooltip_delay_buttons = SettingsRowChrome.make_segment_bar(
		row, tip, labels, _on_tooltip_delay_selected
	)


func _build_minimal_row() -> void:
	var tip: String = MINIMAL_CAPTION + "\nKeep only hints that explain hidden state."
	var row: HBoxContainer = SettingsRowChrome.add_row(_tooltip_group, MINIMAL_CAPTION, tip)
	minimal_check = SettingsRowChrome.make_check(tip)
	minimal_check.size_flags_horizontal = Control.SIZE_SHRINK_END
	minimal_check.toggled.connect(_on_minimal_toggled)
	row.add_child(minimal_check)


func _refresh_group_gap() -> void:
	_gameplay_gap.visible = _gameplay_visible and _language_visible
	_tooltip_gap.visible = _tooltip_visible and (_gameplay_visible or _language_visible)


func _build_language_row() -> void:
	var tip: String = "Language\nInterface language. The preview below updates."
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


# FONT: local chain copy per script (CJK mixing; shared-chain reassign stalls engine).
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


func _on_tooltip_delay_selected(index: int) -> void:
	if _syncing or index == _selected_delay_index:
		return
	_selected_delay_index = index
	tooltip_delay_changed.emit(TooltipSettings.delay_at(index))


func _on_minimal_toggled(enabled: bool) -> void:
	if _syncing:
		return
	minimal_tooltips_toggled.emit(enabled)
#endregion
