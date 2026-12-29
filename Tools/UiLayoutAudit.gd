class_name UiLayoutAudit
extends RefCounted
## Headless layout invariants for a screen at more than one viewport: a button clipped off the
## screen, two sibling buttons drawn on top of each other, or a label wider than the panel that
## holds it. A snapshot diff reports those as "changed" while reading no geometry; this reads
## the node tree, so it runs headless under any `content_scale_size`.
##
## Pure node-tree reads - no scene knowledge - so the rules are unit-testable on synthetic
## controls and can be pointed at the shipped battle scene at each viewport.

const TOLERANCE: float = 1.0
const MIN_OVERLAP_AREA: float = 4.0

#region Public Methods
## Visible buttons whose global rect is not enclosed by `bounds`.
static func clipped_buttons(root: Node, bounds: Rect2) -> PackedStringArray:
	var findings: PackedStringArray = PackedStringArray()
	_clip_walk(root, root, false, bounds.grow(TOLERANCE), findings)
	return findings


## Visible sibling buttons whose global rects overlap.
static func overlapping_buttons(root: Node) -> PackedStringArray:
	var findings: PackedStringArray = PackedStringArray()
	_overlap_walk(root, root, findings)
	return findings


## Visible labels that extend past the panel holding them and are neither clipped nor wrapped.
static func overflowing_labels(root: Node) -> PackedStringArray:
	var findings: PackedStringArray = PackedStringArray()
	_label_walk(root, root, null, findings)
	return findings
#endregion

#region Private Methods
static func _clip_walk(
	parent: Node, root: Node, clipped: bool, allowed: Rect2, findings: PackedStringArray
) -> void:
	for child: Node in parent.get_children():
		var control: Control = child as Control
		var child_clipped: bool = clipped or (control != null and control.clip_contents)
		var button: BaseButton = child as BaseButton
		if button != null and _is_shown(button) and not clipped:
			var rect: Rect2 = button.get_global_rect()
			if not allowed.encloses(rect):
				findings.append("%s: button leaves the %dx%d screen (%s)" % [
					_path(root, button), roundi(allowed.size.x - TOLERANCE * 2.0),
					roundi(allowed.size.y - TOLERANCE * 2.0), _rect_text(rect)])
		_clip_walk(child, root, child_clipped, allowed, findings)


static func _overlap_walk(parent: Node, root: Node, findings: PackedStringArray) -> void:
	var buttons: Array[BaseButton] = []
	for child: Node in parent.get_children():
		var button: BaseButton = child as BaseButton
		if button != null and _is_shown(button):
			buttons.append(button)
		_overlap_walk(child, root, findings)
	for first_index: int in range(buttons.size()):
		for second_index: int in range(first_index + 1, buttons.size()):
			var overlap: Rect2 = buttons[first_index].get_global_rect().intersection(
				buttons[second_index].get_global_rect())
			if overlap.size.x * overlap.size.y <= MIN_OVERLAP_AREA:
				continue
			findings.append("%s: overlaps %s (%s)" % [
				_path(root, buttons[first_index]), _path(root, buttons[second_index]),
				_rect_text(overlap)])


static func _label_walk(
	parent: Node, root: Node, panel: Control, findings: PackedStringArray
) -> void:
	for child: Node in parent.get_children():
		if child is Label or child is RichTextLabel:
			var label: Control = child as Control
			if _is_shown(label) and not _skips_wrap_or_clip(label):
				_check_label(root, label, panel, findings)
		_label_walk(child, root, _panel_for(child as Control, panel), findings)


static func _check_label(
	root: Node, label: Control, panel: Control, findings: PackedStringArray
) -> void:
	if panel == null or panel.size.x <= 0.0 or panel.size.y <= 0.0:
		return
	var rect: Rect2 = label.get_global_rect()
	var panel_rect: Rect2 = panel.get_global_rect()
	if panel_rect.grow(TOLERANCE).encloses(rect):
		return
	findings.append("%s: label %s leaves its panel %s (%s)" % [
		_path(root, label), _rect_text(rect), _path(root, panel), _rect_text(panel_rect)])


static func _panel_for(control: Control, inherited: Control) -> Control:
	if control == null or _is_layout_box(control):
		return inherited
	return control


static func _is_shown(control: Control) -> bool:
	if not control.is_visible_in_tree():
		return false
	if control is Label and (control as Label).text.strip_edges().is_empty():
		return false
	if control is RichTextLabel and (control as RichTextLabel).text.strip_edges().is_empty():
		return false
	return true


static func _skips_wrap_or_clip(label: Control) -> bool:
	if label is Label:
		var plain: Label = label as Label
		return plain.clip_text or plain.autowrap_mode != TextServer.AUTOWRAP_OFF
	var rich: RichTextLabel = label as RichTextLabel
	if rich == null:
		return false
	return rich.clip_contents or rich.autowrap_mode != TextServer.AUTOWRAP_OFF


static func _is_layout_box(control: Control) -> bool:
	if control is BoxContainer or control is MarginContainer or control is CenterContainer:
		return true
	return control is GridContainer or control is FlowContainer


static func _path(root: Node, node: Node) -> String:
	return str(root.get_path_to(node))


static func _rect_text(rect: Rect2) -> String:
	return "%dx%d at (%d, %d)" % [
		roundi(rect.size.x), roundi(rect.size.y), roundi(rect.position.x), roundi(rect.position.y)]
#endregion
