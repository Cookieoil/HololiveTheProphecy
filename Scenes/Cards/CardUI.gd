class_name CardUI
extends PanelContainer
## Visual representation of one Card in hand.
## Drag source (play / merge) and drop target (merge only).
##
## The card is rendered into an offscreen SubViewport and that texture is
## perspective-warped by a per-instance fake-3D shader (see
## res://Shaders/FakeCard3D.gdshader) while it is dealt in, so drawing reads as
## genuine 3D while the layout slot, hit box and hand ordering stay perfectly
## flat. A card that is resting in hand is never warped.

const DRAG_PREVIEW_SIZE: Vector2 = Vector2(100, 145)
const DRAG_PREVIEW_SCALE: float = 1.04
const DRAG_SOURCE_ALPHA: float = 0.0 # Hide the source card
const RETURN_TWEEN_TIME: float = 0.18
const RETURN_CANVAS_LAYER: int = 100
const PLACEHOLDER_ICON: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")

const HOVER_SCALE: float = CardAnimator.HOVER_SCALE
const HOVER_LIFT: float = CardAnimator.HOVER_LIFT
const HOVER_TWEEN_TIME: float = CardAnimator.HOVER_TWEEN_TIME
const HOVER_Z_INDEX: int = CardAnimator.HOVER_Z_INDEX

#region Fake-3D rig
## The card face's layout, borrowed from the rig that composites it (Scenes/Cards/CardSurfaceRig.gd),
## so the numbers a layout reads and the numbers the surface is built from are one set.
const CARD_SIZE: Vector2 = CardSurfaceRig.CARD_SIZE
const CARD_CORNER_RADIUS: float = CardSurfaceRig.CORNER_RADIUS
const CARD_PADDING: Vector2 = CardSurfaceRig.CARD_PADDING
const QUAD_SIZE: Vector2 = CardSurfaceRig.QUAD_SIZE
## Offscreen supersampling used only while the deal is in flight, so the text and
## borders stay crisp under the perspective warp. A resting card renders at the canvas's
## own density, which is what stops the face going soft on a bigger window or another monitor.
const RENDER_SUPERSAMPLE: float = 2.0
#endregion

#region Draw animation
## A drawn card is dealt in from beyond the right edge of the hand, hangs above
## its slot as it turns from back to front, then tucks into place: it never
## stops in the middle of the screen first. The numbers live in `CardDrawMotion`.
const DRAW_FLIGHT_TIME: float = CardDrawMotion.FLIGHT_TIME
const DRAW_REVEAL_FLIGHT_TIME: float = CardDrawMotion.REVEAL_FLIGHT_TIME
const DRAW_START_YAW: float = CardDrawMotion.START_YAW
const DRAW_START_PITCH: float = CardDrawMotion.START_PITCH
const DRAW_START_BANK: float = CardDrawMotion.START_BANK
const DRAW_START_SCALE: float = CardDrawMotion.START_SCALE
#endregion

#region Merge animation
const FORGE_PLATE_A: String = CardAnimator.FORGE_PLATE_A
const FORGE_PLATE_B: String = CardAnimator.FORGE_PLATE_B
const MERGE_CONVERGE_TIME: float = CardAnimator.MERGE_CONVERGE_TIME
const MERGE_FOLD_YAW: float = CardAnimator.MERGE_FOLD_YAW
const MERGE_FADE_FROM_YAW: float = CardAnimator.MERGE_FADE_FROM_YAW
#endregion

#region Card frame
## The frame every card wears, borrowed from the painter in Scenes/Cards/CardFace.gd: the hand
## and a pile list draw the same frame, so the numbers live in one place.
const CARD_BG_COLOR: Color = CardFace.FRAME_BG_COLOR
const CARD_BORDER_COLOR: Color = CardFace.FRAME_BORDER_COLOR
const CARD_BORDER_WIDTH: int = CardFace.FRAME_BORDER_WIDTH
const CARD_BOX_RADIUS: int = CardFace.FRAME_CORNER_RADIUS
#endregion

#region Card back
const CARD_BACK_LOGO: Texture2D = CardAnimator.CARD_BACK_LOGO
const CARD_BACK_LOGO_SIZE: float = CardAnimator.CARD_BACK_LOGO_SIZE
#endregion

@export var icon_catalog: CardIconCatalog

@export_group("Value Change Timing")
## How long the value label waits before it re-renders after a runtime value
## change (e.g. an enemy card debuff), mirroring the unit hit-reaction delay so
## the number lands slightly after the change instead of popping instantly.
@export_range(0.0, 3.0, 0.05) var value_change_delay: float = 0.35

var card: Card
var hand_bar: HandBar

var _slide_tween: Tween
var _hover_wanted: bool = false
var _pick_selectable: bool = false
var _flash_active: bool = false
var _flash_hostile: bool = false
var _keyboard_selected: bool = false

var _drag_in_progress: bool = false
var _is_consumed: bool = false
var _return_tween: Tween
var _return_layer: CanvasLayer
var _glow: OutlineGlow
var _value_tween: Tween
var _animator: CardAnimator = CardAnimator.new()

var _visual_root: Control
var _rig: CardSurfaceRig

@onready var hover_visual: PanelContainer = $Bounds/HoverVisual
@onready var icon_row: HBoxContainer = $Bounds/HoverVisual/Margin/VBox/IconRow
@onready var art: TextureRect = $Bounds/HoverVisual/Margin/VBox/Art
@onready var value_label: Label = $Bounds/HoverVisual/Margin/VBox/ValueLabel
@onready var merge_glow: Panel = $Bounds/HoverVisual/MergeGlow
@onready var bounds: Control = $Bounds


func _ready() -> void:
	clip_contents = false

	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	_style_card_panel()
	_style_merge_glow()
	_build_fake_3d_rig()
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_on_viewport_resized):
		viewport.size_changed.connect(_on_viewport_resized)

	if merge_glow != null:
		merge_glow.self_modulate.a = 0.0
		_glow = OutlineGlow.attach_to(_visual_root, CARD_CORNER_RADIUS, 13.0)

	_animator.bind(
		self, bounds, _visual_root, _rig.material, value_label, icon_row, _glow,
		_rig.set_multiplier, _refresh_glow, _restore_hover_if_wanted,
		_stop_hover_for_animation, _make_visual_copy, func() -> bool: return _is_consumed
	)

	CardFace.set_passthrough(_visual_root)
	CardFace.set_passthrough(hover_visual)

	_animator.update_hover_pivot()
	_visual_root.resized.connect(_animator.update_hover_pivot)

	mouse_entered.connect(_on_card_mouse_entered)
	mouse_exited.connect(_on_card_mouse_exited)

	if EventBus.has_signal("card_value_changed"):
		EventBus.card_value_changed.connect(_on_card_value_changed)


func _process(_delta: float) -> void:
	if not _pick_selectable and merge_glow and merge_glow.visible:
		if not get_viewport().gui_is_dragging() \
				or not get_global_rect().has_point(get_global_mouse_position()):
			merge_glow.visible = false

	_refresh_glow()


func _refresh_glow() -> void:
	if _glow == null or merge_glow == null:
		return
	if _pick_selectable or _flash_active or _keyboard_selected:
		var flash_preset: OutlineGlow.Preset = (
			OutlineGlow.Preset.THREAT_CRIMSON if _flash_hostile
			else OutlineGlow.Preset.RUNETERRA_BLUE
		)
		_glow.set_active(true, flash_preset)
	elif merge_glow.visible:
		_glow.set_active(true, OutlineGlow.Preset.ARCANE_GOLD)
	else:
		_glow.set_active(false)


## Highlights this card while the game is asking the player to choose cards in
## hand. HandBar calls this for every candidate; candidates that have already
## been picked are switched back off so the remaining ones keep glowing.
func set_pick_selectable(active: bool) -> void:
	_pick_selectable = active
	if merge_glow != null:
		merge_glow.visible = active
	_refresh_glow()


## Lights this card while the keyboard is holding it (HandBar's
## `set_keyboard_selection`). Deliberately a separate flag from the pick prompt's
## highlight, so the two can never switch each other off.
func set_keyboard_selected(active: bool) -> void:
	_keyboard_selected = active
	_refresh_glow()


## Highlights this card while the game shows which cards it picked on its own
## (auto_top_n / auto_highest). HandBar times the flash and clears it again.
## `hostile` is passed when an enemy caused the change so the card flashes red
## (THREAT_CRIMSON) instead of the friendly blue.
func set_flash_active(active: bool, hostile: bool = false) -> void:
	_flash_active = active
	_flash_hostile = active and hostile
	_refresh_glow()


#region Consumed guard

## Permanently locks this card against further interaction. Called by HandBar
## immediately before the removal tween starts, so nothing (drag start, drop
## target, hover restore, return animation) can revive a dying card.
func mark_consumed() -> void:
	_is_consumed = true
	_hover_wanted = false
	# A dying card must never keep (or gain) a pick highlight while it collapses.
	_pick_selectable = false
	_flash_active = false
	_flash_hostile = false
	if merge_glow != null:
		merge_glow.visible = false
	_refresh_glow()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stop_hover_for_animation(true)
	_stop_slide()
	_animator.cancel_on_consume()
	_cancel_return_animation(false)
	modulate.a = 0.0


func is_consumed() -> bool:
	return _is_consumed


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if _pick_selectable and mb != null \
			and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		var hb := _resolve_hand_bar()
		if hb != null:
			hb.card_clicked.emit(card)
		accept_event()


func _exit_tree() -> void:
	_stop_pose_tweens()
	_stop_slide()
	_animator.kill_merge_tween()

	if _value_tween != null and _value_tween.is_valid():
		_value_tween.kill()

	_value_tween = null

	_cancel_return_animation()


func _style_card_panel() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hover_visual.add_theme_stylebox_override("panel", CardFace.face_style())


## The frame this card is drawn with. The same one for every card: a merge is
## something a card has been through, not something that makes it a new object.
func frame_style() -> StyleBoxFlat:
	return hover_visual.get_theme_stylebox("panel") as StyleBoxFlat


func _style_merge_glow() -> void:
	if merge_glow == null:
		return

	var glow_box := StyleBoxFlat.new()
	glow_box.bg_color = Color(1.0, 0.85, 0.3, 0.18)
	glow_box.border_width_left = 3
	glow_box.border_width_top = 3
	glow_box.border_width_right = 3
	glow_box.border_width_bottom = 3
	glow_box.border_color = Color(1.0, 0.85, 0.3, 1.0)
	glow_box.corner_radius_top_left = 6
	glow_box.corner_radius_top_right = 6
	glow_box.corner_radius_bottom_left = 6
	glow_box.corner_radius_bottom_right = 6
	merge_glow.add_theme_stylebox_override("panel", glow_box)
#endregion

#region Fake-3D rig

func _build_fake_3d_rig() -> void:
	_visual_root = Control.new()
	_visual_root.name = "VisualRoot"
	_visual_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_visual_root.position = Vector2.ZERO
	_visual_root.size = CARD_SIZE
	bounds.add_child(_visual_root)

	_rig = CardSurfaceRig.new()
	_rig.build(_visual_root, hover_visual)

	var back_logo: Texture2D = CardAnimator.card_back_logo_texture()
	_rig.material.set_shader_parameter("back_logo", back_logo)
	_rig.material.set_shader_parameter("draw_logo", back_logo != null)
	_rig.material.set_shader_parameter("back_logo_size", CARD_BACK_LOGO_SIZE)
#endregion

#region Hover Animation

func _on_card_mouse_entered() -> void:
	_hover_wanted = true
	if _drag_in_progress or get_viewport().gui_is_dragging():
		return
	if is_drawing():
		return

	_animate_hover(true)


func _on_card_mouse_exited() -> void:
	_hover_wanted = false
	if _drag_in_progress or is_drawing():
		return

	_animate_hover(false)


func _animate_hover(active: bool) -> void:
	_animator.animate_hover(active)


func _reset_hover_immediate() -> void:
	_animator.reset_hover_immediate()
#endregion

#region Row layout

## Glides this card's layout slot to `target` (row-local), so the hand closes up
## or opens smoothly when another card leaves or arrives instead of snapping.
func slide_to(target: Vector2, duration: float) -> void:
	if _is_consumed or not is_inside_tree():
		return

	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()

	var from: Vector2 = position
	_slide_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_slide_tween.tween_method(
		func(weight: float) -> void:
			position = from.lerp(target, weight),
		0.0,
		1.0,
		AccessibilityProfile.motion_duration(duration)
	)


func _stop_slide() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = null


func _on_viewport_resized() -> void:
	if _rig != null:
		_rig.apply_density.call_deferred()
#endregion

#region Fake-3D draw animation

func is_drawing() -> bool:
	return _animator.is_drawing()


## Deals this card in from `start_offset`, after `delay` seconds, as card `stagger_index` of a
## deal `batch_total` cards wide. The light band spans that many, so a burst of draws lights
## the row as one roll instead of one stripe per card; 0 means "at least up to this card". A
## deal of one card wears no band at all, because a band is a sweep across a row.
func play_draw_animation(
	start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0, batch_total: int = 0
) -> void:
	_animator.play_draw(start_offset, delay, stagger_index, batch_total)


## Re-spans the deal's light for a batch that grew after this card started, so a burst of
## draws lights the row as one band instead of one per card.
func retarget_draw_batch(batch_total: int) -> void:
	_animator.retarget_draw_batch(batch_total)


func _finish_draw_immediate() -> void:
	_animator.finish_draw_immediate()


func _stop_pose_tweens() -> void:
	_animator.stop_draw_tween()
	_animator.kill_hover_tween()


func _stop_hover_for_animation(clear_wanted: bool = false) -> void:
	if clear_wanted:
		_hover_wanted = false
	_animator.kill_hover_tween()


func _restore_hover_if_wanted() -> void:
	if _hover_wanted and not _drag_in_progress and not get_viewport().gui_is_dragging():
		_animate_hover(true)


func _apply_draw_pose(t: float, start_offset: Vector2, stagger_index: int = 0) -> void:
	_animator.apply_draw_pose(t, start_offset, stagger_index)


static func _settle(x: float) -> float:
	return CardAnimator.settle(x)
#endregion

#region Merge animation

func is_merging() -> bool:
	return _animator.is_merging()


func centre() -> Vector2:
	return _animator.centre()


func make_merge_plate() -> ForgePlate:
	return _animator.make_merge_plate()


func play_merge_animation(
	plate_a: ForgePlate,
	plate_b: ForgePlate,
	start_centre_a: Vector2,
	start_centre_b: Vector2,
	start_scale_a: float
) -> void:
	_animator.play_merge(plate_a, plate_b, start_centre_a, start_centre_b, start_scale_a)


func _finish_merge_immediate() -> void:
	_animator.finish_merge_immediate()


func _mount_merge_plate(plate: ForgePlate, start_centre: Vector2, plate_name: String) -> void:
	_animator.mount_merge_plate(plate, start_centre, plate_name)


func _pose_converge(u: float) -> void:
	_animator.pose_converge(u)


static func _fold_visibility(yaw: float) -> float:
	return CardAnimator.fold_visibility(yaw)


func _pose_reveal(u: float) -> void:
	_animator.pose_reveal(u)


func _clear_merge_plates() -> void:
	_animator.clear_merge_plates()


#endregion


#region Card face

## Binds this widget to its model and repaints the face from it.
func setup(p_card: Card, p_hand_bar: HandBar = null) -> void:
	card = p_card
	hand_bar = p_hand_bar if p_hand_bar != null else _resolve_hand_bar()
	_refresh()


func _refresh() -> void:
	CardFace.paint_face(hover_visual, card)


#endregion

#region Drag source

func _get_drag_data(_at_position: Vector2) -> Variant:
	if card == null or _is_consumed or _drag_in_progress or _pick_selectable:
		return null

	var hb := _resolve_hand_bar()
	if hb == null:
		return null

	_finish_draw_immediate()
	_finish_merge_immediate()

	_cancel_return_animation()

	_reset_hover_immediate()

	_drag_in_progress = true

	set_drag_preview(_make_drag_preview())

	modulate.a = DRAG_SOURCE_ALPHA

	hb.drag_started.emit(card)
	return CardDrag.new(card, hb)


func _make_drag_preview() -> Control:
	# GODOT: root preview owns position; centred visual = child with -half-size offset.
	var preview_root := Control.new()
	preview_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var visual := _make_visual_copy()
	preview_root.add_child(visual)

	visual.position = -DRAG_PREVIEW_SIZE * 0.5
	visual.pivot_offset = DRAG_PREVIEW_SIZE * 0.5
	visual.scale = Vector2.ONE * DRAG_PREVIEW_SCALE

	return preview_root

func _make_visual_copy() -> PanelContainer:
	var visual := hover_visual.duplicate() as PanelContainer
	visual.name = "DragCardVisual"

	visual.set_anchors_preset(Control.PRESET_TOP_LEFT)
	visual.grow_horizontal = Control.GROW_DIRECTION_END
	visual.grow_vertical = Control.GROW_DIRECTION_END
	visual.size = DRAG_PREVIEW_SIZE
	visual.position = Vector2.ZERO
	visual.custom_minimum_size = DRAG_PREVIEW_SIZE
	visual.pivot_offset = DRAG_PREVIEW_SIZE * 0.5
	visual.modulate = Color.WHITE
	visual.self_modulate = Color.WHITE
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.z_index = 0

	var copied_merge := visual.get_node_or_null("MergeGlow") as Control
	if copied_merge != null:
		copied_merge.hide()

	CardFace.set_passthrough(visual)
	return visual
#endregion

#region Drag completion and cancellation

func _notification(what: int) -> void:
	if what != NOTIFICATION_DRAG_END:
		return

	if is_instance_valid(merge_glow):
		merge_glow.hide()

	if not _drag_in_progress:
		return

	_drag_in_progress = false

	if is_drag_successful():
		_cancel_return_animation(false)
		_restore_if_unconsumed.call_deferred()
	else:
		_animate_return_to_hand()

	var hb := _resolve_hand_bar()
	if hb != null and card != null:
		hb.drag_ended.emit(card)


func _restore_if_unconsumed() -> void:
	if _is_consumed or not is_inside_tree() or is_queued_for_deletion():
		return
	var hb := _resolve_hand_bar()
	var st: GameState = hb._get_game_state() if hb != null else null
	if st != null and st.hand.has(card):
		modulate.a = 1.0


func _cancel_return_animation(restore_alpha: bool = true) -> void:
	if _return_tween != null and _return_tween.is_valid():
		_return_tween.kill()
	_return_tween = null

	if is_instance_valid(_return_layer):
		_return_layer.queue_free()
	_return_layer = null

	if restore_alpha:
		modulate.a = 1.0


func _animate_return_to_hand() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		modulate.a = 1.0
		return

	var return_position: Vector2 = get_global_rect().position

	var layer := CanvasLayer.new()
	layer.layer = RETURN_CANVAS_LAYER
	get_tree().root.add_child(layer)

	var ghost := _make_visual_copy()
	layer.add_child(ghost)

	ghost.top_level = true
	ghost.z_index = 1000
	ghost.pivot_offset = DRAG_PREVIEW_SIZE * 0.5
	ghost.global_position = (
		get_global_mouse_position() - DRAG_PREVIEW_SIZE * 0.5
	)
	ghost.scale = Vector2.ONE * DRAG_PREVIEW_SCALE

	_return_layer = layer
	_return_tween = ghost.create_tween()
	_return_tween.set_ease(Tween.EASE_OUT)
	_return_tween.set_trans(Tween.TRANS_CUBIC)

	_return_tween.tween_property(
		ghost,
		"global_position",
		return_position,
		RETURN_TWEEN_TIME
	)
	_return_tween.parallel().tween_property(
		ghost,
		"scale",
		Vector2.ONE,
		RETURN_TWEEN_TIME
	)

	_return_tween.finished.connect(_on_return_finished.bind(layer))


func _on_return_finished(layer: CanvasLayer) -> void:
	if _return_layer == layer:
		_return_layer = null
		_return_tween = null
		modulate.a = 1.0
		if not get_viewport().gui_is_dragging() \
				and get_global_rect().has_point(get_global_mouse_position()):
			_animate_hover(true)

	if is_instance_valid(layer):
		layer.queue_free()
#endregion

#region Merge drop target

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var drag: CardDrag = null
	if data is CardDrag:
		drag = data
	if drag == null or drag.card == null or drag.card == card:
		merge_glow.visible = false
		return false

	var hb := _resolve_hand_bar()
	var valid: bool = false

	if hb != null:
		valid = hb.can_merge(drag.card, card)
	elif drag.source != null:
		valid = drag.source.can_merge(drag.card, card)
	else:
		valid = not card.is_double_merged and not drag.card.is_double_merged

	merge_glow.visible = valid
	return valid


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var drag: CardDrag = null
	if data is CardDrag:
		drag = data
	merge_glow.visible = false

	if drag == null or drag.card == null:
		return

	var hb := _resolve_hand_bar()
	if hb == null:
		hb = drag.source

	if hb != null:
		hb.note_merge_release(drag.card, global_position + _at_position)
		hb.merge_requested.emit(drag.card, card)


func _resolve_hand_bar() -> HandBar:
	if hand_bar != null and is_instance_valid(hand_bar):
		return hand_bar
	return null
#endregion

#region EventBus handlers

func _on_card_value_changed(changed_card: Card, old_value: int, new_value: int) -> void:
	if changed_card == null or changed_card != card or _is_consumed:
		return
	if old_value == new_value or not is_inside_tree():
		return

	if _value_tween != null and _value_tween.is_valid():
		_value_tween.kill()

	_value_tween = create_tween()
	_value_tween.tween_interval(value_change_delay)
	_value_tween.tween_callback(_refresh)
#endregion
