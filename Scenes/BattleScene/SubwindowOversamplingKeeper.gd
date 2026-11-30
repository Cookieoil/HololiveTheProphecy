class_name SubwindowOversamplingKeeper
extends Node
## Holds the engine's own subwindows - a hover tooltip, a dropdown menu - at the same glyph
## density as the window they are drawn inside.
##
## None of them is drawn on the window. `Viewport::_gui_show_tooltip()` puts tooltip content in a
## `PopupPanel` and a button puts its list in a `PopupMenu`; each is a Window of its own, and a
## Window owns its font oversampling. `Window::_update_viewport_size()` fills that in for every
## embedded subwindow with the parent's stretch scale - the canvas scale, never the supersampled
## factor `FontOversampling` asks of the window - so on the 1200 px vertical panel a tooltip is a
## 12 px caption rasterised at 11.25 px while the board behind it is supersampled. That is the
## soft tooltip this exists for: sharp board, blurry label.
##
## The write cannot be a one-shot when the popup is created. The engine lays the subwindow out
## again - and writes the canvas scale again - after it has been created and shown, so the
## density is re-asserted from the subwindow's own `size_changed`, which that same call emits
## last. A value that already matches is left alone, because writing it would lay the subwindow
## out a second time for nothing.
##
## Subwindows are found through `SceneTree.node_added` plus one sweep of the tree rather than by
## parenting: the engine nests a tooltip popup under the widget whose hover opened it and a menu
## under its own button, and both are created on demand.
##
## Everything inside the host is drawn on its canvas, so everything inside the host is held. A
## headless runner has no embedder to ask (a `PopupPanel` there reports `is_embedded()` false and
## is still the same object a real run scales), which is why the rule is the tree rather than the
## engine's own embedding flag.

#region Constants
## Marks a subwindow this keeper has already connected to. Metadata is the one thing that cannot
## outlive the window it is set on, so a popup freed on hover-out leaves nothing behind.
const HELD_META: String = "subwindow_oversampling_kept"
#endregion

#region Public Variables
## The window whose canvas the subwindows are drawn in. Nothing else is touched.
var host: Window
#endregion

#region Private Variables
# Atlas pixels per canvas pixel being held, as `FontOversampling` resolved it for the window.
# Zero is the engine's automatic value, which for an embedded subwindow is the canvas scale.
var _density: float = 0.0
#endregion

#region Lifecycle Methods
func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
#endregion


#region Public Methods
## The density being held, in atlas pixels per canvas pixel.
func held_density() -> float:
	return _density


## Holds every embedded subwindow drawn on `window` at `density` atlas pixels per canvas pixel,
## including the ones the engine creates later. Re-applying a density that is already in place
## costs one comparison per subwindow; zero stops holding them, which leaves the engine's own
## value in place.
func apply(window: Window, density: float) -> void:
	host = window
	_density = maxf(density, 0.0)
	_hold_all(host)
#endregion


#region Private Methods
func _hold_all(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	for child: Node in node.get_children(true):
		var subwindow: Window = child as Window
		if subwindow != null:
			_hold(subwindow)
		_hold_all(child)


# Only a window on the host's canvas is resampled by it: a window forced native is composited by
# the OS at one atlas pixel per physical pixel, where the same density only makes its own glyphs
# crisper. Anything outside the host belongs to another surface and is left alone.
func _hold(subwindow: Window) -> void:
	if _density <= 0.0 or subwindow == null or not is_instance_valid(subwindow):
		return
	if host == null or subwindow == host or not host.is_ancestor_of(subwindow):
		return
	if not subwindow.has_meta(HELD_META):
		subwindow.set_meta(HELD_META, true)
		subwindow.size_changed.connect(_on_subwindow_size_changed.bind(subwindow))
	_set_density(subwindow)


# Nothing is written for a density of zero: that is the engine's own value, and writing it back
# would trade places with the canvas scale the engine fills in on every layout, forever.
func _set_density(subwindow: Window) -> void:
	if _density <= 0.0 or not is_instance_valid(subwindow):
		return
	if is_equal_approx(subwindow.oversampling_override, _density):
		return
	subwindow.oversampling_override = _density
#endregion


#region Signal Handlers
func _on_node_added(node: Node) -> void:
	var subwindow: Window = node as Window
	if subwindow == null:
		return
	_hold(subwindow)


# The engine has just laid the subwindow out, which is when it writes the canvas scale over the
# density held here.
func _on_subwindow_size_changed(subwindow: Window) -> void:
	_set_density(subwindow)
#endregion
