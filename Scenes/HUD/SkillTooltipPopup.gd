class_name SkillTooltipPopup
extends Control

## A term the player pointed at inside the body, so its card can be opened beside the callout.
signal keyword_hover_started(keyword_id: String)
## The pointer left that term; the card closes once the grace window runs out.
signal keyword_hover_ended(keyword_id: String)
## A term was clicked or tapped, which is how the same card is reached without a hover.
signal keyword_clicked(keyword_id: String)

const CARD_WIDTH: float = 310.0
const MIN_CARD_HEIGHT: float = 88.0
const ARROW_SIZE: float = 11.0
const PAD_X: int = 14
const PAD_Y: int = 11
const SCREEN_MARGIN: float = 12.0
## Temporary toggle: category icon row in the tooltip header.
const SHOW_CATEGORY_ICONS: bool = false

## Shipped text colours. Kept as constants so the high-contrast pair below reads as a
## deliberate second palette rather than a stray literal.
const NORMAL_SUBTITLE: Color = Color(0.75, 0.80, 0.90)
const NORMAL_BODY: Color = Color(0.93, 0.95, 0.98)
const HIGH_CONTRAST_SUBTITLE: Color = Color(0.60, 0.96, 1.00)
const HIGH_CONTRAST_BODY: Color = Color(1.00, 1.00, 1.00)
## The slate's own alpha, lifted to fully opaque for a high-contrast reader so the
## board behind the callout cannot tint the text.
const PANEL_ALPHA: float = 0.97
const PANEL_ALPHA_HIGH_CONTRAST: float = 1.0

var icon_catalog: CardIconCatalog

var _accent_color: Color = Color(0.49, 0.83, 0.99)
var _arrow_on_left: bool = true
var _arrow_local_y: float = 40.0
var _open_tween: Tween
# Where the callout comes to rest. The open slide starts 7 px short of it and runs for
# 0.11 s, while the chained stack is placed on the opening frame, so this is the only
# position a second slab can dock against without ending up inside the border.
var _target_position: Vector2 = Vector2.ZERO

var _margin: MarginContainer
var _vbox: VBoxContainer
var _header_label: Label
var _icons_box: HBoxContainer
var _subtitle_label: Label
var _body_rtl: RichTextLabel
var _footer_sep: ColorRect
var _footer_rtl: RichTextLabel
var _locked: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	custom_minimum_size = Vector2(CARD_WIDTH, MIN_CARD_HEIGHT)
	size = Vector2(CARD_WIDTH, MIN_CARD_HEIGHT)
	_build_ui()


func _build_ui() -> void:
	_margin = MarginContainer.new()
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	# Anchored rather than full-rect: `show_callout` states the callout's own size, which a
	# full-rect child would have overridden on the next resize (the engine warns about it).
	_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var content_w: float = _apply_side_margins()

	_vbox = VBoxContainer.new()
	_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vbox.add_theme_constant_override("separation", 5)
	_margin.add_child(_vbox)

	_vbox.add_child(_build_header_row())
	_vbox.add_child(_build_subtitle(content_w))
	_vbox.add_child(_make_separator(0.14))
	_vbox.add_child(_build_body(content_w))
	_footer_sep = _make_separator(0.10)
	_vbox.add_child(_footer_sep)
	_vbox.add_child(_build_footer(content_w))


# The title row: the skill's name on the left, the (currently off) category icons on the
# right, so a header never has to be re-laid out when the icons come back.
func _build_header_row() -> HBoxContainer:
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 8)

	_header_label = Label.new()
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.add_theme_font_size_override("font_size", 14)
	_header_label.add_theme_color_override("font_color", Color.WHITE)
	_header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(_header_label)

	_icons_box = HBoxContainer.new()
	_icons_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icons_box.add_theme_constant_override("separation", 4)
	_icons_box.visible = SHOW_CATEGORY_ICONS
	top_row.add_child(_icons_box)
	return top_row


func _build_subtitle(content_w: float) -> Label:
	_subtitle_label = Label.new()
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.custom_minimum_size = Vector2(content_w, 0.0)
	_subtitle_label.size = Vector2(content_w, 0.0)
	_subtitle_label.add_theme_font_size_override("font_size", 12)
	_subtitle_label.add_theme_color_override("font_color", NORMAL_SUBTITLE)
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return _subtitle_label


func _make_separator(alpha: float) -> ColorRect:
	var separator: ColorRect = ColorRect.new()
	separator.custom_minimum_size = Vector2(0, 1)
	separator.color = Color(1.0, 1.0, 1.0, alpha)
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return separator


func _build_body(content_w: float) -> RichTextLabel:
	_body_rtl = RichTextLabel.new()
	_body_rtl.bbcode_enabled = true
	_body_rtl.fit_content = true
	_body_rtl.scroll_active = false
	_body_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_rtl.custom_minimum_size = Vector2(content_w, 0.0)
	_body_rtl.size = Vector2(content_w, 0.0)
	_body_rtl.add_theme_font_size_override("normal_font_size", 13)
	_body_rtl.add_theme_font_size_override("bold_font_size", 14)
	# Inline keyword icons ([img]) need a little vertical breathing room so the 16px glyph
	# never touches the line above.
	_body_rtl.add_theme_constant_override("line_separation", 3)
	_body_rtl.add_theme_color_override("default_color", NORMAL_BODY)
	_body_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The body is the only surface that carries links, so it is the only one that ever asks
	# for the pointer - and only while `set_interactive(true)` says the callout is inspectable.
	_body_rtl.meta_hover_started.connect(_on_meta_hover_started)
	_body_rtl.meta_hover_ended.connect(_on_meta_hover_ended)
	_body_rtl.meta_clicked.connect(_on_meta_clicked)
	return _body_rtl


func _build_footer(content_w: float) -> RichTextLabel:
	_footer_rtl = RichTextLabel.new()
	_footer_rtl.bbcode_enabled = true
	_footer_rtl.fit_content = true
	_footer_rtl.scroll_active = false
	_footer_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_rtl.custom_minimum_size = Vector2(content_w, 0.0)
	_footer_rtl.size = Vector2(content_w, 0.0)
	_footer_rtl.add_theme_font_size_override("normal_font_size", 12)
	_footer_rtl.add_theme_font_size_override("bold_font_size", 12)
	_footer_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return _footer_rtl


func _apply_side_margins() -> float:
	var left_pad := PAD_X + (int(ARROW_SIZE) if _arrow_on_left else 0)
	var right_pad := PAD_X + (0 if _arrow_on_left else int(ARROW_SIZE))
	if _margin != null:
		_margin.add_theme_constant_override("margin_left", left_pad)
		_margin.add_theme_constant_override("margin_right", right_pad)
		_margin.add_theme_constant_override("margin_top", PAD_Y)
		_margin.add_theme_constant_override("margin_bottom", PAD_Y)
	return CARD_WIDTH - float(left_pad + right_pad)


func _sync_wrap_widths(content_w: float) -> void:
	for ctrl: Control in [_subtitle_label, _body_rtl, _footer_rtl]:
		if ctrl == null:
			continue
		ctrl.custom_minimum_size.x = content_w
		if absf(ctrl.size.x - content_w) > 0.5:
			ctrl.size.x = content_w


func show_callout(data: Dictionary, anchor_rect: Rect2) -> void:
	if data.is_empty():
		hide_callout()
		return

	var vp_size := get_viewport_rect().size
	# Place callout to the right of anchor if it fits; flip left near right edge
	var space_right := vp_size.x - anchor_rect.end.x - SCREEN_MARGIN
	_arrow_on_left = space_right >= (CARD_WIDTH + 10.0)
	var content_w := _apply_side_margins()
	_sync_wrap_widths(content_w)

	_accent_color = data.get("accent", Color(0.49, 0.83, 0.99))
	_header_label.text = str(data.get("header", ""))
	_apply_text_contrast()

	var sub := str(data.get("subtitle", ""))
	_subtitle_label.text = sub
	_subtitle_label.visible = sub != ""

	_body_rtl.text = str(data.get("body", ""))

	var foot := str(data.get("footer", ""))
	var has_foot := foot != ""
	_footer_rtl.text = foot
	_footer_rtl.visible = has_foot
	_footer_sep.visible = has_foot

	var categories_val: PackedStringArray = data.get("categories", PackedStringArray())
	_rebuild_category_icons(categories_val)

	# Make visible before measuring so Container sorting is active on the very first hover
	var was_visible := visible
	if not was_visible:
		size = Vector2(CARD_WIDTH, MIN_CARD_HEIGHT)
		visible = true

	var min_sz := _margin.get_combined_minimum_size()
	var final_size := Vector2(CARD_WIDTH, maxf(MIN_CARD_HEIGHT, ceilf(min_sz.y)))
	size = final_size
	_margin.size = final_size

	var target_x := anchor_rect.end.x + 8.0 if _arrow_on_left else anchor_rect.position.x - size.x - 8.0
	target_x = clampf(target_x, SCREEN_MARGIN, vp_size.x - size.x - SCREEN_MARGIN)

	var anchor_mid_y := anchor_rect.get_center().y
	var target_y := clampf(anchor_mid_y - size.y * 0.38, SCREEN_MARGIN, vp_size.y - size.y - SCREEN_MARGIN)
	_arrow_local_y = clampf(anchor_mid_y - target_y, 20.0, size.y - 20.0)
	_target_position = Vector2(target_x, target_y)

	queue_redraw()

	if not was_visible and not AccessibilityProfile.reduced_motion:
		_kill_open_tween()
		var slide_offset := -7.0 if _arrow_on_left else 7.0
		position = Vector2(target_x + slide_offset, target_y)
		modulate.a = 0.0
		_open_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_open_tween.tween_property(self, "position", Vector2(target_x, target_y), 0.11)
		_open_tween.tween_property(self, "modulate:a", 1.0, 0.10)
	else:
		_kill_open_tween()
		position = Vector2(target_x, target_y)
		modulate.a = 1.0


func hide_callout() -> void:
	_kill_open_tween()
	visible = false
	set_interactive(false)
	set_locked_visual(false)


## Lets the callout take the pointer so a linked term can be hovered or tapped.
##
## Off while the callout is hidden, and off for the whole of a card drag: the drag holds the
## button down and is aimed at a drop target, so nothing here may swallow that click.
func set_interactive(enabled: bool) -> void:
	if _body_rtl != null:
		_body_rtl.mouse_filter = (
			Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
		)


## Marks the callout as pinned. A player who tapped to lock it needs to see that it will
## stay on screen until they tap outside, which a frame drawn identically to the hovered one
## cannot say.
func set_locked_visual(locked: bool) -> void:
	if _locked == locked:
		return
	_locked = locked
	queue_redraw()


## Whether the callout is pinned right now.
func is_locked() -> bool:
	return _locked


## Whether the body currently takes the pointer. False while the callout is hidden and for the
## whole of a card drag, and a test reads it to prove a drop is never blocked by the panel.
func is_interactive() -> bool:
	return _body_rtl != null and _body_rtl.mouse_filter != Control.MOUSE_FILTER_IGNORE


## True while `point` is over the words themselves. A linked term only exists inside them, so this
## is what tells a reader that has wandered off the prose from one still on it - the label's own
## `meta_hover_ended` never arrives for a tap, or for a pointer that left it entirely.
func is_pointer_on_body(point: Vector2) -> bool:
	if not is_interactive() or not _body_rtl.is_visible_in_tree():
		return false
	return _body_rtl.get_global_rect().has_point(point)


## The rect the callout settles on, so a second slab (the chained keyword stack) can dock
## beside it instead of guessing the same geometry.
##
## Not a live `get_global_rect()`: the open slide starts 7 px short of the rest position
## while the stack is placed on that same frame, so a live rect reports the mid-slide
## geometry and the two borders end up a pixel apart once the slide lands. The box is the
## control's, beak included - the beak is the outermost ink on the anchor side, and a
## stack that flipped onto that side has to clear the beak rather than the panel behind it.
func get_callout_rect() -> Rect2:
	return Rect2(_target_position, size)


## True while the callout sits to the right of its anchor, i.e. its beak is on the left
## edge and anything chained to it belongs on the right.
func is_arrow_on_left() -> bool:
	return _arrow_on_left


# One palette for the whole callout, so the four text surfaces can never disagree
# about whether the player asked for high-contrast text. The footer carries no shipped
# override, so it is handed one only while the option is on and dropped again after.
func _apply_text_contrast() -> void:
	var high_contrast: bool = AccessibilityProfile.high_contrast_text
	_header_label.add_theme_color_override(
		"font_color",
		_accent_color.lightened(0.55) if high_contrast else _accent_color.lightened(0.25)
	)
	_subtitle_label.add_theme_color_override(
		"font_color", HIGH_CONTRAST_SUBTITLE if high_contrast else NORMAL_SUBTITLE
	)
	_body_rtl.add_theme_color_override(
		"default_color", HIGH_CONTRAST_BODY if high_contrast else NORMAL_BODY
	)
	if high_contrast:
		_footer_rtl.add_theme_color_override("default_color", HIGH_CONTRAST_SUBTITLE)
	else:
		_footer_rtl.remove_theme_color_override("default_color")


func _kill_open_tween() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	_open_tween = null


func _panel_alpha() -> float:
	return PANEL_ALPHA_HIGH_CONTRAST if AccessibilityProfile.high_contrast_text else PANEL_ALPHA


func _rebuild_category_icons(categories: PackedStringArray) -> void:
	for c in _icons_box.get_children():
		_icons_box.remove_child(c)
		c.queue_free()
	if not SHOW_CATEGORY_ICONS:
		return
	if icon_catalog == null:
		return
	for cat in categories:
		var tex := icon_catalog.get_icon(cat)
		if tex == null:
			continue
		var rect := TextureRect.new()
		rect.texture = tex
		rect.custom_minimum_size = Vector2(16, 16)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icons_box.add_child(rect)


func _draw() -> void:
	var box_x := ARROW_SIZE if _arrow_on_left else 0.0
	var box_w := size.x - ARROW_SIZE
	var box_rect := Rect2(box_x, 0.0, box_w, size.y)

	draw_rect(Rect2(box_rect.position + Vector2(0, 5), box_rect.size), Color(0, 0, 0, 0.48), true)

	# Main slate panel + subtle top accent bar
	var bg_col := Color(0.08, 0.09, 0.13, _panel_alpha())
	draw_rect(box_rect, bg_col, true)
	draw_rect(Rect2(box_rect.position, Vector2(box_rect.size.x, 3.0)), _accent_color, true)
	draw_rect(box_rect.grow(-1.0), Color(1.0, 1.0, 1.0, 0.06), false, 1.0)
	draw_rect(box_rect, _accent_color * Color(1, 1, 1, 0.85), false, 1.5)

	# Pinned: a heavier frame and a dot on the header bar, so a callout the player locked
	# cannot be mistaken for one that a pointer happens to be resting on.
	if _locked:
		draw_rect(box_rect, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.95), false, 2.5)
		var pin := Vector2(box_rect.end.x - 10.0, 9.0)
		draw_circle(pin, 3.2, _accent_color)
		draw_arc(pin, 5.0, 0.0, TAU, 18, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.75), 1.2, true)

	# Pointer beak facing the hovered unit / card / dice / orb
	var ay := _arrow_local_y
	if _arrow_on_left:
		var tri := PackedVector2Array([
			Vector2(0.0, ay),
			Vector2(box_x + 1.0, ay - 8.5),
			Vector2(box_x + 1.0, ay + 8.5),
		])
		draw_colored_polygon(tri, bg_col)
		draw_line(Vector2(box_x, ay - 8.5), Vector2(0.0, ay), _accent_color, 1.6, true)
		draw_line(Vector2(0.0, ay), Vector2(box_x, ay + 8.5), _accent_color, 1.6, true)
	else:
		var rx := box_rect.end.x
		var tri := PackedVector2Array([
			Vector2(size.x, ay),
			Vector2(rx - 1.0, ay - 8.5),
			Vector2(rx - 1.0, ay + 8.5),
		])
		draw_colored_polygon(tri, bg_col)
		draw_line(Vector2(rx, ay - 8.5), Vector2(size.x, ay), _accent_color, 1.6, true)
		draw_line(Vector2(size.x, ay), Vector2(rx, ay + 8.5), _accent_color, 1.6, true)


func _on_meta_hover_started(meta: Variant) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_hover_started.emit(id)


func _on_meta_hover_ended(meta: Variant) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_hover_ended.emit(id)


func _on_meta_clicked(meta: Variant) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_clicked.emit(id)
