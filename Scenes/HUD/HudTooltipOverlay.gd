class_name HudTooltipOverlay
extends Control
## Draws every hover tooltip in the game on the board's own canvas instead of inside the engine's
## embedded tooltip popup.
##
## `Viewport::_gui_show_tooltip()` puts a tooltip in a `PopupPanel` - an embedded Window with a
## render target of its own - and then composites that target onto the board. Measured on the
## real battle scene, the target is laid out at the canvas scale and resampled onto the board:
## 238x65 at canvas scale 0.9375 and 380x104 at 1.5, against a 253x69 tooltip. Asking the popup
## for a denser atlas does not help, because an explicit `oversampling_override` caps an embedded
## window's render target at one atlas pixel per canvas pixel - both scales then produce the same
## 253x69 target, upscaled 1.5x on the 1080p monitor. So the slab is drawn here instead, on the
## host window's own canvas, where the window's oversampling already applies. It is the route
## `SkillTooltipPopup` takes, and the reason that callout stays crisp.
##
## The engine is kept out of the way for *every* control, not only the top bar. The Settings pages
## and the tester palette build their rows in code, and a `Button` or an `HSlider` cannot answer
## `_get_tooltip()` the way `HudTooltip` does, so the engine's own tooltip timer is parked far
## beyond a session (`ENGINE_TOOLTIP_DELAY_SEC`, mirrored in `project.godot`). What is left is
## this node following the pointer: whichever control is under it, the nearest ancestor carrying
## `tooltip_text` gets the slab - the same walk `Viewport::_gui_show_tooltip()` performed.
##
## Following the pointer instead of connecting a listener to each widget is what lets one node
## serve the top bar, the five Settings pages, the debug palette and anything added later, and it
## is what Godot itself did on a timer. The comparison is a no-op while the pointer rests, and a
## held mouse button closes the slab, so a slider being scrubbed or the Settings window being
## dragged is never covered by the tooltip describing it.
##
## Only one slab is ever open: a second request replaces the first, which is what the engine's
## own popup did.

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
#endregion


#region Private Variables
var _slab: PanelContainer
var _anchor: Control
# Payload the open slab was built from, so a control that rewrites its own `tooltip_text` under the
# pointer (Mute to Unmute) is redrawn instead of left saying the old thing.
var _payload: String = ""
# The left button, tracked from the events the viewport delivers: `Input`'s own button state is the
# OS state, which a synthesised event never touches, so a test pressing a slider would read as idle.
var _button_held: bool = false
# The pointer, likewise from the delivered events: `Viewport.get_mouse_position()` asks the OS, which
# knows nothing about a synthesised hover and sits wherever the real cursor is.
var _pointer: Vector2 = Vector2.ZERO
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
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null:
		return
	_pointer = button.position
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	_button_held = button.pressed
	# A held button is a gesture in progress: a slider being scrubbed, the Settings window being
	# dragged by its header. The slab would be in the way of the very control it describes, and the
	# `_process` below would put it back on the next frame.
	if _button_held:
		hide_tooltip()


# The pointer is the trigger, so one node serves controls it has never seen - including every row
# the Settings pages and the tester palette build at runtime.
func _process(_delta: float) -> void:
	if _button_held:
		return
	var target: Control = _resolve_hovered()
	if target == null:
		hide_tooltip()
		return
	show_for(target)
#endregion


#region Public Methods
## Opens the slab for `anchor`'s `tooltip_text`, below the widget and clamped inside the window.
## An anchor that is gone, hidden or carries no payload closes the slab instead. A control carrying
## a builder (`TOOLTIP_BUILDER_META`) is drawn from it instead of from the text.
## @param anchor - the widget the pointer is on
func show_for(anchor: Control) -> void:
	if anchor == null or not is_instance_valid(anchor) or not anchor.is_visible_in_tree():
		hide_tooltip()
		return
	var payload: String = anchor.tooltip_text.strip_edges()
	var builder: Callable = builder_of(anchor)
	if payload.is_empty() and not builder.is_valid():
		hide_tooltip()
		return
	# The pointer rests on a widget for many frames; rebuilding the same slab each one would
	# throw away the node the player is looking at.
	if is_open() and anchor == _anchor and payload == _payload:
		return
	var content: Control = _build_custom(builder)
	if content == null and not payload.is_empty():
		content = HudTooltip.build_tooltip_content(payload)
	if content == null:
		hide_tooltip()
		return
	_clear_content()
	_slab.add_child(content)
	_anchor = anchor
	_payload = payload
	_slab.visible = true
	_place_near(anchor.get_global_rect())


## The custom content builder a control carries, or an invalid `Callable` when it has none.
static func builder_of(anchor: Control) -> Callable:
	if anchor == null or not is_instance_valid(anchor) or not anchor.has_meta(TOOLTIP_BUILDER_META):
		return Callable()
	var raw: Variant = anchor.get_meta(TOOLTIP_BUILDER_META)
	if raw is Callable:
		var builder: Callable = raw
		return builder
	return Callable()


## Closes the slab. Its content is left in place and replaced on the next request, so a hover
## that ends with the scene being torn down (a wave rebuild, the battle ending) frees nothing
## outside its own node tree.
func hide_tooltip() -> void:
	_anchor = null
	_payload = ""
	if _slab != null and is_instance_valid(_slab) and _slab.visible:
		_slab.visible = false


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


# The control under the pointer, or the nearest ancestor that carries a tooltip - the walk the
# engine performed, so a cell inside a row still resolves to the row's own description.
func _resolve_hovered() -> Control:
	var node: Control = get_viewport().gui_get_hovered_control()
	while node != null and is_instance_valid(node):
		if node.is_visible_in_tree() and not node.tooltip_text.strip_edges().is_empty():
			return node
		node = node.get_parent_control()
	return null


# Below the widget at the pointer's column, so a wide control (a slider track, a full-width row
# caption) names itself where the pointer is instead of at its far left edge. A widget low on the
# screen flips the slab above itself rather than pushing it off the bottom, and both axes are then
# kept inside the window.
func _place_near(anchor_rect: Rect2) -> void:
	_slab.reset_size()
	var slab_size: Vector2 = _slab.size
	var area: Vector2 = get_viewport_rect().size
	var origin := Vector2(_pointer.x, anchor_rect.end.y + ANCHOR_GAP)
	if origin.y + slab_size.y + SCREEN_MARGIN > area.y:
		origin.y = anchor_rect.position.y - slab_size.y - ANCHOR_GAP
	origin.x = clampf(origin.x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.x - slab_size.x - SCREEN_MARGIN))
	origin.y = clampf(origin.y, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.y - slab_size.y - SCREEN_MARGIN))
	_slab.position = origin
#endregion
