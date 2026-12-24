class_name CardAnimator
extends RefCounted
## Owns the fake-3D deal flight and the two-card merge choreography for one `CardUI`.
##
## Extracted from `Scenes/Cards/CardUI.gd` so the card widget stays focused on layout,
## drag-and-drop and model binding while all off-grid pose math, `ForgePlate` lifecycle,
## and spring/Bezier curves live in one self-contained helper.

#region Constants
const CARD_SIZE: Vector2 = Vector2(100, 145)
const RENDER_SUPERSAMPLE: float = 2.0

const DRAW_FLIGHT_TIME: float = 0.28
## A lone draw is the turn's whole reward, so it takes the longer flight instead
## of a pause; the cards of a batch ripple past each other behind it.
const DRAW_REVEAL_FLIGHT_TIME: float = 0.34
## The flip lands this far into the flight and the last fifth is the lock, so the
## card is already face up while it is still travelling into its slot.
const DRAW_FLIP_END: float = 0.82
## Exponents above 1 hold the back to the viewer early and whip the face round
## late, which is what gives the turn a snap instead of a constant rotation.
const DRAW_FLIP_POWER: float = 1.65
const DRAW_DETENT_START: float = 0.80
## Yaw the lock leans past flat before it holds. One half-sine, so the card stops
## dead instead of bouncing the way a damped spring does.
const DRAW_DETENT_OVERSHOOT: float = -2.5
## The tuck's control point: a low taper across the hand rather than an apex the
## card hangs under, which is what made the old deal read as a balloon let go.
const DRAW_ARC_BASE: float = 52.0
const DRAW_ARC_STEP: float = 8.0
const DRAW_HERO_ARC_LIFT: float = 14.0
const DRAW_ARC_SWING: float = 0.28
const DRAW_START_YAW: float = 174.0
const DRAW_START_PITCH: float = -14.0
const DRAW_START_BANK: float = 12.0
const DRAW_START_SCALE: float = 0.86
## The featured card sits a hair larger at the crest of its arc. The scale stays
## isotropic at every frame: a lacquered card bends the light, never its outline.
const DRAW_HERO_SCALE_GAIN: float = 0.03
const DRAW_FADE_IN: float = 0.08
## How steeply the drama falls off along a deal: the first card gets the full
## arc, the cards behind it tuck in tighter so a full hand still lands on beat.
const DRAW_DRAMA_FALLOFF: float = 0.3
const DRAW_Z_BASE: int = 30
## SYNC: FakeCard3D.gdshader's `glint_strength` default; a resting card gets it back.
const GLINT_BASE: float = 0.55
## The bevel flash the card catches while it passes edge on, gaussian over the
## yaw so it only exists for the instant the card is a blade.
const EDGE_FLARE_CENTRE: float = 90.0
const EDGE_FLARE_WIDTH: float = 18.0
const EDGE_FLARE_MAX: float = 0.85
## The printed face answers the flip with one blade of light, swept from before
## the top-left corner to past the bottom-right while the face is up.
const SWEEP_START: float = 0.56
const SWEEP_END: float = 0.98
const SWEEP_FROM: float = -0.35
const SWEEP_TO: float = 1.35
const SWEEP_MAX: float = 0.55
## A neighbour answers a landing beside it with a short shove along the row and
## settles back onto its slot.
const NUDGE_TIME: float = 0.11
const NUDGE_PUSH: float = 1.5

const FORGE_PLATE_A: String = "ForgePlateA"
const FORGE_PLATE_B: String = "ForgePlateB"
const MERGE_CONVERGE_TIME: float = 0.30
const MERGE_REVEAL_TIME: float = 0.26
const MERGE_FOLD_YAW: float = 88.0
const MERGE_FOLD_PITCH: float = 12.0
const MERGE_UNFOLD_PITCH: float = 10.0
const MERGE_FADE_FROM_YAW: float = 70.0
const MERGE_POP_SCALE: float = 0.10
const MERGE_BRAND_SCALE: float = 1.32
const MERGE_BRAND_DELAY: float = 0.06
const MERGE_BRAND_TIME: float = 0.16
const MERGE_Z_INDEX: int = 45
## Damping of the merge's fold. Wide enough that the two plates arrive with a
## small natural overshoot instead of a dead stop.
const SETTLE_FREQUENCY: float = 7.0
const SETTLE_DAMPING: float = 6.5

## Hovering only scales and lifts the card: it is never warped, so its footprint -
## and therefore the size and spacing of the hand - stays exactly as laid out.
const HOVER_SCALE: float = 1.12
const HOVER_LIFT: float = 18.0
const HOVER_TWEEN_TIME: float = 0.12
const HOVER_Z_INDEX: int = 20

## Emblem painted in the middle of the card back - the side a card shows while it
## flips over on its way out of the deck. The back itself is drawn by
## res://Shaders/FakeCard3D.gdshader, which fits this image into a centred square
## and blends it by its own alpha, so it may be any picture: any resolution, any
## aspect ratio, any format, and no import setting of its own.
const CARD_BACK_LOGO: Texture2D = preload(
	"res://Scenes/BattleScene/Assets/icon2.png"
)
## Side of the square, in card pixels, the emblem is fitted into.
const CARD_BACK_LOGO_SIZE: float = 34.0
static var _back_logo_texture: Texture2D = null
#endregion

#region Public Variables
var merge_plate_a: ForgePlate
var merge_plate_b: ForgePlate
var merge_start_a: Vector2 = Vector2.ZERO
var merge_start_b: Vector2 = Vector2.ZERO
var merge_start_scale_a: float = 1.0
#endregion

#region Private Variables
var _host: Control
var _bounds: Control
var _visual_root: Control
var _card_material: ShaderMaterial
var _value_label: Label
var _icon_row: HBoxContainer
var _glow: OutlineGlow

var _set_surface_scale: Callable
var _refresh_glow: Callable
var _restore_hover_if_wanted: Callable
var _stop_hover: Callable
var _make_visual_copy: Callable
var _is_consumed: Callable

var _on_draw_landed: Callable
var _draw_tween: Tween
var _hover_tween: Tween
var _nudge_tween: Tween
var _is_drawing: bool = false
var _is_merging: bool = false
var _merge_tween: Tween
var _brand_tween: Tween
#endregion

#region Public Methods
## Hands the animator the nodes and callbacks it drives. Called once from
## `CardUI._ready()`, after the fake-3D rig exists. The callables are how the
## animator asks the card to resize its offscreen surface, refresh its glow,
## restore a hover the cursor still wants, stop a hover, copy its face for a drag
## preview / forge plate, report whether it has been consumed, and announce that
## a deal has landed.
func bind(
	host: Control,
	bounds: Control,
	visual_root: Control,
	card_material: ShaderMaterial,
	value_label: Label,
	icon_row: HBoxContainer,
	glow: OutlineGlow,
	set_surface_scale: Callable,
	refresh_glow: Callable,
	restore_hover_if_wanted: Callable,
	stop_hover: Callable,
	make_visual_copy: Callable,
	is_consumed: Callable,
	on_draw_landed: Callable
) -> void:
	_host = host
	_bounds = bounds
	_visual_root = visual_root
	_card_material = card_material
	_value_label = value_label
	_icon_row = icon_row
	_glow = glow
	_set_surface_scale = set_surface_scale
	_refresh_glow = refresh_glow
	_restore_hover_if_wanted = restore_hover_if_wanted
	_stop_hover = stop_hover
	_make_visual_copy = make_visual_copy
	_is_consumed = is_consumed
	_on_draw_landed = on_draw_landed


## True while the deal flight owns the card transform.
func is_drawing() -> bool:
	return _is_drawing


## True while the merge owns the card transform.
func is_merging() -> bool:
	return _is_merging


## The card's centre on screen, which is where a merge lands.
func centre() -> Vector2:
	return _host.global_position + CARD_SIZE * 0.5


## A `ForgePlate` holding a flat copy of the card face, ready to be one of the two
## cards of a merge. The caller mounts it with `mount_merge_plate()`.
func make_merge_plate() -> ForgePlate:
	var plate := ForgePlate.new()
	var face: Control = _make_visual_copy.call()
	plate.setup(face)
	return plate


## One frame of the hover pose. The card is scaled about its bottom-centre and
## lifted, but never warped, so its footprint stays exactly as laid out. A deal or
## a merge owns the transform while it plays, so a hover is ignored during one.
func animate_hover(active: bool) -> void:
	if is_drawing() or _consumed():
		return
	kill_hover_tween()
	_host.z_index = HOVER_Z_INDEX if active else 0

	var target_scale: Vector2 = Vector2.ONE * HOVER_SCALE if active else Vector2.ONE
	var target_y: float = -HOVER_LIFT if active else 0.0

	_hover_tween = _host.create_tween().set_parallel(true)
	_hover_tween.set_ease(Tween.EASE_OUT)
	_hover_tween.set_trans(Tween.TRANS_CUBIC)
	var hover_time: float = AccessibilityProfile.motion_duration(HOVER_TWEEN_TIME)
	_hover_tween.tween_property(_visual_root, "scale", target_scale, hover_time)
	_hover_tween.parallel().tween_property(
		_visual_root, "position:y", target_y, hover_time
	)


## Snaps the card back to its resting transform, so a drag preview starts from the
## normal pose rather than from an enlarged / lifted hover one.
func reset_hover_immediate() -> void:
	_host.z_index = 0
	kill_hover_tween()
	stop_nudge()
	if not is_instance_valid(_visual_root):
		return
	_visual_root.scale = Vector2.ONE
	_visual_root.position = Vector2.ZERO
	_visual_root.rotation = 0.0
	set_tilt(0.0, 0.0)


## Kills a hover in flight, leaving the transform where it is.
func kill_hover_tween() -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = null


## Scaling around the bottom-centre makes the card grow primarily upward instead of
## appearing to expand equally in every direction. The outline glow is a child of
## the visual root, so it follows automatically.
func update_hover_pivot() -> void:
	if not is_instance_valid(_visual_root):
		return
	_visual_root.pivot_offset = Vector2(
		_visual_root.size.x * 0.5,
		_visual_root.size.y
	)


## The card-back emblem, guaranteed to carry mipmaps.
##
## The back is only ever seen while a card is flipping over, so the emblem is always
## drawn far smaller than its source: without mipmaps a large image aliases into
## noise, and the Compatibility renderer samples a mipmap-filtered texture that has
## none as solid black. Godot imports textures without mipmaps by default, so one
## that arrives without them is rebuilt here - once, whatever its resolution or
## colour format - and every card shares the result.
static func card_back_logo_texture() -> Texture2D:
	if _back_logo_texture != null:
		return _back_logo_texture
	if CARD_BACK_LOGO == null:
		return null
	var image: Image = CARD_BACK_LOGO.get_image()
	if image == null or image.is_empty() or image.has_mipmaps():
		_back_logo_texture = CARD_BACK_LOGO
		return _back_logo_texture
	if image.is_compressed():
		image.decompress()
	if image.generate_mipmaps() != OK:
		_back_logo_texture = CARD_BACK_LOGO
		return _back_logo_texture
	_back_logo_texture = ImageTexture.create_from_image(image)
	return _back_logo_texture


## Deals the card in from `start_offset` (viewport space), flipping it from back to
## front above its slot so it lands straight in its place. `delay` and
## `stagger_index` stagger a multi-card deal, the stagger also widens the flight
## arc, and the place in the deal decides how much of the hero reveal it gets.
func play_draw(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void:
	if _consumed() or not is_instance_valid(_visual_root):
		return
	stop_nudge()
	stop_draw_tween()
	_stop_hover.call(false)
	_is_drawing = true
	_host.modulate.a = 0.0
	_host.z_index = DRAW_Z_BASE + stagger_index
	_set_surface_scale.call(RENDER_SUPERSAMPLE)

	var drama: float = drama_for(stagger_index)
	var arc: float = -(
		DRAW_ARC_BASE + DRAW_ARC_STEP * float(stagger_index) + DRAW_HERO_ARC_LIFT * drama
	)
	var flight: float = flight_time_for(stagger_index)
	apply_draw_pose(0.0, start_offset, arc, drama)

	_draw_tween = _host.create_tween()
	_draw_tween.set_trans(Tween.TRANS_LINEAR)
	var wait: float = AccessibilityProfile.motion_delay(delay)
	if wait > 0.0:
		_draw_tween.tween_interval(wait)
	_draw_tween.tween_method(
		apply_draw_pose.bind(start_offset, arc, drama), 0.0, 1.0,
		AccessibilityProfile.motion_duration(flight)
	)
	_draw_tween.tween_callback(_finish_draw)


## Snaps a deal in flight to its resting pose, so a fast player can grab a card
## without waiting the animation out.
func finish_draw_immediate() -> void:
	if not _is_drawing:
		return
	stop_draw_tween()
	_is_drawing = false
	apply_flat_pose()
	_refresh_glow.call()


## Kills the deal tween without touching the pose it left the card in.
func stop_draw_tween() -> void:
	if _draw_tween != null and _draw_tween.is_valid():
		_draw_tween.kill()
	_draw_tween = null


## How much of the hero reveal a card gets, by its place in the deal: the first
## card is the one the player reads, the rest cascade in behind it.
static func drama_for(stagger_index: int) -> float:
	return clampf(1.0 - DRAW_DRAMA_FALLOFF * float(stagger_index), 0.0, 1.0)


## The flight time of a card at this place in the deal, before the accessibility
## and battle-speed scales shorten it.
static func flight_time_for(stagger_index: int) -> float:
	return lerpf(DRAW_FLIGHT_TIME, DRAW_REVEAL_FLIGHT_TIME, drama_for(stagger_index))


## A card landed beside this one: the hand answers with a short shove away from
## the impact along the row and settles back. It never tilts, so a deal cannot
## bowl the hand over. A deal or a merge owns the transform while it plays, so a
## nudge is refused until the card is flat again.
func nudge(direction: float) -> void:
	if is_drawing() or is_merging() or _consumed() or AccessibilityProfile.reduced_motion:
		return
	stop_nudge()
	var side: float = signf(direction)
	if is_zero_approx(side):
		side = 1.0
	_nudge_tween = _host.create_tween()
	_nudge_tween.set_trans(Tween.TRANS_LINEAR)
	_nudge_tween.tween_method(
		_apply_nudge.bind(side), 0.0, 1.0, AccessibilityProfile.motion_duration(NUDGE_TIME)
	)
	_nudge_tween.tween_callback(stop_nudge)


## True while a landing nudge owns the card's offset.
func is_nudging() -> bool:
	return _nudge_tween != null and _nudge_tween.is_valid()


## Kills a nudge in flight and puts the card back on its slot.
func stop_nudge() -> void:
	if _nudge_tween != null and _nudge_tween.is_valid():
		_nudge_tween.kill()
	_nudge_tween = null
	if is_instance_valid(_visual_root):
		_visual_root.position.x = 0.0
		_visual_root.rotation = 0.0


## One frame of the deal: the card cuts in on a single low arc, holds its back to
## the viewer until it is most of the way home, then turns face up, catches one
## blade of light and locks flat into its slot. `drama` is 1 for a lone draw and
## falls off along a batch; it lifts the arc and holds the crest scale, so the
## featured card is the one the eye follows.
func apply_draw_pose(t: float, start_offset: Vector2, arc: float, drama: float = 0.0) -> void:
	var clamped: float = clampf(t, 0.0, 1.0)
	var glide: float = ease_out_quart(clamped)
	var control := Vector2(start_offset.x * DRAW_ARC_SWING, arc)
	_visual_root.position = quadratic_bezier(start_offset, control, Vector2.ZERO, glide)

	var flip: float = pow(clampf(clamped / DRAW_FLIP_END, 0.0, 1.0), DRAW_FLIP_POWER)
	var yaw: float = DRAW_START_YAW * (1.0 - flip) + DRAW_DETENT_OVERSHOOT * _detent(clamped)
	set_tilt(yaw, DRAW_START_PITCH * (1.0 - flip))
	_visual_root.rotation = deg_to_rad(DRAW_START_BANK * (1.0 - flip))

	var crest: float = 1.0 + DRAW_HERO_SCALE_GAIN * drama
	var size_scale: float = lerpf(DRAW_START_SCALE, crest, glide)
	_visual_root.scale = Vector2(size_scale, size_scale)
	_host.modulate.a = clampf(clamped / DRAW_FADE_IN, 0.0, 1.0)

	var blade: float = _beat(clamped, SWEEP_START, SWEEP_END)
	_set_light(
		GLINT_BASE,
		EDGE_FLARE_MAX * _edge_flare(yaw),
		lerpf(SWEEP_FROM, SWEEP_TO, blade),
		SWEEP_MAX * sin(PI * blade)
	)


## Puts the card back on the layout grid: flat, opaque, at 1:1 surface resolution
## and back in the ordinary draw order.
func apply_flat_pose() -> void:
	_host.modulate.a = 1.0
	_host.z_index = 0
	_set_surface_scale.call(1.0)
	_set_light(GLINT_BASE, 0.0, 0.0, 0.0)
	if not is_instance_valid(_visual_root):
		return
	_visual_root.position = Vector2.ZERO
	_visual_root.rotation = 0.0
	_visual_root.scale = Vector2.ONE
	set_tilt(0.0, 0.0)


## Pushes a fake-3D orientation into the warp shader. Only the deal, the merge and
## a hover reset ever move it away from flat, so a resting card is never warped.
func set_tilt(yaw: float, pitch: float) -> void:
	if _card_material != null:
		_card_material.set_shader_parameter("y_rot", yaw)
		_card_material.set_shader_parameter("x_rot", pitch)

## Merges two cards into this one, starting from where the player let the carried
## card go. The two plates drift together and fold edge on, this card takes over
## from that exact pose and unfolds out of it into the card the two of them made.
## A card that is already consumed frees both plates instead.
func play_merge(
	plate_a: ForgePlate,
	plate_b: ForgePlate,
	start_centre_a: Vector2,
	start_centre_b: Vector2,
	start_scale_a: float
) -> void:
	if _consumed() or not is_instance_valid(_visual_root):
		_discard_merge_plate(plate_a)
		_discard_merge_plate(plate_b)
		return

	finish_draw_immediate()
	stop_draw_tween()
	_stop_hover.call(true)

	_is_merging = true
	_visual_root.visible = false
	_host.z_index = MERGE_Z_INDEX
	_visual_root.position = Vector2.ZERO
	_visual_root.rotation = 0.0
	_visual_root.scale = Vector2.ONE
	set_tilt(0.0, 0.0)

	merge_plate_a = plate_a
	merge_plate_b = plate_b
	mount_merge_plate(plate_a, start_centre_a, FORGE_PLATE_A)
	mount_merge_plate(plate_b, start_centre_b, FORGE_PLATE_B)
	_put_forge_plates_behind_card()

	merge_start_a = start_centre_a
	merge_start_b = start_centre_b
	merge_start_scale_a = start_scale_a

	pose_converge(0.0)

	_merge_tween = _host.create_tween()
	_merge_tween.set_trans(Tween.TRANS_LINEAR)
	_merge_tween.tween_method(pose_converge, 0.0, 1.0, AccessibilityProfile.motion_duration(MERGE_CONVERGE_TIME))
	_merge_tween.tween_callback(_on_merge_folded)
	_merge_tween.tween_method(pose_reveal, 0.0, 1.0, AccessibilityProfile.motion_duration(MERGE_REVEAL_TIME))
	_merge_tween.tween_callback(_finish_merge)


## Ends a merge at once, leaving the card flat, visible and grabbable.
func finish_merge_immediate() -> void:
	if not _is_merging:
		return
	kill_merge_tween()
	_end_forge_state()


## Kills the merge tween without ending the forge state, for teardown on
## `CardUI._exit_tree()`.
func kill_merge_tween() -> void:
	if _merge_tween != null and _merge_tween.is_valid():
		_merge_tween.kill()
	_merge_tween = null


## Drops any deal or merge still in flight, so a card that is leaving the hand is
## never left invisible by a forge that was cancelled mid-burn.
func cancel_on_consume() -> void:
	stop_nudge()
	stop_draw_tween()
	_is_drawing = false
	finish_merge_immediate()


## Parents one of the two cards of a merge under the bounds and puts its centre at
## `start_centre` (viewport space). The plates are posed in viewport space, where
## the merge actually happens, so they are detached from the hand layout.
func mount_merge_plate(plate: ForgePlate, start_centre: Vector2, plate_name: String) -> void:
	if plate == null:
		return
	plate.name = plate_name
	plate.z_index = 0
	_bounds.add_child(plate)
	plate.set_centre(start_centre)


## One frame of the two cards drifting into each other: they travel flat, then bank
## and fold to edge on as they meet, fading out over the last stretch of the fold.
func pose_converge(u: float) -> void:
	var eased: float = ease_in_out_cubic(u)
	var fold: float = smoothstep(0.45, 1.0, u)
	var target: Vector2 = centre()
	_pose_merge_plate(merge_plate_a, merge_start_a, target, merge_start_scale_a, 1.0, eased, fold)
	_pose_merge_plate(merge_plate_b, merge_start_b, target, 1.0, 1.0, eased, fold)


## One frame of this card swinging open out of the fold: it continues the same fold
## back to flat while it returns to full strength and swells to its resting size.
func pose_reveal(u: float) -> void:
	var eased: float = ease_out_cubic(u)
	var s: float = clampf(settle(u), 0.0, 1.0)
	if not is_instance_valid(_visual_root):
		return
	var yaw: float = lerpf(MERGE_FOLD_YAW, 0.0, eased)
	_visual_root.position = Vector2.ZERO
	_visual_root.scale = Vector2.ONE * (1.0 + MERGE_POP_SCALE * (1.0 - s))
	set_tilt(yaw, MERGE_UNFOLD_PITCH * sin(PI * eased))
	_host.modulate.a = fold_visibility(yaw)


## Frees both plates of the merge, so nothing of it is left on a resting card.
func clear_merge_plates() -> void:
	_discard_merge_plate(merge_plate_a)
	_discard_merge_plate(merge_plate_b)
	merge_plate_a = null
	merge_plate_b = null


## How much of a card folded to `yaw` should be drawn. A card near edge on has
## nothing left facing the viewer but its own pale border and its content squeezed
## into a few pixels, which reads as a thin bright line - so the last stretch of the
## fold is faded instead of drawn. Both sides of the hand over use this same curve,
## so the two cards and the card they become always agree at the fold.
static func fold_visibility(yaw: float) -> float:
	return 1.0 - smoothstep(MERGE_FADE_FROM_YAW, MERGE_FOLD_YAW, absf(yaw))


## A damped settle, so a merge's fold arrives with a small natural overshoot
## instead of a dead stop. `x` is the normalised progress, 0 to 1.
static func settle(x: float) -> float:
	var decay: float = exp(-SETTLE_DAMPING * x)
	return 1.0 - decay * (cos(SETTLE_FREQUENCY * x) + (SETTLE_DAMPING / SETTLE_FREQUENCY) * sin(SETTLE_FREQUENCY * x))


## Easing: quick to start, easing into the end.
static func ease_out_cubic(x: float) -> float:
	var inverse: float = 1.0 - x
	return 1.0 - inverse * inverse * inverse


## Easing: slow, fast, slow.
static func ease_in_out_cubic(x: float) -> float:
	if x < 0.5:
		return 4.0 * x * x * x
	var inverse: float = 1.0 - x
	return 1.0 - 4.0 * inverse * inverse * inverse


## Easing: a sharper start than `ease_out_cubic`, for the deal's travel.
static func ease_out_quart(x: float) -> float:
	var inverse: float = 1.0 - x
	return 1.0 - inverse * inverse * inverse * inverse


## A quadratic Bezier from `a` to `b`, pulled towards `control` by `t`.
static func quadratic_bezier(a: Vector2, control: Vector2, b: Vector2, t: float) -> Vector2:
	var inverse: float = 1.0 - t
	return inverse * inverse * a + 2.0 * inverse * t * control + t * t * b


static func _beat(t: float, from: float, to: float) -> float:
	return clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0)


# DETENT: half-sine over the window, zero at both ends so the card stops dead flat.
static func _detent(t: float) -> float:
	return sin(PI * _beat(t, DRAW_DETENT_START, 1.0))


# FLARE: gaussian over the yaw, so the bevel light dies before the face is readable.
static func _edge_flare(yaw: float) -> float:
	var distance: float = (absf(yaw) - EDGE_FLARE_CENTRE) / EDGE_FLARE_WIDTH
	return exp(-distance * distance)
#endregion

#region Private Methods
func _consumed() -> bool:
	var consumed: bool = _is_consumed.call()
	return consumed


func _finish_draw() -> void:
	_draw_tween = null
	_is_drawing = false
	apply_flat_pose()
	_refresh_glow.call()
	_on_draw_landed.call()
	_restore_hover_if_wanted.call()


func _apply_nudge(w: float, side: float) -> void:
	if not is_instance_valid(_visual_root):
		return
	var strength: float = sin(PI * w) * (1.0 - w)
	_visual_root.position.x = side * NUDGE_PUSH * strength


# SYNC: the shader's three light uniforms move together, so none is left switched on.
func _set_light(glint: float, flare: float, sweep_at: float, sweep_power: float) -> void:
	if _card_material == null:
		return
	_card_material.set_shader_parameter("glint_strength", clampf(glint, 0.0, 2.0))
	_card_material.set_shader_parameter("edge_flare", clampf(flare, 0.0, 2.0))
	_card_material.set_shader_parameter("sweep_progress", clampf(sweep_at, -0.5, 1.5))
	_card_material.set_shader_parameter("sweep_intensity", clampf(sweep_power, 0.0, 2.0))


func _finish_merge() -> void:
	_merge_tween = null
	_end_forge_state()
	_restore_hover_if_wanted.call()


func _discard_merge_plate(plate: ForgePlate) -> void:
	if is_instance_valid(plate):
		plate.free()


func _pose_merge_plate(
	plate: ForgePlate,
	from_centre: Vector2,
	to_centre: Vector2,
	from_scale: float,
	to_scale: float,
	eased: float,
	fold: float
) -> void:
	if not is_instance_valid(plate):
		return
	plate.scale = Vector2.ONE * lerpf(from_scale, to_scale, eased)
	plate.set_centre(from_centre.lerp(to_centre, eased))
	var yaw: float = MERGE_FOLD_YAW * fold
	plate.set_tilt(yaw, MERGE_FOLD_PITCH * sin(PI * fold))
	plate.modulate.a = fold_visibility(yaw)


func _on_merge_folded() -> void:
	clear_merge_plates()
	if is_instance_valid(_visual_root):
		_visual_root.position = Vector2.ZERO
		_visual_root.scale = Vector2.ONE
		_visual_root.visible = true
	_set_surface_scale.call(RENDER_SUPERSAMPLE)
	set_tilt(MERGE_FOLD_YAW, 0.0)
	_host.modulate.a = fold_visibility(MERGE_FOLD_YAW)
	if _glow != null:
		_glow.set_active(true, OutlineGlow.Preset.ARCANE_GOLD)
	_start_brand_pop()


func _put_forge_plates_behind_card() -> void:
	if is_instance_valid(merge_plate_b):
		_bounds.move_child(merge_plate_b, 0)
	if is_instance_valid(merge_plate_a):
		_bounds.move_child(merge_plate_a, 1)


func _start_brand_pop() -> void:
	var targets: Array[Control] = []
	if is_instance_valid(_value_label):
		targets.append(_value_label)
	if is_instance_valid(_icon_row):
		targets.append(_icon_row)
	if targets.is_empty():
		return
	for target: Control in targets:
		target.pivot_offset = target.size * 0.5
		target.scale = Vector2.ONE * MERGE_BRAND_SCALE
	_brand_tween = _host.create_tween()
	_brand_tween.set_parallel(true)
	_brand_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	for target: Control in targets:
		_brand_tween.tween_property(
			target, "scale", Vector2.ONE, AccessibilityProfile.motion_duration(MERGE_BRAND_TIME)
		).set_delay(AccessibilityProfile.motion_delay(MERGE_BRAND_DELAY))


func _end_forge_state() -> void:
	_is_merging = false
	clear_merge_plates()
	if _brand_tween != null and _brand_tween.is_valid():
		_brand_tween.kill()
	_brand_tween = null
	if is_instance_valid(_visual_root):
		_visual_root.visible = true
	apply_flat_pose()
	_refresh_glow.call()
#endregion
