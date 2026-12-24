class_name KeywordTooltipStack
extends Control
## The glossary cards chained beside an open skill callout.
##
## One card per inspected term, stacked in reading order: the term the pointer is on first,
## then the term *that* definition mentions, and so on. The stack docks beside the callout on
## the side away from the anchor, flips to the other side when the window edge is closer than
## a card, and stops adding cards when the column would run off the bottom - the same
## flip-to-fit rule the callout uses, because the two surfaces are read together.
##
## Nothing is listed up front any more: the callout links its own terms, and a card appears
## only for the one under the pointer. The bodies are linked too, so a definition can be
## followed one hop further without leaving the panel.
##
## The stack itself ignores the pointer, so the hover that opened it is never taken by the
## empty space between cards (GDTest/HudTooltipTest.gd holds that); only a card's body takes
## it, and only while `set_interactive(true)` says the player is inspecting.
##
## Built in code and mounted on the tooltip layer, never authored in a .tscn: the cards
## are data - a title, a body and an accent - so the layout is one builder rather than a
## scene the data has to be pushed into.

#region Signals
## The pointer landed on a linked term inside one of the cards, `depth` hops from the skill.
signal keyword_hover_started(keyword_id: String, depth: int)
## The pointer left that term.
signal keyword_hover_ended(keyword_id: String, depth: int)
## That term was clicked or tapped.
signal keyword_clicked(keyword_id: String, depth: int)
#endregion

#region Constants
const CARD_WIDTH: float = 236.0
const MIN_CARD_HEIGHT: float = 44.0
const CARD_SEPARATION: float = 6.0
## Space between the callout's visible panel edge and the stack, in canvas pixels. Wider
## than the 8 px the callout leaves its own anchor: two borders 8 px apart still read as
## one smeared edge at 720p.
const GAP_FROM_CALLOUT: float = 12.0
## The stack is kept this far inside the window's edge, matching the callout's own margin.
const SCREEN_MARGIN: float = 12.0
const PAD_X: int = 10
const PAD_Y: int = 8
const TITLE_FONT_SIZE: int = 13
const BODY_FONT_SIZE: int = 12
const LINE_SEPARATION: int = 2
const ICON_SIZE: int = 16
const FADE_TIME: float = 0.09
## The card wears the unit frame's own geometry - square corners, one soft shadow - and spends
## its term's ink on a stripe down the left edge rather than on a rim, so a chained definition
## reads as that frame's child instead of a neon rectangle pasted beside it.
const CARD_RADIUS: int = 0
const STRIPE_WIDTH: int = 3
## The stripe never touches its own text, or the two read as one smeared edge.
const STRIPE_GAP: int = 3
## The prose column, already inset by the stripe, so the card's own width is what it claims.
const BODY_WIDTH: float = CARD_WIDTH - float(PAD_X * 2 + STRIPE_WIDTH + STRIPE_GAP)
const RIM_COLOR: Color = Color(1.0, 1.0, 1.0, 0.13)
const CARD_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.42)
## A card's halo is a step under the frame's own, so a chained definition reads as a layer on the
## slab rather than a second slab beside it.
const CARD_SHADOW_SIZE: int = 6
## A debuff's card frame is amethyst, a buff's emerald, so the two read as the badge strip
## beside the portrait does.
const DEBUFF_INK: Color = Color(0.75, 0.52, 0.98)
const BUFF_INK: Color = Color(0.43, 0.91, 0.72)
const TITLE_COLOR: Color = Color(0.86, 0.92, 1.0)
const BODY_COLOR: Color = Color(0.80, 0.85, 0.93)
const TITLE_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)
const BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)
## The unit frame's plum-slate surface, so an open inspector and the card it opened share one
## material rather than two dialects of dark.
const PANEL_COLOR: Color = Color(0.078, 0.072, 0.102, 0.97)
const PANEL_COLOR_CONTRAST: Color = Color(0.05, 0.05, 0.07, 1.0)
#endregion

#region Public Variables
## Resolves a card's glyph. Optional: a stack with no catalog still draws its text.
var icon_catalog: TooltipIconCatalog
#endregion

#region Private Variables
var _column: VBoxContainer
var _fade_tween: Tween
var _card_count: int = 0
var _interactive: bool = false
var _shown_ids: PackedStringArray = PackedStringArray()
#endregion


#region Lifecycle Methods
func _init() -> void:
	# The stack describes whatever is under the pointer; it must never take that pointer.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_column = VBoxContainer.new()
	_column.name = "KeywordCards"
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", int(CARD_SEPARATION))
	add_child(_column)
#endregion


#region Public Methods
## Draws one card per entry of `cards`, docked beside `callout_rect`.
## @param cards           - entries from KeywordGlossary.collect()
## @param callout_rect    - the rect the open callout covers
## @param callout_on_right - true when the callout sits right of its anchor, so the stack
##                           belongs on its far side
## @return how many cards are on screen (0 closes the stack)
func show_keywords(cards: Array, callout_rect: Rect2, callout_on_right: bool) -> int:
	_clear_cards()
	if cards.is_empty():
		hide_keywords()
		return 0

	visible = true
	modulate.a = 0.0
	for raw: Variant in cards:
		if not (raw is Dictionary):
			continue
		var card: Dictionary = raw
		_column.add_child(_build_card(card))
		_card_count += 1
		_shown_ids.append(str(card.get("id", "")))

	if _card_count == 0:
		hide_keywords()
		return 0

	size = Vector2(CARD_WIDTH, maxf(MIN_CARD_HEIGHT, _column.get_combined_minimum_size().y))
	_column.size = size
	_place(callout_rect, callout_on_right)
	_open()
	return _card_count


## Takes the stack off screen and frees its cards, so the next hover starts clean.
func hide_keywords() -> void:
	_kill_tween()
	visible = false
	_clear_cards()


## Whether the stack is on screen right now.
func is_open() -> bool:
	return visible && _card_count > 0


## How many cards the open stack is showing.
func card_count() -> int:
	return _card_count


## The term ids the open stack is showing, in reading order.
func showing_ids() -> PackedStringArray:
	return _shown_ids.duplicate()


## Lets the cards take the pointer so a term inside a definition can be hovered or tapped.
## Off while the stack is hidden, and off for the whole of a card drag.
func set_interactive(enabled: bool) -> void:
	_interactive = enabled
	for child: Node in _column.get_children():
		var body: RichTextLabel = _body_of(child)
		if body != null:
			body.mouse_filter = (
				Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
			)


## The rect the open stack covers, so a pointer test can ask whether the callout's card is
## under the hand without reaching into the node tree.
func get_stack_rect() -> Rect2:
	return Rect2(position, size)
#endregion


#region Private Methods
func _build_card(card: Dictionary) -> Control:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(CARD_WIDTH, MIN_CARD_HEIGHT)
	frame.add_theme_stylebox_override("panel", _card_style(card))

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", LINE_SEPARATION)
	frame.add_child(box)
	box.add_child(_build_title_row(card))
	box.add_child(_build_body(card))
	return frame


# CARD: the frame's material, square, with the term's ink spent on a left stripe instead of a rim.
func _card_style(card: Dictionary) -> StyleBoxFlat:
	var high_contrast: bool = AccessibilityProfile.high_contrast_text
	var accent: Color = _accent_of(card)
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL_COLOR_CONTRAST if high_contrast else PANEL_COLOR
	box.border_width_left = STRIPE_WIDTH
	box.border_color = RIM_COLOR if high_contrast else Color(accent.r, accent.g, accent.b, 0.85)
	box.set_corner_radius_all(CARD_RADIUS)
	box.shadow_color = CARD_SHADOW
	box.shadow_size = CARD_SHADOW_SIZE
	box.shadow_offset = Vector2(0.0, 1.0)
	box.content_margin_left = float(PAD_X + STRIPE_WIDTH + STRIPE_GAP)
	box.content_margin_right = float(PAD_X)
	box.content_margin_top = float(PAD_Y)
	box.content_margin_bottom = float(PAD_Y)
	return box


func _build_title_row(card: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)

	var texture: Texture2D = _icon_texture(card)
	if texture != null:
		var icon := TextureRect.new()
		icon.texture = texture
		icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)

	var title := Label.new()
	title.text = str(card.get("title", ""))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	title.add_theme_color_override(
		"font_color",
		TITLE_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else _accent_of(card)
	)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(title)
	return row


func _build_body(card: Dictionary) -> RichTextLabel:
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(BODY_WIDTH, 0.0)
	body.meta_underlined = false
	body.add_theme_font_size_override("normal_font_size", BODY_FONT_SIZE)
	body.add_theme_font_size_override("bold_font_size", BODY_FONT_SIZE)
	body.add_theme_constant_override("line_separation", LINE_SEPARATION)
	body.add_theme_color_override(
		"default_color",
		BODY_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else BODY_COLOR
	)
	body.text = KeywordGlossary.linkify(str(card.get("body", "")))
	body.mouse_filter = (
		Control.MOUSE_FILTER_STOP if _interactive else Control.MOUSE_FILTER_IGNORE
	)
	var depth: int = _int_of(card, "depth")
	body.meta_hover_started.connect(_on_meta_hover_started.bind(depth))
	body.meta_hover_ended.connect(_on_meta_hover_ended.bind(depth))
	body.meta_clicked.connect(_on_meta_clicked.bind(depth))
	return body


func _accent_of(card: Dictionary) -> Color:
	var raw: Variant = card.get("accent", null)
	if raw is Color:
		var accent: Color = raw
		return accent
	return DEBUFF_INK if _flag_of(card, "is_debuff") else BUFF_INK


func _flag_of(card: Dictionary, key: String) -> bool:
	var raw: Variant = card.get(key, false)
	if raw is bool:
		var flag: bool = raw
		return flag
	return false


func _int_of(card: Dictionary, key: String) -> int:
	var raw: Variant = card.get(key, 0)
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0


func _body_of(card_root: Node) -> RichTextLabel:
	for node: Node in card_root.find_children("*", "RichTextLabel", true, false):
		return node as RichTextLabel
	return null


func _icon_texture(card: Dictionary) -> Texture2D:
	if icon_catalog == null:
		return null
	var entry: TooltipIconEntry = icon_catalog.find_entry(str(card.get("icon_id", "")))
	return null if entry == null else entry.icon


# PLACE: away from anchor first, toward window if no room; never cover the unit.
func _place(callout_rect: Rect2, callout_on_right: bool) -> void:
	var area: Vector2 = get_viewport_rect().size
	var right_x: float = callout_rect.end.x + GAP_FROM_CALLOUT
	var left_x: float = callout_rect.position.x - GAP_FROM_CALLOUT - size.x
	var x: float = right_x if callout_on_right else left_x
	var room_right: float = area.x - SCREEN_MARGIN - right_x
	var room_left: float = callout_rect.position.x - GAP_FROM_CALLOUT - SCREEN_MARGIN
	if callout_on_right and room_right < size.x and room_left >= size.x:
		x = left_x
	elif not callout_on_right and room_left < size.x and room_right >= size.x:
		x = right_x
	x = clampf(x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.x - size.x - SCREEN_MARGIN))
	var y: float = clampf(
		callout_rect.position.y, SCREEN_MARGIN,
		maxf(SCREEN_MARGIN, area.y - size.y - SCREEN_MARGIN)
	)
	position = Vector2(x, y)


func _open() -> void:
	_kill_tween()
	visible = true
	modulate.a = 1.0
	if AccessibilityProfile.reduced_motion:
		return
	modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		self, "modulate:a", 1.0, AccessibilityProfile.motion_duration(FADE_TIME)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _clear_cards() -> void:
	_card_count = 0
	_shown_ids = PackedStringArray()
	if _column == null:
		return
	for child: Node in _column.get_children():
		_column.remove_child(child)
		child.queue_free()


func _kill_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func _on_meta_hover_started(meta: Variant, depth: int) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_hover_started.emit(id, depth)


func _on_meta_hover_ended(meta: Variant, depth: int) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_hover_ended.emit(id, depth)


func _on_meta_clicked(meta: Variant, depth: int) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_clicked.emit(id, depth)
#endregion
