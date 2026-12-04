class_name CardFace
extends RefCounted
## The drawn half of a card: one frame, one value line, one star row, one parity word - drawn
## the same way wherever a card is shown.
##
## The face is the `Bounds/HoverVisual` subtree of Scenes/Cards/CardUI.tscn, so the layout
## numbers (margins, separations, art size, font sizes) stay in the `.tscn` and never get
## copied into code. The hand paints its face with `paint_face()`; the pile viewer's tiles are
## the same subtree, taken from the same scene and painted with the same call - two owners,
## one painter, so a card listed in a pile cannot drift from the card a player is holding.
##
## Everything here is static and node-path driven, so a face can be built and painted without
## a scene tree, a SubViewport, a shader or an input handler. The fake-3D rig is CardUI's
## business; a list tile needs the face, not the rig.

#region Constants
## Where the face comes from, and the nodes inside it. Stable names, so the painter and the
## scene can never disagree about what a face is made of.
const SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"
const FACE_PATH: String = "Bounds/HoverVisual"
const HOLDER_PATH: String = "Bounds"
const MERGE_GLOW_PATH: String = "MergeGlow"
const ICON_ROW_PATH: String = "Margin/VBox/IconRow"
const VALUE_LABEL_PATH: String = "Margin/VBox/ValueLabel"

## Every card wears the same frame, whatever it has been through. Merging used to repaint the
## frame (gilded for a merge, cyan for a free-play card), which made a merged card look like a
## different object rather than the card it came from.
const FRAME_BG_COLOR: Color = Color(0.16, 0.18, 0.22, 0.96)
const FRAME_BORDER_COLOR: Color = Color(0.75, 0.78, 0.85, 1.0)
const FRAME_BORDER_WIDTH: int = 2
const FRAME_CORNER_RADIUS: int = 6

## The value line a face draws: the card's value and how far it has been merged.
const VALUE_SUFFIX_PLAIN: String = "V"
const VALUE_SUFFIX_MERGED: String = "MV"
const VALUE_SUFFIX_DOUBLE: String = "DMV"
## The parity word a face draws, in the two colours the board uses for the rule.
const TAG_ODD: String = "ODD"
const TAG_EVEN: String = "EVEN"
const TAG_ODD_COLOR: Color = Color(0.6, 0.8, 1.0)
const TAG_EVEN_COLOR: Color = Color(1.0, 0.6, 0.8)
const TAG_FONT_SIZE: int = 11
const STAR_TEXT_FILLED: String = "★"
const STAR_TEXT_EMPTY: String = "☆"
const STAR_COLOR: Color = Color(1.0, 0.85, 0.3)
const STAR_FONT_SIZE: int = 12
#endregion


#region Public Methods
## A read-only face for `p_card`, exactly as it rests in hand. The subtree is taken from the
## scene the hand draws, the offscreen rig is left behind, and every child is made
## mouse-transparent so a tile in a list can never start a drag or a hover it does not own.
## @param p_card - the card to draw, left untouched
## @return the face, or null when the scene or the card is missing
static func build_face(p_card: Card) -> Control:
	if p_card == null:
		return null
	var face: Control = _detached_face()
	if face == null:
		return null

	var glow: Control = face.get_node_or_null(MERGE_GLOW_PATH) as Control
	if glow != null:
		glow.hide()
	face.add_theme_stylebox_override("panel", face_style())
	face.custom_minimum_size = CardSurfaceRig.CARD_SIZE
	set_passthrough(face)
	paint_face(face, p_card)
	return face


## Republishes one face from its model: the value line, the gold stars and the parity word.
## @param face   - a `Bounds/HoverVisual` subtree, from Scenes/Cards/CardUI.tscn
## @param p_card - the card to draw, left untouched
static func paint_face(face: Control, p_card: Card) -> void:
	if face == null or p_card == null:
		return
	var value_label: Label = face.get_node_or_null(VALUE_LABEL_PATH) as Label
	if value_label != null:
		value_label.text = value_text(p_card)
	_build_icons(face, p_card)


## The frame every card face wears, from one set of numbers.
static func face_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = FRAME_BG_COLOR
	box.border_width_left = FRAME_BORDER_WIDTH
	box.border_width_top = FRAME_BORDER_WIDTH
	box.border_width_right = FRAME_BORDER_WIDTH
	box.border_width_bottom = FRAME_BORDER_WIDTH
	box.border_color = FRAME_BORDER_COLOR
	box.corner_radius_top_left = FRAME_CORNER_RADIUS
	box.corner_radius_top_right = FRAME_CORNER_RADIUS
	box.corner_radius_bottom_left = FRAME_CORNER_RADIUS
	box.corner_radius_bottom_right = FRAME_CORNER_RADIUS
	return box


## The value line a face draws, e.g. `"6 MV"`.
static func value_text(p_card: Card) -> String:
	var suffix: String = VALUE_SUFFIX_PLAIN
	if p_card.is_double_merged:
		suffix = VALUE_SUFFIX_DOUBLE
	elif p_card.is_merged:
		suffix = VALUE_SUFFIX_MERGED
	return "%d %s" % [p_card.get_effective_value(), suffix]


## The star row a face draws: one gold star per merge level out of three.
static func star_text(p_card: Card) -> String:
	var star_count: int = 1
	if p_card.is_double_merged:
		star_count = 3
	elif p_card.is_merged:
		star_count = 2
	return STAR_TEXT_FILLED.repeat(star_count) + STAR_TEXT_EMPTY.repeat(3 - star_count)


## The parity word a face draws: the rule the card's value is read against.
static func parity_text(p_card: Card) -> String:
	return TAG_ODD if p_card.is_odd() else TAG_EVEN


## The colour that parity word is drawn in.
static func parity_color(p_card: Card) -> Color:
	return TAG_ODD_COLOR if p_card.is_odd() else TAG_EVEN_COLOR


## Makes a control and everything under it blind to the pointer, so a face drawn inside a
## widget never steals the press from the widget that owns the handler.
## @param control - the subtree to make transparent to input
static func set_passthrough(control: Control) -> void:
	if control == null:
		return
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in control.get_children():
		if child is Control:
			set_passthrough(child as Control)


## The same face, except the face itself keeps the pointer, so a tile in a list can own a
## hover of its own. `PASS` rather than `STOP` on purpose: the children ignore the pointer and
## the tile's own rect is the whole target, while a mouse wheel still reaches the scroll
## container the list sits in.
## @param control - the face to make hoverable
static func set_hoverable(control: Control) -> void:
	if control == null:
		return
	control.mouse_filter = Control.MOUSE_FILTER_PASS
	centre_pivot(control)
	if not control.resized.is_connected(centre_pivot.bind(control)):
		control.resized.connect(centre_pivot.bind(control))
	for child: Node in control.get_children():
		if child is Control:
			set_passthrough(child as Control)


## Puts the transform origin in the middle of the control, so a hover scales a face out from
## its own centre instead of pushing it up or sideways out of its slot.
## @param control - the control to re-centre
static func centre_pivot(control: Control) -> void:
	if control == null or not is_instance_valid(control):
		return
	control.pivot_offset = control.size * 0.5

#endregion


#region Private Methods
# Takes one face off a fresh copy of the card scene, then frees the shell around it. The face
# is detached from the node that actually holds it (`Bounds`): freeing the shell while the
# face is still its grandchild would free the face too, so it is handed over first.
static func _detached_face() -> Control:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var shell: Node = packed.instantiate()
	if shell == null:
		return null
	var holder: Node = shell.get_node_or_null(HOLDER_PATH)
	var face: Control = null
	if holder != null:
		face = holder.get_node_or_null("HoverVisual") as Control
		if face != null:
			holder.remove_child(face)
	shell.free()
	return face


static func _build_icons(face: Control, p_card: Card) -> void:
	var icon_row: HBoxContainer = face.get_node_or_null(ICON_ROW_PATH) as HBoxContainer
	if icon_row == null:
		return
	for child: Node in icon_row.get_children():
		child.queue_free()

	var stars_label := Label.new()
	stars_label.text = star_text(p_card)
	stars_label.add_theme_color_override("font_color", STAR_COLOR)
	stars_label.add_theme_font_size_override("font_size", STAR_FONT_SIZE)
	icon_row.add_child(stars_label)

	var parity_label := Label.new()
	parity_label.text = parity_text(p_card)
	parity_label.add_theme_color_override("font_color", parity_color(p_card))
	parity_label.add_theme_font_size_override("font_size", TAG_FONT_SIZE)
	icon_row.add_child(parity_label)
#endregion

