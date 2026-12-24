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

const DRAW_FLIGHT_TIME: float = 0.38
## A lone draw is the turn's whole reward, so it takes the longer flight instead
## of a pause; the cards of a batch ripple past each other behind it.
const DRAW_REVEAL_FLIGHT_TIME: float = 0.44
## The card holds its back for the first fifth of the flight, then turns through a
## single curve that is steepest across edge on and crawling by the time it is flat.
## The turn is over before the card seats, so the last stretch of the flight is a
## card already at rest gliding the final few pixels into its slot.
const DRAW_FLIP_START: float = 0.22
const DRAW_FLIP_END: float = 0.72
## The tuck's control point: a low taper across the hand rather than an apex the
## card hangs under, which is what made the old deal read as a balloon let go.
const DRAW_ARC_BASE: float = 60.0
const DRAW_ARC_STEP: float = 8.0
const DRAW_HERO_ARC_LIFT: float = 20.0
const DRAW_ARC_SWING: float = 0.28
const DRAW_START_YAW: float = 174.0
const DRAW_START_PITCH: float = -14.0
const DRAW_START_BANK: float = 15.0
const DRAW_START_SCALE: float = 0.80
## The card swells as its face comes round and is back to its resting size well
## before it seats, so the deal has an accent without a single pixel of the slot
## moving. Every card of a deal takes the base swell; the featured one takes more.
const DRAW_POP_GAIN: float = 0.045
const DRAW_HERO_POP_GAIN: float = 0.035
## Where the swell peaks and where it has fallen back to nothing, as a fraction of
## the flight: an accent around the turn, then a still card for the last third.
const DRAW_POP_PEAK: float = 0.46
const DRAW_POP_END: float = 0.82
const DRAW_FADE_IN: float = 0.08
## How steeply the drama falls off along a deal: the first card gets the full
## arc, the cards behind it tuck in tighter so a full hand still lands on beat.
const DRAW_DRAMA_FALLOFF: float = 0.3
const DRAW_Z_BASE: int = 30

## The gloss wipe: it starts once the face is round to the camera and runs a little
## past the seat, so the stripe is watched crossing the whole face and leaving by the
## top-right corner. It writes light only - the pose has not moved since the flight
## ended - so the sweep costs the landing nothing.
const SHEEN_START: float = 0.42
const SHEEN_TIME: float = 0.26
## The value `sheen_progress` rests at, which the shader reads as no gleam at all.
const SHEEN_OFF: float = -1.0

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

var _draw_tween: Tween
var _hover_tween: Tween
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
## preview / forge plate, and report whether it has been consumed.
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
	is_consumed: Callable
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
	if not is_instance_valid(_visual_root):
		return
	_visual_root.scale = Vector2.ONE
	_visual_root.position = Vector2.ZERO
	_visual_root.rotation = 0.0
	set_tilt(0.0, 0.0)
	set_sheen(SHEEN_OFF)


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
	set_sheen(SHEEN_OFF)

	_draw_tween = _host.create_tween()
	_draw_tween.set_trans(Tween.TRANS_LINEAR)
	var wait: float = AccessibilityProfile.motion_delay(delay)
	if wait > 0.0:
		_draw_tween.tween_interval(wait)
	_draw_tween.tween_method(
		apply_draw_pose.bind(start_offset, arc, drama), 0.0, 1.0,
		AccessibilityProfile.motion_duration(flight)
	)
	_draw_tween.parallel().tween_method(
		set_sheen, 0.0, 1.0, AccessibilityProfile.motion_duration(SHEEN_TIME)
	).set_delay(AccessibilityProfile.motion_delay(flight * SHEEN_START))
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


## One frame of the deal: the card cuts in on a single low arc, holds its back to
## the viewer until it is most of the way home, then turns face up and eases dead
## flat into its slot. `drama` is 1 for a lone draw and falls off along a batch; it
## lifts the arc and swells the crest, so the featured card is the one the eye
## follows.
func apply_draw_pose(t: float, start_offset: Vector2, arc: float, drama: float = 0.0) -> void:
	var clamped: float = clampf(t, 0.0, 1.0)
	var glide: float = ease_out_quart(clamped)
	var control := Vector2(start_offset.x * DRAW_ARC_SWING, arc)
	_visual_root.position = quadratic_bezier(start_offset, control, Vector2.ZERO, glide)

	var turn: float = _turn_of(clamped)
	set_tilt(DRAW_START_YAW * (1.0 - turn), DRAW_START_PITCH * (1.0 - turn))
	_visual_root.rotation = deg_to_rad(DRAW_START_BANK * (1.0 - turn))

	# POP: 0 at both ends, so t = 1 hands over the resting pose and the slot never moves.
	var pop: float = (DRAW_POP_GAIN + DRAW_HERO_POP_GAIN * drama) * _pop_envelope(clamped)
	var size_scale: float = lerpf(DRAW_START_SCALE, 1.0, glide) + pop
	_visual_root.scale = Vector2(size_scale, size_scale)
	_host.modulate.a = clampf(clamped / DRAW_FADE_IN, 0.0, 1.0)


## Puts the card back on the layout grid: flat, opaque, at 1:1 surface resolution
## and back in the ordinary draw order.
func apply_flat_pose() -> void:
	_host.modulate.a = 1.0
	_host.z_index = 0
	_set_surface_scale.call(1.0)
	set_sheen(SHEEN_OFF)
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

## Pushes the gloss ribbon's position into the warp shader. 0 is the stripe entering
## past the bottom-left corner, 1 the moment it has left by the top-right one, and
## `SHEEN_OFF` means no gleam at all - the state a card at rest is left in.
func set_sheen(progress: float) -> void:
	if _card_material != null:
		_card_material.set_shader_parameter("sheen_progress", progress)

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
	set_sheen(u)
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


## A quintic ease: steeper through the middle than `smoothstep`, so a card turning
## over snaps across edge on and then arrives at flat with almost no velocity left.
static func smootherstep(x: float) -> float:
	var t: float = clampf(x, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


## A quadratic Bezier from `a` to `b`, pulled towards `control` by `t`.
static func quadratic_bezier(a: Vector2, control: Vector2, b: Vector2, t: float) -> Vector2:
	var inverse: float = 1.0 - t
	return inverse * inverse * a + 2.0 * inverse * t * control + t * t * b


#endregion

#region Private Methods
# TURN: reaches 1 before the flight ends, so the turn and the landing are two beats, not one decay.
func _turn_of(progress: float) -> float:
	return smootherstep((progress - DRAW_FLIP_START) / (DRAW_FLIP_END - DRAW_FLIP_START))


# POP: peaks where the turn finishes and is 0 at both ends, so the resting pose is untouched.
func _pop_envelope(progress: float) -> float:
	if progress <= 0.0 or progress >= DRAW_POP_END:
		return 0.0
	var rise: float = progress / DRAW_POP_PEAK
	if rise > 1.0:
		rise = 1.0 - (progress - DRAW_POP_PEAK) / (DRAW_POP_END - DRAW_POP_PEAK)
	return sin(PI * 0.5 * rise)


func _consumed() -> bool:
	var consumed: bool = _is_consumed.call()
	return consumed


func _finish_draw() -> void:
	_draw_tween = null
	_is_drawing = false
	apply_flat_pose()
	_refresh_glow.call()
	_restore_hover_if_wanted.call()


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
