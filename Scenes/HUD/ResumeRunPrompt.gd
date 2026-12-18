class_name ResumeRunPrompt
extends Control
## The launch-time offer to continue the run the player was in.
##
## Built in code, for the same reason the consent gate and the tester palette are: the battle
## scene carries no extra nodes to keep in sync. It blocks input while it is open, and until the
## player picks one of its two buttons the battle has not started at all - which is what makes
## "New Run" able to discard the stored run instead of writing over it mid-turn.
##
## Two real `Button`s rather than keyboard shortcuts, because the offer appears before any
## hotkeys exist: it is the one surface in the game with no key that reaches it.

#region Signals
## The player answered. True keeps the stored run, false starts a fresh one.
signal decided(resume: bool)
#endregion

#region Constants
## Locale keys and their English sources (`Data/Localization/ui_strings.json`). A key with no
## translation draws the source, so an untranslated build reads exactly as it shipped.
const HEADER_KEY: String = "ui.resume_run.title"
const HEADER_TEXT: String = "Continue Run"
const HINT_KEY: String = "ui.resume_run.hint"
const HINT_TEXT: String = "Pick up where you left off, or start a fresh run."
const RESUME_KEY: String = "ui.resume_run.resume"
const RESUME_TEXT: String = "Resume"
const NEW_RUN_KEY: String = "ui.resume_run.new_run"
const NEW_RUN_TEXT: String = "New Run"
const PANEL_WIDTH: float = 620.0
const HEADER_FONT_SIZE: int = 28
const BODY_FONT_SIZE: int = 18
const BUTTON_FONT_SIZE: int = 20
const BUTTON_SIZE: Vector2 = Vector2(200.0, 54.0)
const DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.62)
const FRAME_BG: Color = Color(0.06, 0.07, 0.10, 1.0)
const FRAME_BORDER_COLOR: Color = Color(0.24, 0.48, 0.74, 1.0)
const HEADER_COLOR: Color = Color(0.96, 0.97, 1.0, 1.0)
const BODY_COLOR: Color = Color(0.80, 0.84, 0.90, 1.0)
const WARNING_COLOR: Color = Color(0.95, 0.76, 0.38, 1.0)
## How long the offer takes to arrive. It is the first board a returning player sees, so it
## fades in rather than replacing whatever was on screen before it.
const OPEN_FADE_TIME: float = 0.25
#endregion

#region Public Variables
## What the player chose. Read by the caller after `decided` fires, so no caller has to take the
## signal's argument as an untyped value.
var chose_resume: bool = false
## Exposed so a test (or the playtest driver) can press the same two buttons a player sees.
var resume_button: Button
var new_run_button: Button
var header_label: Label
var body_label: Label
var hint_label: Label
var warning_label: Label
#endregion

#region Private Variables
var _fade_tween: Tween
#endregion

#region Lifecycle Methods
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_sync_to_viewport):
		viewport.size_changed.connect(_sync_to_viewport)
	_sync_to_viewport()
	visible = false
#endregion

#region Public Methods
## Shows the offer. `detail` names the run, `warning` carries a note about the data it was saved
## under (empty when the numbers have not moved).
func open(detail: String, warning: String = "") -> void:
	if header_label != null:
		header_label.text = TranslationLoader.translate_key(HEADER_KEY, HEADER_TEXT)
	if body_label != null:
		body_label.text = detail
	if hint_label != null:
		hint_label.text = TranslationLoader.translate_key(HINT_KEY, HINT_TEXT)
	if warning_label != null:
		warning_label.text = warning
		warning_label.visible = not warning.is_empty()
	_sync_to_viewport()
	visible = true
	_fade_in()
	if resume_button != null:
		resume_button.grab_focus()


## True while the offer is on screen.
func is_open() -> bool:
	return visible


## Answers without a click. Exposed so a test can decide the same way a player does.
func decide(resume: bool) -> void:
	if resume_button == null:
		return
	chose_resume = resume
	visible = false
	decided.emit(resume)
#endregion


#region Private Methods
func _fade_in() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if AccessibilityProfile.reduced_motion:
		modulate.a = 1.0
		return
	modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		self, "modulate:a", 1.0, AccessibilityProfile.motion_duration(OPEN_FADE_TIME)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _build_ui() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = DIM_COLOR
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var centred: CenterContainer = CenterContainer.new()
	centred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centred)

	var frame: PanelContainer = PanelContainer.new()
	var frame_style: StyleBoxFlat = StyleBoxFlat.new()
	frame_style.bg_color = FRAME_BG
	frame_style.border_color = FRAME_BORDER_COLOR
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", frame_style)
	centred.add_child(frame)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	frame.add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	margin.add_child(column)

	header_label = _make_label(
		TranslationLoader.translate_key(HEADER_KEY, HEADER_TEXT), HEADER_FONT_SIZE, HEADER_COLOR, false
	)
	column.add_child(header_label)
	body_label = _make_label("", BODY_FONT_SIZE, BODY_COLOR, true)
	column.add_child(body_label)
	hint_label = _make_label(
		TranslationLoader.translate_key(HINT_KEY, HINT_TEXT), BODY_FONT_SIZE, BODY_COLOR, true
	)
	column.add_child(hint_label)
	warning_label = _make_label("", BODY_FONT_SIZE, WARNING_COLOR, true)
	warning_label.visible = false
	column.add_child(warning_label)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	resume_button = _make_button(TranslationLoader.translate_key(RESUME_KEY, RESUME_TEXT))
	resume_button.pressed.connect(_on_resume_pressed)
	row.add_child(resume_button)
	new_run_button = _make_button(TranslationLoader.translate_key(NEW_RUN_KEY, NEW_RUN_TEXT))
	new_run_button.pressed.connect(_on_new_run_pressed)
	row.add_child(new_run_button)


func _make_label(text: String, font_size: int, color: Color, wrap: bool) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if wrap else HORIZONTAL_ALIGNMENT_CENTER
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _make_button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	return button


func _sync_to_viewport() -> void:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	size = viewport.get_visible_rect().size
#endregion


#region Signal Handlers
func _on_resume_pressed() -> void:
	decide(true)


func _on_new_run_pressed() -> void:
	decide(false)
#endregion
