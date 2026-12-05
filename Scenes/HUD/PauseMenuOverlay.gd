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
##
## The chrome is the HUD's, not its own: the panel is the same flat square box the options
## window, the pile viewer and the display-change confirmation draw (`DebugMenuPopup`'s
## background and accent border, `CORNER_RADIUS` 0), and every row is a
## `SettingsRowChrome.style_control()` control, so its hover and its focus ring are the ones a
## player already met on the options pages. Give Up and the card's Yes are set apart by the
## palette's own warning tone on their text rather than by a second button language - one
## destructive row is not a reason for round red pills no other surface in the game wears.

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
const HEADER_TEXT: String = "PAUSED"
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

## Geometry. The rows are one column the width of the panel, so a hand on the pointer down the
## stack never has to travel sideways. Each plate is sized by what is inside it - the card holds
## the same 56 px answers on the same rhythm, one column narrower - and both fold into the
## smallest logical screen the options window survives (720p at the 150% UI scale).
const PANEL_WIDTH: float = 320.0
## Narrower than the stack, so the question's two answers wrap their own copy into the portrait
## shape the stack has instead of leaving a band of empty plate under them.
const CONFIRM_WIDTH: float = 260.0
const PANEL_PADDING: int = 26
const ROW_SEPARATION: int = 12
const BUTTON_HEIGHT: float = 56.0
## Type sized to the plate: a 44 px gold title was too much for it and the HUD's own 14 px too
## little, so the menu takes the size a 320 px column reads at.
const TITLE_FONT_SIZE: int = 20
const BODY_FONT_SIZE: int = 15
const BUTTON_FONT_SIZE: int = 20
## Square corners (0 px): the menu, the options window, the pile viewer and the display-change
## confirmation are one flat surface.
const CORNER_RADIUS: int = 0
## Accent border width, shared with the options window and the debug palette.
const BORDER_WIDTH: int = 2
## The font items a row recolours when it is the destructive one.
const INK_STATES: Array[String] = [
	"color", "hover_color", "pressed_color", "hover_pressed_color", "focus_color", "disabled_color"
]

## Palette lifted from the debug palette, so the menu is provably the same chrome as every other
## HUD window. `DANGER_COLOR` is that palette's own warning tone - the red it already uses for a
## card that will overflow the hand.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const BODY_COLOR: Color = DebugMenuPopup.READOUT_COLOR
const DANGER_COLOR: Color = DebugMenuPopup.OVERFLOW_COLOR
## The stage behind the panel, matching the display-change confirmation and the consent gate:
## dark enough to read against, light enough that the board still shows through as context.
const DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.6)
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
var confirm_body_label: Label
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
	if confirm_body_label != null:
		confirm_body_label.text = TranslationLoader.translate_key(CONFIRM_BODY_KEY, CONFIRM_BODY_TEXT)
	if confirm_no_button != null:
		confirm_no_button.text = TranslationLoader.translate_key(CONFIRM_NO_KEY, CONFIRM_NO_TEXT)
	if confirm_yes_button != null:
		confirm_yes_button.text = TranslationLoader.translate_key(CONFIRM_YES_KEY, CONFIRM_YES_TEXT)
#endregion

#region Private Methods
func _build_ui() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.name = "Shade"
	shade.color = DIM_COLOR
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	_stack_view = _build_stack()
	add_child(_stack_view)
	_confirm_view = _build_confirm()
	add_child(_confirm_view)
	_confirm_view.visible = false


func _build_stack() -> Control:
	var centre: Control = _make_centre(STACK_NAME)
	var column: VBoxContainer = _add_frame(centre, PANEL_WIDTH)

	header_label = _make_title("PausedTitle", TranslationLoader.translate_key(HEADER_KEY, HEADER_TEXT))
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(header_label)

	resume_button = _add_row(column, "ResumeButton", RESUME_TEXT, false)
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	settings_button = _add_row(column, "PauseSettingsButton", SETTINGS_TEXT, false)
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	give_up_button = _add_row(column, "GiveUpButton", GIVE_UP_TEXT, true)
	give_up_button.pressed.connect(show_confirm)
	save_and_quit_button = _add_row(column, "SaveAndQuitButton", SAVE_QUIT_TEXT, false)
	save_and_quit_button.pressed.connect(func() -> void: save_and_quit_requested.emit())
	return centre


func _build_confirm() -> Control:
	var centre: Control = _make_centre(CONFIRM_NAME)
	var column: VBoxContainer = _add_frame(centre, CONFIRM_WIDTH)

	confirm_label = _make_title(
		"ConfirmTitle", TranslationLoader.translate_key(CONFIRM_TITLE_KEY, CONFIRM_TITLE_TEXT)
	)
	confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(confirm_label)

	var body: Label = Label.new()
	body.name = "ConfirmBody"
	body.text = TranslationLoader.translate_key(CONFIRM_BODY_KEY, CONFIRM_BODY_TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", BODY_FONT_SIZE)
	body.add_theme_color_override("font_color", BODY_COLOR)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)
	confirm_body_label = body

	var answers: VBoxContainer = VBoxContainer.new()
	answers.name = "Answers"
	answers.add_theme_constant_override("separation", ROW_SEPARATION)
	column.add_child(answers)
	confirm_no_button = _add_row(answers, "ConfirmNoButton", CONFIRM_NO_TEXT, false)
	confirm_no_button.pressed.connect(show_stack)
	confirm_yes_button = _add_row(answers, "ConfirmYesButton", CONFIRM_YES_TEXT, true)
	confirm_yes_button.pressed.connect(func() -> void: give_up_confirmed.emit())
	return centre


func _make_centre(node_name: String) -> Control:
	var centre: CenterContainer = CenterContainer.new()
	centre.name = node_name
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return centre


# The panel every HUD window wears: the debug palette's background and accent border, square
# corners, and one padding on every edge. The column it returns is where a view puts its rows, and
# the plate is sized by those rows - a fixed height would draw a band of empty plate under them.
func _add_frame(centre: Control, width: float) -> VBoxContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.name = "Card"
	frame.custom_minimum_size = Vector2(width, 0.0)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_theme_stylebox_override("panel", _frame_box())
	centre.add_child(frame)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	frame.add_child(column)
	return column


func _make_title(node_name: String, text: String) -> Label:
	var title: Label = Label.new()
	title.name = node_name
	title.text = text
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return title


# One row: the shared control chrome, so its hover and its focus ring are the ones the options
# pages already draw. `danger` recolours the text - and only the text - to the palette's warning
# tone; the box keeps the one button language the window has.
func _add_row(parent: BoxContainer, node_name: String, text: String, danger: bool) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	SettingsRowChrome.style_control(button)
	if danger:
		for state: String in INK_STATES:
			button.add_theme_color_override("font_" + state, DANGER_COLOR)
	parent.add_child(button)
	return button


func _frame_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(PANEL_PADDING)
	box.content_margin_right = float(PANEL_PADDING)
	box.content_margin_top = float(PANEL_PADDING)
	box.content_margin_bottom = float(PANEL_PADDING)
	return box


# The whole screen, via the anchor preset: assigning `size` on a control whose anchors span
# the viewport is what the engine warns about, and the preset already follows a resize.
func _sync_to_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
#endregion
