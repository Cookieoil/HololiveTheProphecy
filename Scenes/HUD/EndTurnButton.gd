class_name EndTurnButton
extends Button
## The turn's own control: a slim bar in the bottom right corner the hand leaves free.
##
## It says the word the top bar's icon-only button could not, so the one action that hands the
## turn to the enemy is legible without a hover. The bar is its own word and padding - no fixed
## frame, no dead space - and wears the HUD's square chrome: the Hotkeys keycap fill with the
## palette's warning tone on the hover ink.
##
## Three calls are the whole contract. The scene calls `appear()` when the board is handed to the
## player and `disappear()` when the turn is spent, so the enemy phase has no button to press,
## and `set_actions_left()` on every state change: at zero actions the only move left is ending
## the turn, so the bar lights with the same Arcane-gold glow a merge or an Ultimate shows.

#region Constants
## Locale key and English source the plate draws (Data/Localization/ui_strings.json).
const TEXT_KEY: String = "ui.battle.end_turn"
const TEXT_SOURCE: String = "End Turn"
const FONT_SIZE: int = 16
## Padding around the word: the bar is the text it draws and nothing else.
const PAD_X: int = 14
const PAD_Y: int = 8
## Square corners and a two-pixel edge: the same flat surface as the pause menu, the options
## window and the debug palette.
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
## How far the readiness glow bleeds past the plate, and the preset it wears.
const GLOW_BLEED: float = 12.0
const GLOW_PRESET: OutlineGlow.Preset = OutlineGlow.Preset.ARCANE_GOLD
## The two half-beats of a turn: the plate arrives with the hand, and leaves on the press that
## ends the turn.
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
## The warning tone the HUD already gives a hand that would overflow: the press hands the turn
## to the enemy, and the ink says so.
const INK_HOVER: Color = DebugMenuPopup.OVERFLOW_COLOR
const INK_DISABLED: Color = HotkeysTabView.CAPTION_COLOR
#endregion

#region Private Variables
var _actions_left: int = 0
var _glow: OutlineGlow
var _ready_lit: bool = false
var _fade_tween: Tween
#endregion

#region Lifecycle Methods
func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	autowrap_mode = TextServer.AUTOWRAP_OFF
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glow = OutlineGlow.attach_to(self, CORNER_RADIUS, GLOW_BLEED)
	_apply_style()
	refresh_text()
	_refresh_ready()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		refresh_text()
#endregion

#region Public Methods
## Sets the actions the player has left and lights the plate when none are. The top bar's own
## refresh calls this, so a spent action updates both readouts on the same frame.
## @param count - actions left this turn
func set_actions_left(count: int) -> void:
	_actions_left = count
	_refresh_ready()


## Opens or closes the press without leaving the glow lit. The scene sets this wherever it used
## to write `disabled`, so the two can never disagree.
## @param enabled - whether a press may end the turn right now
func set_interactive(enabled: bool) -> void:
	disabled = not enabled
	_refresh_ready()


## Fades the plate in. A no-op once it is on screen, so re-entering the player phase after an
## action does not blink the button it already draws.
func appear() -> void:
	if not is_inside_tree():
		modulate.a = 1.0
		return
	if visible and modulate.a >= 0.999:
		return
	_kill_fade()
	visible = true
	_refresh_ready()
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		self, "modulate:a", 1.0, AccessibilityProfile.motion_duration(FADE_IN_TIME)
	)


## Fades the plate out and hides it, so the enemy phase has no button left to press.
func disappear() -> void:
	_kill_fade()
	_apply_ready(false)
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
	_fit_to_text()


## Whether the plate is lighting the end of the turn as the only move left.
func is_ready_lit() -> bool:
	return _ready_lit


## The action count the plate is currently reading, mirrored from the top bar.
func actions_left() -> int:
	return _actions_left


## Repaints the motion this plate owns from the accessibility profile: a reduced-motion player
## gets a still glow. The options window calls it right after it applies a record.
func refresh_accessibility() -> void:
	if _glow != null:
		_glow.refresh_motion()


# LOCK: empty answer; HudTooltipOverlay draws the slab on the board, never the engine popup.
func _get_tooltip(_at_position: Vector2) -> String:
	return ""
#endregion

#region Private Methods
# HOLD: a disabled plate is never lit; the glow belongs to the moment a press is allowed.
func _refresh_ready() -> void:
	_apply_ready(not disabled and _actions_left <= 0 and visible)


func _apply_ready(lit: bool) -> void:
	if lit == _ready_lit:
		return
	_ready_lit = lit
	if _glow != null:
		_glow.set_active(lit, GLOW_PRESET)
	_apply_style()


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
	if state == "hover" or state == "pressed" or state == "hover_pressed" or _ready_lit:
		return EDGE_HOVER
	return EDGE


# WRAP: the bar is the word plus its padding, parked flush in the corner of the frame holding it.
func _fit_to_text() -> void:
	var wanted: Vector2 = get_combined_minimum_size()
	offset_left = -wanted.x
	offset_top = -wanted.y
	offset_right = 0.0
	offset_bottom = 0.0


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
#endregion

#region Signal Handlers
func _on_faded_out() -> void:
	visible = false
#endregion
