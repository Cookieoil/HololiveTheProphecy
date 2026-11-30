class_name HudTooltipOverlay
extends Control
## Draws the top bar's hover tooltips on the board's own canvas instead of inside the engine's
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
## The widget asks through the EventBus and holds no reference to this node, so `HudTooltip` stays
## a leaf. Only one slab is ever open: a second request replaces the first, which is what the
## engine's own popup did.

#region Constants
## Node name the slab is given, so tooling can find it without knowing the child order.
const SLAB_NAME: String = "HudTooltipSlab"
## Theme type and item the project theme (Scenes/HUD/HudTooltipTheme.tres) paints the slab with.
## It is the same entry the engine's tooltip popup asked for, so the surface a player sees is
## unchanged and the chrome stays the debug menu's.
const THEME_TYPE: String = "TooltipPanel"
const THEME_ITEM: String = "panel"
## Space between the widget and the slab, in canvas pixels.
const ANCHOR_GAP: float = 6.0
## The slab is kept this far inside the window's edge, so a tooltip on a corner widget is never
## half off the screen.
const SCREEN_MARGIN: float = 8.0
#endregion


#region Private Variables
var _slab: PanelContainer
var _anchor: Control
#endregion


#region Lifecycle Methods
func _ready() -> void:
	# Display-only: the tooltip must never steal the hover that opened it.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_slab()
	EventBus.hud_tooltip_requested.connect(_on_tooltip_requested)
	EventBus.hud_tooltip_dismissed.connect(_on_tooltip_dismissed)
#endregion


#region Public Methods
## Opens the slab for `anchor`'s `tooltip_text`, below the widget and clamped inside the window.
## An anchor that is gone, hidden or carries no payload closes the slab instead.
## @param anchor - the widget the pointer is on
func show_for(anchor: Control) -> void:
	if anchor == null or not is_instance_valid(anchor) or not anchor.is_visible_in_tree():
		hide_tooltip()
		return
	var payload: String = anchor.tooltip_text.strip_edges()
	if payload.is_empty():
		hide_tooltip()
		return
	_clear_content()
	_slab.add_child(HudTooltip.build_tooltip_content(payload))
	_anchor = anchor
	_slab.visible = true
	_place_near(anchor.get_global_rect())


## Closes the slab. Its content is left in place and replaced on the next request, so a hover
## that ends with the scene being torn down (a wave rebuild, the battle ending) frees nothing
## outside its own node tree.
func hide_tooltip() -> void:
	_anchor = null
	if _slab != null and is_instance_valid(_slab):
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


# Below the widget with the left edges aligned. A widget low on the screen flips the slab above
# itself rather than pushing it off the bottom, and both axes are then kept inside the window.
func _place_near(anchor_rect: Rect2) -> void:
	_slab.reset_size()
	var slab_size: Vector2 = _slab.size
	var area: Vector2 = get_viewport_rect().size
	var origin := Vector2(anchor_rect.position.x, anchor_rect.end.y + ANCHOR_GAP)
	if origin.y + slab_size.y + SCREEN_MARGIN > area.y:
		origin.y = anchor_rect.position.y - slab_size.y - ANCHOR_GAP
	origin.x = clampf(origin.x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.x - slab_size.x - SCREEN_MARGIN))
	origin.y = clampf(origin.y, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.y - slab_size.y - SCREEN_MARGIN))
	_slab.position = origin
#endregion


#region Signal Handlers
func _on_tooltip_requested(anchor: Control) -> void:
	show_for(anchor)


func _on_tooltip_dismissed(anchor: Control) -> void:
	if _anchor == null or _anchor == anchor:
		hide_tooltip()
#endregion
