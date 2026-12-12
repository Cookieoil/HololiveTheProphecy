class_name PlaytestTooltips
extends RefCounted
## Reads the hover slab the board draws, for the playtest steps that assert on a tooltip.
##
## Extracted from `Tools/PlaytestRunner.gd`: the board paints tooltips in its own overlay layer
## rather than as an engine popup, so "did the player get a tooltip, and what does it say" is a
## tree walk that a step, a future scenario and a gdUnit4 case all want - and neither the walk
## nor the answer belongs to the step machine that runs the gestures.

#region Public Methods
## The board's own tooltip overlay, or null when the scene has none.
static func overlay(root: Node) -> HudTooltipOverlay:
	for node: Node in _hud_nodes(root):
		if node is HudTooltipOverlay:
			return node as HudTooltipOverlay
	return null


## The first label of the open slab: the title the player just hovered into view, or a phrase
## that says which part is missing instead of an empty string a caller cannot tell from a miss.
static func title(shown: HudTooltipOverlay) -> String:
	if shown == null or shown.slab() == null:
		return "no slab"
	for node: Node in shown.slab().find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null:
			return label.text
	return "no label"


## An engine popup that is visible right now - the shape a tooltip must NOT take, because a
## native popup is painted over the board rather than on it.
static func visible_popup(root: Node) -> Window:
	for node: Node in _hud_nodes(root):
		if node is PopupPanel and (node as Window).visible:
			return node as Window
	return null
#endregion

#region Private Methods
# `owned = false` on purpose: bigger windows and runtime-built children are not owned by the
# scene file, and a tooltip that exists but is skipped reads exactly like a board that never
# drew one.
static func _hud_nodes(root: Node) -> Array[Node]:
	var found: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		found.append(node)
		for child: Node in node.get_children(true):
			stack.append(child)
	return found
#endregion
