class_name PauseMenuOverlay
extends Control
## The pause menu: the short stack of actions a player reaches by pressing Escape or the top
## bar's Settings icon.
##
## Built in code for the same reason the resume offer and the consent gate are - the battle
## scene carries no extra nodes to keep in sync. It owns the **surface** only: which view is
## up and which row was pressed. `Scenes/BattleScene/PauseMenuBinding.gd` decides what each
## answer means, and `Managers/GameManager.gd` is the thing that ends the run.
##
## Two views share one overlay: the action stack, and the "Are you sure?" card the Give Up row
## raises. Everything a modal has to do lives here - a full-screen shade that stops the pointer
## reaching the board behind it, focus on the first row, and a `back()` step for Escape - so a
## caller never has to know which of the two is showing.

#region Signals
## Resume was pressed: the battle behind the menu carries on.
signal resume_requested
## Settings was pressed: the caller opens the options window over this one.
signal settings_requested
## The Give Up card's Yes was pressed.
signal give_up_confirmed
## Save and Quit was pressed.
signal save_and_quit_requested
#endregion

#region Constants
## Locale keys and their English sources (`Data/Localization/ui_strings.json`). A key with no
## translation draws the source, so an untranslated build reads exactly as it shipped.
const HEADER_KEY: String = "ui.pause.title"
const HEADER_TEXT: String = "Paused"
const RESUME_KEY: String = "ui.pause.resume"
const RESUME_TEXT: String = "Resume"
const SETTINGS_KEY: String = "ui.pause.settings"
const SETTINGS_TEXT: String = "Settings"
const GIVE_UP_KEY: String = "ui.pause.give_up"
const GIVE_UP_TEXT: String = "Give Up"
const SAVE_QUIT_KEY: String = "ui.pause.save_and_quit"
const SAVE_QUIT_TEXT: String = "Save and Quit"
const CONFIRM_TITLE_KEY: String = "ui.pause.confirm.title"
const CONFIRM_TITLE_TEXT: String = "Are you sure?"
const CONFIRM_BODY_KEY: String = "ui.pause.confirm.body"
const CONFIRM_BODY_TEXT: String = "Abandoning the game will result in a loss."
const CONFIRM_NO_KEY: String = "ui.pause.confirm.no"
const CONFIRM_NO_TEXT: String = "No"
const CONFIRM_YES_KEY: String = "ui.pause.confirm.yes"
const CONFIRM_YES_TEXT: String = "Yes"

const OVERLAY_NAME: String = "PauseMenuOverlay"
const STACK_NAME: String = "PauseMenuStack"
const CONFIRM_NAME: String = "PauseMenuConfirm"

## Geometry. The rows are one wide column, so a hand on the pointer down the stack never has
## to travel sideways, and the card is narrower than the column is: it is an answer, not a menu.
const BUTTON_SIZE: Vector2 = Vector2(330.0, 52.0)
const CONFIRM_SIZE: Vector2 = Vector2(460.0, 0.0)
const HEADER_FONT_SIZE: int = 44
const BUTTON_FONT_SIZE: int = 22
const CONFIRM_BODY_FONT_SIZE: int = 18
const ROW_SEPARATION: int = 10
const HEADER_GAP: int = 26
const BUTTON_CORNER_RADIUS: int = 6
const BUTTON_BORDER_WIDTH: int = 2
const BUTTON_PAD_H: float = 16.0
const BUTTON_PAD_V: float = 8.0
const CARD_PADDING: int = 22

## Palette: a black scrim over the board, the gold the result cutscene's banner wears for the
## title, and three row tones - the neutral one every safe action wears, the crimson Give Up,
## and the green Yes the confirmation card answers with.
const SHADE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.78)
const TITLE_COLOR: Color = Color(0.96, 0.80, 0.35)
const BODY_COLOR: Color = Color(0.86, 0.89, 0.94)
const ROW_BG: Color = Color(0.20, 0.47, 0.52)
const ROW_HOVER: Color = Color(0.27, 0.60, 0.66)
const ROW_PRESSED: Color = Color(0.15, 0.37, 0.42)
const ROW_BORDER: Color = Color(0.72, 0.90, 0.94, 0.55)
const DANGER_BG: Color = Color(0.58, 0.27, 0.27)
const DANGER_HOVER: Color = Color(0.70, 0.34, 0.34)
const DANGER_PRESSED: Color = Color(0.44, 0.19, 0.19)
const DANGER_BORDER: Color = Color(0.96, 0.76, 0.72, 0.55)
## The card's "Yes": the one answer that ends the run is the only green in the game's chrome,
## so a player reads "this commits" from the colour before the word.
const CONFIRM_YES_BG: Color = Color(0.22, 0.50, 0.21)
const CONFIRM_YES_HOVER: Color = Color(0.29, 0.62, 0.27)
const CONFIRM_YES_PRESSED: Color = Color(0.16, 0.38, 0.16)
const CONFIRM_YES_BORDER: Color = Color(0.78, 0.95, 0.74, 0.55)
const CONFIRM_BG: Color = Color(0.13, 0.20, 0.26, 0.98)
const CONFIRM_BORDER: Color = Color(0.45, 0.60, 0.72, 0.85)
#endregion

#region Public Variables
## Exposed so a test or the playtest driver presses the same rows a player sees.
var resume_button: Button
var settings_button: Button
var give_up_button: Button
var save_and_quit_button: Button
var confirm_no_button: Button
var confirm_yes_button: Button
var header_label: Label
var confirm_label: Label
#endregion

#region Private Variables
var _stack_view: Control
var _confirm_view: Control
var _confirm_shown: bool = false
#endregion

#region Lifecycle Methods
func _ready() -> void:
	name = OVERLAY_NAME
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_sync_to_viewport):
		viewport.size_changed.connect(_sync_to_viewport)
	_sync_to_viewport()
	visible = false
#endregion

#region Public Methods
## Shows the action stack, with the keyboard on Resume. Safe to call while already open: the
## stack is the view an open menu returns to.
func open() -> void:
	show_stack()
	refresh_text()
	_sync_to_viewport()
	visible = true
	if resume_button != null:
		resume_button.grab_focus()


## Hides the menu.
func close() -> void:
	visible = false


## True while the menu is on screen, in either view.
func is_open() -> bool:
	return visible


## True while the "Are you sure?" card is the view on screen, rather than the action stack.
func is_confirm_shown() -> bool:
	return _confirm_shown


## Returns to the action stack. The card's own "No" and the player's Escape both land here.
func show_stack() -> void:
	_confirm_shown = false
	if _stack_view != null:
		_stack_view.visible = true
	if _confirm_view != null:
		_confirm_view.visible = false
	if visible and resume_button != null:
		resume_button.grab_focus()


## Raises the Give Up card, with the keyboard on No - the answer that changes nothing is the
## one a stray press should land on.
func show_confirm() -> void:
	_confirm_shown = true
	if _stack_view != null:
		_stack_view.visible = false
	if _confirm_view != null:
		_confirm_view.visible = true
	if confirm_no_button != null:
		confirm_no_button.grab_focus()


## One Escape press: the card steps back to the stack, and the stack closes the menu. The
## caller never has to know which view was up.
func back() -> void:
	if _confirm_shown:
		show_stack()
		return
	close()


## Re-reads every string through the translation loader. Called on `open()` so a language
## change lands on the next pause rather than needing a restart.
func refresh_text() -> void:
	if header_label != null:
		header_label.text = TranslationLoader.translate_key(HEADER_KEY, HEADER_TEXT)
	if resume_button != null:
		resume_button.text = TranslationLoader.translate_key(RESUME_KEY, RESUME_TEXT)
	if settings_button != null:
		settings_button.text = TranslationLoader.translate_key(SETTINGS_KEY, SETTINGS_TEXT)
	if give_up_button != null:
		give_up_button.text = TranslationLoader.translate_key(GIVE_UP_KEY, GIVE_UP_TEXT)
	if save_and_quit_button != null:
		save_and_quit_button.text = TranslationLoader.translate_key(SAVE_QUIT_KEY, SAVE_QUIT_TEXT)
	if confirm_label != null:
		confirm_label.text = TranslationLoader.translate_key(CONFIRM_TITLE_KEY, CONFIRM_TITLE_TEXT)
	if confirm_no_button != null:
		confirm_no_button.text = TranslationLoader.translate_key(CONFIRM_NO_KEY, CONFIRM_NO_TEXT)
	if confirm_yes_button != null:
		confirm_yes_button.text = TranslationLoader.translate_key(CONFIRM_YES_KEY, CONFIRM_YES_TEXT)
#endregion

#region Private Methods
func _build_ui() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.name = "Shade"
	shade.color = SHADE_COLOR
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	_stack_view = _build_stack()
	add_child(_stack_view)
	_confirm_view = _build_confirm()
	add_child(_confirm_view)
	_confirm_view.visible = false


func _build_stack() -> Control:
	var centre: CenterContainer = CenterContainer.new()
	centre.name = STACK_NAME
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	centre.add_child(column)

	header_label = Label.new()
	header_label.name = "PausedTitle"
	header_label.text = TranslationLoader.translate_key(HEADER_KEY, HEADER_TEXT)
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_label.add_theme_font_size_override("font_size", HEADER_FONT_SIZE)
	header_label.add_theme_color_override("font_color", TITLE_COLOR)
	header_label.custom_minimum_size = Vector2(BUTTON_SIZE.x, 0.0)
	column.add_child(header_label)

	var gap: Control = Control.new()
	gap.name = "HeaderGap"
	gap.custom_minimum_size = Vector2(0.0, float(HEADER_GAP))
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)

	resume_button = _add_row(column, "ResumeButton", ROW_BG)
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	settings_button = _add_row(column, "PauseSettingsButton", ROW_BG)
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	give_up_button = _add_row(column, "GiveUpButton", DANGER_BG)
	give_up_button.pressed.connect(show_confirm)
	save_and_quit_button = _add_row(column, "SaveAndQuitButton", ROW_BG)
	save_and_quit_button.pressed.connect(func() -> void: save_and_quit_requested.emit())
	return centre


func _build_confirm() -> Control:
	var centre: CenterContainer = CenterContainer.new()
	centre.name = CONFIRM_NAME
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame: PanelContainer = PanelContainer.new()
	frame.name = "ConfirmCard"
	frame.custom_minimum_size = CONFIRM_SIZE
	var frame_style: StyleBoxFlat = _row_box(CONFIRM_BG, CONFIRM_BORDER)
	frame_style.set_corner_radius_all(BUTTON_CORNER_RADIUS * 2)
	frame_style.set_content_margin_all(float(CARD_PADDING))
	frame.add_theme_stylebox_override("panel", frame_style)
	centre.add_child(frame)

	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", HEADER_GAP)
	frame.add_child(column)

	confirm_label = Label.new()
	confirm_label.name = "ConfirmTitle"
	confirm_label.text = TranslationLoader.translate_key(CONFIRM_TITLE_KEY, CONFIRM_TITLE_TEXT)
	confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_label.add_theme_font_size_override("font_size", HEADER_FONT_SIZE)
	confirm_label.add_theme_color_override("font_color", TITLE_COLOR)
	column.add_child(confirm_label)

	var body: Label = Label.new()
	body.name = "ConfirmBody"
	body.text = TranslationLoader.translate_key(CONFIRM_BODY_KEY, CONFIRM_BODY_TEXT)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", CONFIRM_BODY_FONT_SIZE)
	body.add_theme_color_override("font_color", BODY_COLOR)
	column.add_child(body)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", ROW_SEPARATION * 3)
	column.add_child(row)
	confirm_no_button = _add_row(row, "ConfirmNoButton", DANGER_BG)
	confirm_no_button.pressed.connect(show_stack)
	confirm_yes_button = _add_row(row, "ConfirmYesButton", CONFIRM_YES_BG)
	confirm_yes_button.pressed.connect(func() -> void: give_up_confirmed.emit())
	return centre


func _add_row(parent: BoxContainer, node_name: String, fill: Color) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.custom_minimum_size = BUTTON_SIZE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	_apply_row_chrome(button, fill)
	parent.add_child(button)
	return button


# Every state a row draws goes through one box builder, so a hover cannot change the row's
# height or shift the stack under the pointer.
func _apply_row_chrome(button: Button, fill: Color) -> void:
	var tones: Array[Color] = _row_tones(fill)
	button.add_theme_stylebox_override("normal", _row_box(fill, tones[2]))
	button.add_theme_stylebox_override("hover", _row_box(tones[0], tones[2]))
	button.add_theme_stylebox_override("pressed", _row_box(tones[1], tones[2]))
	button.add_theme_stylebox_override("focus", _row_box(tones[0], Color.WHITE))


# The hover, pressed and border tones that belong to a row's fill.
func _row_tones(fill: Color) -> Array[Color]:
	if fill == DANGER_BG:
		return [DANGER_HOVER, DANGER_PRESSED, DANGER_BORDER]
	if fill == CONFIRM_YES_BG:
		return [CONFIRM_YES_HOVER, CONFIRM_YES_PRESSED, CONFIRM_YES_BORDER]
	return [ROW_HOVER, ROW_PRESSED, ROW_BORDER]


func _row_box(fill: Color, border: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(BUTTON_BORDER_WIDTH)
	box.set_corner_radius_all(BUTTON_CORNER_RADIUS)
	box.content_margin_left = BUTTON_PAD_H
	box.content_margin_right = BUTTON_PAD_H
	box.content_margin_top = BUTTON_PAD_V
	box.content_margin_bottom = BUTTON_PAD_V
	return box


# The whole screen, via the anchor preset: assigning `size` on a control whose anchors span
# the viewport is what the engine warns about, and the preset already follows a resize.
func _sync_to_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
#endregion
