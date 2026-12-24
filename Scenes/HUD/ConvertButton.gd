class_name ConvertButton
extends Button
## The turn's second leaf control: one action traded for one merge, parked directly under the
## End Turn plate so both leaves of a turn sit in the hand's free corner instead of splitting
## the top bar from the board.
##
## It is the End Turn plate's twin: the same keycap fill, the same type and padding, and one
## width for both, because the stack they sit in is sized by its widest word. Only the hover ink
## tells them apart - the interface's accent tone here, the warning amber on the press that hands
## the board over - and only the End Turn plate lights a readiness glow. The two read as one
## cluster of turn leaves and never as one button: a gap separates them.
##
## The contract is EndTurnButton's. The scene calls `appear()` when the board is handed to the
## player, `disappear()` when the turn is spent, and `set_actions_left()` on every state change.
## The one difference is the constraint that keeps a dead press off the board: with no actions
## left the plate disables itself, so the only control still asking to be pressed is the End
## Turn plate it sits under.

#region Constants
## Locale key and English source the plate draws (Data/Localization/ui_strings.json).
const TEXT_KEY: String = "ui.battle.convert"
const TEXT_SOURCE: String = "Convert"
## The End Turn plate's own type and padding, so the pair stands one height and one width.
const FONT_SIZE: int = 16
const PAD_X: int = 14
const PAD_Y: int = 8
## The square corners and edge the rest of the HUD wears, two pixels like the plate above it.
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
## The two half-beats of a turn, on the End Turn plate's own timing so the pair moves as one.
const FADE_IN_TIME: float = 0.24
const FADE_OUT_TIME: float = 0.16
const STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]
const FILL: Color = HotkeysTabView.KEYCAP_BG
const FILL_HOVER: Color = HotkeysTabView.KEYCAP_HOVER_BG
const FILL_PRESSED: Color = HotkeysTabView.KEYCAP_PRESSED_BG
const EDGE: Color = HotkeysTabView.KEYCAP_BORDER
const EDGE_HOVER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER
const FILL_DISABLED: Color = SettingsRowChrome.CONTROL_DISABLED_BG
const EDGE_DISABLED: Color = SettingsRowChrome.CONTROL_DISABLED_BORDER
const INK: Color = DebugMenuPopup.READOUT_COLOR
## The accent tone a hover lifts the ink to. Not the End Turn plate's warning amber: this press
## spends an action rather than the whole turn.
const INK_HOVER: Color = HudTooltip.TITLE_COLOR
const INK_DISABLED: Color = HotkeysTabView.CAPTION_COLOR
#endregion

#region Private Variables
var _actions_left: int = 0
var _interactive: bool = false
var _fade_tween: Tween
#endregion

#region Lifecycle Methods
func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	autowrap_mode = TextServer.AUTOWRAP_OFF
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_style()
	refresh_text()
	_refresh_disabled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		refresh_text()
#endregion

#region Public Methods
## Sets the actions the player has left. Zero disables the plate, because a press with nothing
## to spend is the dead click `_handle_convert()` would only answer with a message.
## @param count - actions left this turn
func set_actions_left(count: int) -> void:
	_actions_left = count
	_refresh_disabled()


## Opens or closes the press for this turn. The scene sets this wherever it used to write
## `disabled`, so the action count and the turn's phase can never disagree.
## @param enabled - whether a press may convert an action right now
func set_interactive(enabled: bool) -> void:
	_interactive = enabled
	_refresh_disabled()


## Fades the plate in beside the End Turn plate. A no-op once it is on screen, so re-entering
## the player phase after an action does not blink the button it already draws.
func appear() -> void:
	if not is_inside_tree():
		modulate.a = 1.0
		return
	if visible and modulate.a >= 0.999:
		return
	_kill_fade()
	visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		self, "modulate:a", 1.0, AccessibilityProfile.motion_duration(FADE_IN_TIME)
	)


## Fades the plate out, closes the press and hides it, so the enemy phase has no button left to
## press and no stale permission for when it comes back.
func disappear() -> void:
	_kill_fade()
	_interactive = false
	_refresh_disabled()
	if not is_inside_tree():
		modulate.a = 0.0
		visible = false
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		self, "modulate:a", 0.0, AccessibilityProfile.motion_duration(FADE_OUT_TIME)
	)
	_fade_tween.tween_callback(_on_faded_out)


## Redraws the text in this locale's words. The plate is a scene node rather than a rebuilt
## widget, so a language change has to reach it where it stands.
func refresh_text() -> void:
	text = TranslationLoader.translate_key(TEXT_KEY, TEXT_SOURCE)


## The action count the plate is currently reading, mirrored from the top bar.
func actions_left() -> int:
	return _actions_left


## Whether the plate would accept a press right now: the turn is open and an action is left.
func is_pressable() -> bool:
	return _interactive and _actions_left > 0


# LOCK: empty answer; HudTooltipOverlay draws the slab on the board, never the engine popup.
func _get_tooltip(_at_position: Vector2) -> String:
	return ""
#endregion

#region Private Methods
# HOLD: a press with nothing to spend is off; the count and the phase both have to allow it.
func _refresh_disabled() -> void:
	disabled = not is_pressable()


func _apply_style() -> void:
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", INK)
	add_theme_color_override("font_hover_color", INK_HOVER)
	add_theme_color_override("font_pressed_color", INK_HOVER)
	add_theme_color_override("font_hover_pressed_color", INK_HOVER)
	add_theme_color_override("font_disabled_color", INK_DISABLED)
	for state: String in STATES:
		add_theme_stylebox_override(state, _box(state))


func _box(state: String) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = _fill(state)
	box.border_color = _edge(state)
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = PAD_X
	box.content_margin_top = PAD_Y
	box.content_margin_right = PAD_X
	box.content_margin_bottom = PAD_Y
	return box


func _fill(state: String) -> Color:
	if state == "disabled":
		return FILL_DISABLED
	if state == "pressed" or state == "hover_pressed":
		return FILL_PRESSED
	if state == "hover":
		return FILL_HOVER
	return FILL


func _edge(state: String) -> Color:
	if state == "disabled":
		return EDGE_DISABLED
	if state == "hover" or state == "pressed" or state == "hover_pressed":
		return EDGE_HOVER
	return EDGE


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
#endregion

#region Signal Handlers
func _on_faded_out() -> void:
	visible = false
#endregion
