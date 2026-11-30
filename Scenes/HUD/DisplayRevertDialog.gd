class_name DisplayRevertDialog
extends Control
## Confirms a display-mode change before keeping it.
##
## Fullscreen, the monitor, the resolution and the aspect ratio can each leave a player
## looking at a black screen, a window on a monitor that is not there, or one too small to
## read - and the options window they would fix it from is behind the broken picture. The
## new mode is already applied when this opens, because the player has to see whether it
## works, so the countdown is the safety net: keeping it is one click, and doing nothing puts
## the previous mode back.
##
## `Revert` - not `Keep Changes` - takes the key focus, and Escape chooses it too. A player
## who cannot see the dialog and presses Enter, or Escape, or simply waits, therefore lands
## back on a picture they can read instead of locking in the one they cannot.
##
## View-only, like every other panel here: it counts down and reports `kept` or `reverted`,
## and Scenes/BattleScene/DisplayOptionBinding.gd owns the record either answer resolves to.
## The clock runs in `_process` rather than a SceneTreeTimer, so `advance()` can spend a
## countdown from a test at the speed the test wants instead of the speed the game runs at.

#region Signals
## The player chose to stay on the new display mode.
signal kept()
## The player chose to go back, or the countdown ran out with no answer.
signal reverted()
#endregion

#region Constants
## Seconds the player has to answer before the change reverts itself.
const DEFAULT_DURATION: float = 15.0
const TITLE_TEXT: String = "DISPLAY CHANGE"
const BODY_TEXT: String = "Keep this display mode?"
const KEEP_TEXT: String = "Keep Changes"
const REVERT_TEXT: String = "Revert"
const COUNTDOWN_TEXT: String = "Reverting in %d s"

const PANEL_WIDTH: float = 460.0
const PANEL_PADDING: int = 18
## Screen space the panel keeps clear on every edge when the screen is smaller than it is.
const VIEWPORT_MARGIN: float = 16.0
const ROW_SEPARATION: int = 10
const BUTTON_SEPARATION: int = 12
const BUTTON_SIZE: Vector2 = Vector2(150.0, 30.0)
const CORNER_RADIUS: int = 0
## Accent border width, shared with the options window and the debug palette.
const BORDER_WIDTH: int = 2

const TITLE_FONT_SIZE: int = 13
const BODY_FONT_SIZE: int = 12
const COUNTDOWN_FONT_SIZE: int = 20

## Palette lifted from the options window, so the confirmation reads as one surface with the
## window it covers rather than as a second design.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const BODY_COLOR: Color = DebugMenuPopup.READOUT_COLOR
const COUNTDOWN_COLOR: Color = Color(1.0, 0.86, 0.45, 1.0)
## The stage the confirmation sits on, matching the consent gate: dark enough to pull the eye,
## light enough that the player can still recognise the window underneath it.
const DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.6)
#endregion

#region Public Variables
## The two answers, exposed so a test can click the real buttons instead of calling the
## handler they are wired to.
var keep_button: Button
var revert_button: Button
## The countdown the player reads, exposed so a test can prove it counts down and stops.
var countdown_label: Label
#endregion

#region Private Variables
var _open: bool = false
var _remaining: float = 0.0
# The last whole second painted, so the label is rewritten once a second instead of every
# frame a countdown runs.
var _shown_seconds: int = -1
var _frame: PanelContainer
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "DisplayRevertDialog"
	visible = false
	set_process(false)
	# Opaque to clicks: while a display change waits for an answer, the window behind this
	# one must not take an edit the answer is about to undo.
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _ready() -> void:
	# Mounted on a CanvasLayer, so there is no parent rect to anchor against and a full-rect
	# preset would collapse to zero: size from the viewport and follow later resizes, the same
	# way the consent gate does.
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_sync_to_viewport):
		viewport.size_changed.connect(_sync_to_viewport)
	_sync_to_viewport()


func _process(delta: float) -> void:
	advance(delta)


# Escape is the key a panicking player reaches for, and it is also the pad's back button, so
# both routes take the same answer here: put the old display mode back. Marking the event
# handled keeps BattleScene from reading the same press as "close the options window", which
# would leave the player on the mode they are trying to escape.
func _input(event: InputEvent) -> void:
	if not _open or not visible:
		return
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	revert()
#endregion

#region Public Methods
## Shows the confirmation and starts the clock. `duration` is a tooling seam; a real run gets
## DEFAULT_DURATION.
func open(duration: float = DEFAULT_DURATION) -> void:
	_open = true
	_remaining = maxf(0.0, duration)
	_shown_seconds = -1
	_sync_to_viewport()
	_update_countdown()
	visible = true
	set_process(true)
	if revert_button != null:
		revert_button.grab_focus()


## True while a display change is waiting for an answer.
func is_open() -> bool:
	return _open


## Seconds left before the change reverts itself.
func remaining_seconds() -> float:
	return _remaining


## Ticks the clock. Called by `_process`, and directly by a test so a countdown can be spent
## without waiting the frames a real one would take.
func advance(delta: float) -> void:
	if not _open:
		return
	_remaining = maxf(0.0, _remaining - delta)
	_update_countdown()
	if _remaining <= 0.0:
		revert()


## Keeps the change and closes.
func keep() -> void:
	if not _open:
		return
	_close()
	kept.emit()


## Puts the previous display mode back and closes.
func revert() -> void:
	if not _open:
		return
	_close()
	reverted.emit()


## Closes without answering. Used when the options window is torn down underneath it: there is
## nothing left to keep and nothing worth putting back, because the record is about to be
## replaced by whatever closed the window.
func dismiss() -> void:
	if not _open:
		return
	_close()
#endregion

#region Private Methods
func _close() -> void:
	_open = false
	set_process(false)
	if revert_button != null and revert_button.has_focus():
		revert_button.release_focus()
	visible = false


func _update_countdown() -> void:
	if countdown_label == null:
		return
	var seconds: int = maxi(int(ceilf(_remaining)), 0)
	if seconds == _shown_seconds:
		return
	_shown_seconds = seconds
	countdown_label.text = COUNTDOWN_TEXT % seconds


func _sync_to_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var screen: Vector2 = get_viewport_rect().size
	position = Vector2.ZERO
	size = screen
	if _frame == null:
		return
	# A screen narrower than the dialog - a 150% UI scale on a small window - shrinks it
	# instead of pushing the two answers off the edge, which would be the trap this
	# confirmation exists to prevent.
	var width: float = minf(PANEL_WIDTH, maxf(0.0, screen.x - VIEWPORT_MARGIN * 2.0))
	_frame.custom_minimum_size = Vector2(width, 0.0)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM_COLOR
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_frame = PanelContainer.new()
	_frame.name = "Frame"
	_frame.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.add_theme_stylebox_override("panel", _make_panel_style())
	center.add_child(_frame)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	_frame.add_child(column)
	column.add_child(_make_label("Title", TITLE_TEXT, TITLE_FONT_SIZE, TITLE_COLOR))
	column.add_child(_make_label("Body", BODY_TEXT, BODY_FONT_SIZE, BODY_COLOR))
	countdown_label = _make_label("Countdown", "", COUNTDOWN_FONT_SIZE, COUNTDOWN_COLOR)
	column.add_child(countdown_label)
	column.add_child(_build_buttons())


func _build_buttons() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", BUTTON_SEPARATION)

	revert_button = _make_button("RevertButton", REVERT_TEXT)
	revert_button.tooltip_text = "Revert\nPut the previous display mode back."
	revert_button.pressed.connect(_on_revert_pressed)
	row.add_child(revert_button)

	keep_button = _make_button("KeepButton", KEEP_TEXT)
	keep_button.tooltip_text = "Keep Changes\nStay on the display mode just picked."
	keep_button.pressed.connect(_on_keep_pressed)
	row.add_child(keep_button)
	return row


func _make_button(node_name: String, text: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	SettingsRowChrome.style_control(button)
	return button


func _make_label(node_name: String, text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_panel_style() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(PANEL_PADDING * 2)
	box.content_margin_right = float(PANEL_PADDING * 2)
	box.content_margin_top = float(PANEL_PADDING)
	box.content_margin_bottom = float(PANEL_PADDING)
	return box
#endregion

#region Signal Handlers
func _on_keep_pressed() -> void:
	keep()


func _on_revert_pressed() -> void:
	revert()
#endregion
