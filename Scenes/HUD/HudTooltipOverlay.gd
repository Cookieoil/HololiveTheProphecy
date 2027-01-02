class_name HudTooltipOverlay
extends Control
## Draws every hover tooltip in the game on the board's own canvas instead of inside the
## engine's embedded tooltip popup.
##
## `Viewport::_gui_show_tooltip()` uses a `PopupPanel` - an embedded Window whose render
## target is laid out at the canvas scale and resampled onto the board (238x65 at 0.9375,
## 380x104 at 1.5, against a 253x69 tooltip) - and an explicit `oversampling_override` only
## caps it at one atlas pixel per canvas pixel. So the slab is drawn here, on the host
## window's canvas where its oversampling already applies, the route SkillTooltipPopup takes.
##
## The engine tooltip timer is parked beyond a session (`ENGINE_TOOLTIP_DELAY_SEC`, mirrored
## in project.godot) for every control. This node follows the pointer: whichever control is
## under it, the nearest ancestor carrying `tooltip_text` gets the slab. A held mouse button
## closes it, and only one slab is ever open. A hover must rest for
## `TooltipProfile.hover_delay_sec` before a slab opens, and minimal mode keeps only the
## tooltips that carry hidden state. Hidden-state tips are capped shorter, Escape closes the slab.

#region Constants
## Node name the slab is given, so tooling can find it without knowing the child order.
const SLAB_NAME: String = "HudTooltipSlab"
## How long the engine waits before building its own tooltip popup, in seconds. Long enough that
## it never fires inside a session: this slab *is* the tooltip, and a second soft one underneath
## it is the bug this node exists to remove. `project.godot` carries the same value, and
## `GDTest/HudTooltipTest.gd` keeps the two in step.
const ENGINE_TOOLTIP_DELAY_SEC: float = 3600.0
## Theme type and item the project theme (Scenes/HUD/HudTooltipTheme.tres) paints the slab with.
## It is the same entry the engine's tooltip popup asked for, so the surface a player sees is
## unchanged and the chrome stays the debug menu's.
const THEME_TYPE: String = "TooltipPanel"
const THEME_ITEM: String = "panel"
## Space between the widget and the slab, in canvas pixels.
const ANCHOR_GAP: float = 6.0
## Metadata key a control carries to hand the slab a richer payload than its `tooltip_text` string -
## the recipe card's name-plus-icons header. The value is a `Callable` returning the content, which
## the slab draws in place of the text; a control without it is drawn from its text, as before.
const TOOLTIP_BUILDER_META: StringName = &"tooltip_builder"
## The slab is kept this far inside the window's edge, so a tooltip on a corner widget is never
## half off the screen.
const SCREEN_MARGIN: float = 8.0
## The longest a hand-off between two controls waits. The slab the pointer just left is already
## open, so sweeping across a row of icons changes its text after this short coast instead of
## the full delay.
const WARM_HANDOFF_SEC: float = 0.12
## How long an open slab survives the pointer crossing a gap between two widgets. Without it a
## one-pixel gutter resets the dwell and the slab flashes on every sweep along the bar.
const WARM_GRACE_SEC: float = 0.18
## The longest a tooltip carrying hidden state may wait, whatever delay the player picked. A
## status definition or a disabled reason is read mid-decision, so Relaxed must not slow it.
const ESSENTIAL_MAX_DELAY_SEC: float = 0.15
## How long the slab takes to arrive. Short enough to feel attached to the pointer, long enough
## that it does not snap; a reduced-motion player gets it at once.
const FADE_IN_SEC: float = 0.08
## Metadata flag: a control whose tooltip carries hidden state (a status definition, a recipe,
## a disabled reason) opens even when the player asked for minimal tooltips.
const TOOLTIP_ESSENTIAL_META: StringName = &"tooltip_essential"
## Metadata flag: the control's help copy is read in the options window's description strip
## instead of a floating slab, so the overlay leaves it alone.
const TOOLTIP_FOOTER_META: StringName = &"tooltip_footer"
#endregion


#region Private Variables
var _slab: PanelContainer
var _anchor: Control
var _payload: String = ""
var _button_held: bool = false
var _suppressed: bool = false
var _pointer: Vector2 = Vector2.ZERO
var _candidate: Control
var _dwell: float = 0.0
var _warm_grace: float = 0.0
var _dismissed: Control
var _fade: Tween
#endregion


#region Lifecycle Methods
func _ready() -> void:
	# Display-only: the tooltip must never steal the hover that opened it.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_slab()


func _input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_pointer = motion.position
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		# DISMISS: held until the pointer leaves, or the same hover pops the slab back up.
		if is_open():
			_dismissed = _anchor
		hide_tooltip()
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null:
		return
	_pointer = button.position
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	_button_held = button.pressed
	if _button_held:
		hide_tooltip()


func _process(delta: float) -> void:
	if _button_held or _suppressed:
		_warm_grace = 0.0
		return
	_warm_grace = maxf(0.0, _warm_grace - delta)
	var target: Control = _resolve_hovered()
	if target != _dismissed:
		_dismissed = null
	if target == null or (TooltipProfile.minimal and not is_essential(target)):
		if _warm_grace <= 0.0:
			hide_tooltip()
		_candidate = null
		_dwell = 0.0
		return
	if target == _dismissed:
		_candidate = null
		_dwell = 0.0
		return
	if target == _anchor and is_open():
		_candidate = target
		_dwell = 0.0
		_warm_grace = WARM_GRACE_SEC if TooltipProfile.hover_delay_sec > 0.0 else 0.0
		show_for(target)
		return
	if target != _candidate:
		_candidate = target
		_dwell = 0.0
	_dwell += delta
	var needed: float = delay_for(target)
	if is_open() or _warm_grace > 0.0:
		needed = minf(needed, WARM_HANDOFF_SEC)
	if _dwell + 0.0001 < needed:
		return
	show_for(target)
	# INSTANT: the zero stop is the slab as it shipped, so it keeps no exit grace either.
	_warm_grace = WARM_GRACE_SEC if TooltipProfile.hover_delay_sec > 0.0 else 0.0
#endregion


#region Public Methods
## Opens the slab for `anchor`'s `tooltip_text`, below the widget and clamped inside the window.
## An anchor that is gone, hidden or carries no payload closes the slab instead. A control carrying
## a builder (`TOOLTIP_BUILDER_META`) is drawn from it instead of from the text.
## @param anchor - the widget the pointer is on
func show_for(anchor: Control) -> void:
	if _suppressed:
		hide_tooltip()
		return
	if anchor == null or not is_instance_valid(anchor) or not anchor.is_visible_in_tree():
		hide_tooltip()
		return
	var payload: String = anchor.tooltip_text.strip_edges()
	var builder: Callable = builder_of(anchor)
	if payload.is_empty() and not builder.is_valid():
		hide_tooltip()
		return
	if is_open() and anchor == _anchor and payload == _payload:
		_place_near(anchor.get_global_rect())
		return
	var content: Control = _build_custom(builder)
	if builder.is_valid() and content == null:
		hide_tooltip()
		return
	if content == null and not payload.is_empty():
		content = HudTooltip.build_tooltip_content(payload)
	if content == null:
		hide_tooltip()
		return
	var was_visible: bool = _slab.visible
	_clear_content()
	_slab.add_child(content)
	_anchor = anchor
	_payload = payload
	_slab.visible = true
	_place_near(anchor.get_global_rect())
	_fade_in(not was_visible)


## The custom content builder a control carries, or an invalid `Callable` when it has none.
static func builder_of(anchor: Control) -> Callable:
	if anchor == null or not is_instance_valid(anchor) or not anchor.has_meta(TOOLTIP_BUILDER_META):
		return Callable()
	var raw: Variant = anchor.get_meta(TOOLTIP_BUILDER_META)
	if raw is Callable:
		var builder: Callable = raw
		return builder
	return Callable()


## True when a control's tooltip carries hidden state a player cannot read off the screen -
## a status definition, a recipe, or a disabled reason. Minimal mode keeps only these.
static func is_essential(anchor: Control) -> bool:
	if anchor == null or not is_instance_valid(anchor):
		return false
	if builder_of(anchor).is_valid():
		return true
	return anchor.has_meta(TOOLTIP_ESSENTIAL_META)


## The dwell a control's slab must earn: the player's stop, except that a tip carrying hidden
## state (a definition or a disabled reason, read mid-decision) never waits longer than
## `ESSENTIAL_MAX_DELAY_SEC`, whatever stop was picked.
## @param anchor - the widget the pointer is on
static func delay_for(anchor: Control) -> float:
	var delay: float = TooltipProfile.hover_delay_sec
	if is_essential(anchor):
		return minf(delay, ESSENTIAL_MAX_DELAY_SEC)
	return delay


## Closes the slab. Its content is left in place and replaced on the next request, so a hover
## that ends with the scene being torn down (a wave rebuild, the battle ending) frees nothing
## outside its own node tree.
func hide_tooltip() -> void:
	_warm_grace = 0.0
	_anchor = null
	_payload = ""
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if _slab != null and is_instance_valid(_slab) and _slab.visible:
		_slab.modulate.a = 1.0
		_slab.visible = false


## Holds every hover tooltip shut until the caller releases it: a piece in the hand has to travel
## to its drop without a slab opening over the cells it aims at, and click-to-place never holds a
## button down, so the press that lifts the piece cannot close it on its own.
func set_suppressed(suppressed: bool) -> void:
	if _suppressed == suppressed:
		return
	_suppressed = suppressed
	if _suppressed:
		hide_tooltip()


## True while an owner keeps the slab shut, whatever the pointer is over.
func is_suppressed() -> bool:
	return _suppressed


## Whether a tooltip is on screen right now.
func is_open() -> bool:
	return _slab != null and _slab.visible


## The widget the open tooltip belongs to, or null when nothing is open.
func current_anchor() -> Control:
	return _anchor


## The slab itself, so a test or the playtest runner can read what a hover produced.
func slab() -> PanelContainer:
	return _slab
#endregion


#region Private Methods
func _build_slab() -> void:
	_slab = PanelContainer.new()
	_slab.name = SLAB_NAME
	_slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slab.visible = false
	var box: StyleBox = get_theme_stylebox(THEME_ITEM, THEME_TYPE)
	if box != null:
		_slab.add_theme_stylebox_override(THEME_ITEM, box)
	add_child(_slab)


func _clear_content() -> void:
	if _slab == null:
		return
	for child: Node in _slab.get_children():
		_slab.remove_child(child)
		child.queue_free()


func _build_custom(builder: Callable) -> Control:
	if not builder.is_valid():
		return null
	var made: Variant = builder.call()
	if not made is Control:
		return null
	var content: Control = made
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return content


# REUSE: an open slab keeps its alpha, so a warm hand-off changes words without blinking.
func _fade_in(animate: bool = true) -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_slab.modulate.a = 1.0
	if not animate or AccessibilityProfile.reduced_motion:
		return
	if TooltipProfile.hover_delay_sec <= 0.0:
		return
	_slab.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(
		_slab, "modulate:a", 1.0, AccessibilityProfile.motion_duration(FADE_IN_SEC)
	)


# WALK: hovered control or nearest tooltip ancestor; a cell resolves to its row.
func _resolve_hovered() -> Control:
	var node: Control = get_viewport().gui_get_hovered_control()
	while node != null and is_instance_valid(node):
		if TooltipProfile.strip_help() and node.has_meta(TOOLTIP_FOOTER_META):
			return null
		if node.is_visible_in_tree() and not node.tooltip_text.strip_edges().is_empty():
			return node
		node = node.get_parent_control()
	return null


func _place_near(anchor_rect: Rect2) -> void:
	_slab.reset_size()
	var snap: Transform2D = _screen_snap()
	var slab_size: Vector2 = _snap_size(_slab.size, snap)
	_slab.size = slab_size
	var area: Vector2 = get_viewport_rect().size
	var origin := Vector2(_pointer.x, anchor_rect.end.y + ANCHOR_GAP)
	if origin.y + slab_size.y + SCREEN_MARGIN > area.y:
		origin.y = anchor_rect.position.y - slab_size.y - ANCHOR_GAP
	origin.x = clampf(origin.x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.x - slab_size.x - SCREEN_MARGIN))
	origin.y = clampf(origin.y, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.y - slab_size.y - SCREEN_MARGIN))
	_slab.position = _snap_origin(origin, snap)


# PIXEL: snap slab edges to physical pixels so the 2px border rasterizes evenly on all four sides.
func _snap_size(raw_size: Vector2, snap: Transform2D) -> Vector2:
	var snap_scale: Vector2 = snap.get_scale()
	if snap_scale.x <= 0.0 or snap_scale.y <= 0.0:
		return Vector2(ceilf(raw_size.x - 1e-4), ceilf(raw_size.y - 1e-4))
	return Vector2(
		ceilf(raw_size.x * snap_scale.x - 1e-4) / snap_scale.x,
		ceilf(raw_size.y * snap_scale.y - 1e-4) / snap_scale.y
	)


func _snap_origin(origin: Vector2, snap: Transform2D) -> Vector2:
	var snap_scale: Vector2 = snap.get_scale()
	if snap_scale.x <= 0.0 or snap_scale.y <= 0.0:
		return origin.round()
	var phys := Vector2(
		roundf(snap.origin.x + origin.x * snap_scale.x),
		roundf(snap.origin.y + origin.y * snap_scale.y)
	)
	return Vector2(
		(phys.x - snap.origin.x) / snap_scale.x,
		(phys.y - snap.origin.y) / snap_scale.y
	)


func _screen_snap() -> Transform2D:
	if not is_inside_tree():
		return Transform2D.IDENTITY
	var xform: Transform2D = get_global_transform_with_canvas()
	var host_window: Window = get_window()
	if host_window != null:
		xform = host_window.get_final_transform() * xform
	if xform.get_scale().x <= 0.0 or xform.get_scale().y <= 0.0:
		return Transform2D.IDENTITY
	return xform
#endregion
