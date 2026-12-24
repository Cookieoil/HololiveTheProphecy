<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardAnimator.gd` — `class_name CardAnimator` extends `RefCounted`

`664` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the fake-3D deal flight and the two-card merge choreography for one `CardUI`. Extracted from `Scenes/Cards/CardUI.gd` so the card widget stays focused on l…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L10 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L11 `RENDER_SUPERSAMPLE: float = 2.0`
- L13 `DRAW_FLIGHT_TIME: float = 0.38`
- L16 `DRAW_REVEAL_FLIGHT_TIME: float = 0.44` — A lone draw is the turn's whole reward, so it takes the longer flight instead of a pause; the cards of a batch ripple past each other behind it.
- L21 `DRAW_FLIP_START: float = 0.22` — The card holds its back for the first fifth of the flight, then turns through a single curve that is steepest across edge on and crawling by the time it is flat…
- L22 `DRAW_FLIP_END: float = 0.72`
- L25 `DRAW_ARC_BASE: float = 60.0` — The tuck's control point: a low taper across the hand rather than an apex the card hangs under, which is what made the old deal read as a balloon let go.
- L26 `DRAW_ARC_STEP: float = 8.0`
- L27 `DRAW_HERO_ARC_LIFT: float = 20.0`
- L28 `DRAW_ARC_SWING: float = 0.28`
- L29 `DRAW_START_YAW: float = 174.0`
- L30 `DRAW_START_PITCH: float = -14.0`
- L31 `DRAW_START_BANK: float = 15.0`
- L32 `DRAW_START_SCALE: float = 0.80`
- L36 `DRAW_POP_GAIN: float = 0.045` — The card swells as its face comes round and is back to its resting size well before it seats, so the deal has an accent without a single pixel of the slot movin…
- L37 `DRAW_HERO_POP_GAIN: float = 0.035`
- L40 `DRAW_POP_PEAK: float = 0.46` — Where the swell peaks and where it has fallen back to nothing, as a fraction of the flight: an accent around the turn, then a still card for the last third.
- L41 `DRAW_POP_END: float = 0.82`
- L42 `DRAW_FADE_IN: float = 0.08`
- L45 `DRAW_DRAMA_FALLOFF: float = 0.3` — How steeply the drama falls off along a deal: the first card gets the full arc, the cards behind it tuck in tighter so a full hand still lands on beat.
- L46 `DRAW_Z_BASE: int = 30`
- L52 `SHEEN_START: float = 0.42` — The gloss wipe: it starts once the face is round to the camera and runs a little past the seat, so the stripe is watched crossing the whole face and leaving by…
- L53 `SHEEN_TIME: float = 0.26`
- L55 `SHEEN_OFF: float = -1.0` — The value `sheen_progress` rests at, which the shader reads as no gleam at all.
- L57 `FORGE_PLATE_A: String = "ForgePlateA"`
- L58 `FORGE_PLATE_B: String = "ForgePlateB"`
- L59 `MERGE_CONVERGE_TIME: float = 0.30`
- L60 `MERGE_REVEAL_TIME: float = 0.26`
- L61 `MERGE_FOLD_YAW: float = 88.0`
- L62 `MERGE_FOLD_PITCH: float = 12.0`
- L63 `MERGE_UNFOLD_PITCH: float = 10.0`
- L64 `MERGE_FADE_FROM_YAW: float = 70.0`
- L65 `MERGE_POP_SCALE: float = 0.10`
- L66 `MERGE_BRAND_SCALE: float = 1.32`
- L67 `MERGE_BRAND_DELAY: float = 0.06`
- L68 `MERGE_BRAND_TIME: float = 0.16`
- L69 `MERGE_Z_INDEX: int = 45`
- L72 `SETTLE_FREQUENCY: float = 7.0` — Damping of the merge's fold. Wide enough that the two plates arrive with a small natural overshoot instead of a dead stop.
- L73 `SETTLE_DAMPING: float = 6.5`
- L77 `HOVER_SCALE: float = 1.12` — Hovering only scales and lifts the card: it is never warped, so its footprint - and therefore the size and spacing of the hand - stays exactly as laid out.
- L78 `HOVER_LIFT: float = 18.0`
- L79 `HOVER_TWEEN_TIME: float = 0.12`
- L80 `HOVER_Z_INDEX: int = 20`
- L87 `CARD_BACK_LOGO: Texture2D = preload(` — Emblem painted in the middle of the card back - the side a card shows while it flips over on its way out of the deck. The back itself is drawn by res://Shaders/…
- L91 `CARD_BACK_LOGO_SIZE: float = 34.0` — Side of the square, in card pixels, the emblem is fitted into.

State:
- L92 `_back_logo_texture: Texture2D = null`
- L96 `merge_plate_a: ForgePlate`
- L97 `merge_plate_b: ForgePlate`
- L98 `merge_start_a: Vector2 = Vector2.ZERO`
- L99 `merge_start_b: Vector2 = Vector2.ZERO`
- L100 `merge_start_scale_a: float = 1.0`
- L104 `_host: Control`
- L105 `_bounds: Control`
- L106 `_visual_root: Control`
- L107 `_card_material: ShaderMaterial`
- L108 `_value_label: Label`
- L109 `_icon_row: HBoxContainer`
- L110 `_glow: OutlineGlow`
- L112 `_set_surface_scale: Callable`
- L113 `_refresh_glow: Callable`
- L114 `_restore_hover_if_wanted: Callable`
- L115 `_stop_hover: Callable`
- L116 `_make_visual_copy: Callable`
- L117 `_is_consumed: Callable`
- L119 `_draw_tween: Tween`
- L120 `_hover_tween: Tween`
- L121 `_is_drawing: bool = false`
- L122 `_is_merging: bool = false`
- L123 `_merge_tween: Tween`
- L124 `_brand_tween: Tween`

Public API:
- L133-160 `bind(host: Control, bounds: Control, visual_root: Control, card_material: ShaderMaterial, value_label: Label, icon_row: HBoxContainer, glow: OutlineGlow, set_surface_scale: Callable, refresh_glow: Callable, restore_hover_if_wanted: Callable, stop_hover: Callable, make_visual_copy: Callable, is_consumed: Callable) -> void` — Hands the animator the nodes and callbacks it drives. Called once from `CardUI._ready()`, after the fake-3D rig exists. The callables are how the animator asks…
- L164-165 `is_drawing() -> bool` — True while the deal flight owns the card transform.
- L169-170 `is_merging() -> bool` — True while the merge owns the card transform.
- L174-175 `centre() -> Vector2` — The card's centre on screen, which is where a merge lands.
- L180-184 `make_merge_plate() -> ForgePlate` — A `ForgePlate` holding a flat copy of the card face, ready to be one of the two cards of a merge. The caller mounts it with `mount_merge_plate()`.
- L190-206 `animate_hover(active: bool) -> void` — One frame of the hover pose. The card is scaled about its bottom-centre and lifted, but never warped, so its footprint stays exactly as laid out. A deal or a me…
- L211-220 `reset_hover_immediate() -> void` — Snaps the card back to its resting transform, so a drag preview starts from the normal pose rather than from an enlarged / lifted hover one.
- L224-227 `kill_hover_tween() -> void` — Kills a hover in flight, leaving the transform where it is.
- L233-239 `update_hover_pivot() -> void` — Scaling around the bottom-centre makes the card grow primarily upward instead of appearing to expand equally in every direction. The outline glow is a child of…
- L250-265 `static card_back_logo_texture() -> Texture2D` — The card-back emblem, guaranteed to carry mipmaps. The back is only ever seen while a card is flipping over, so the emblem is always drawn far smaller than its…
- L272-302 `play_draw(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void` — Deals the card in from `start_offset` (viewport space), flipping it from back to front above its slot so it lands straight in its place. `delay` and `stagger_in…
- L307-313 `finish_draw_immediate() -> void` — Snaps a deal in flight to its resting pose, so a fast player can grab a card without waiting the animation out.
- L317-320 `stop_draw_tween() -> void` — Kills the deal tween without touching the pose it left the card in.
- L325-326 `static drama_for(stagger_index: int) -> float` — How much of the hero reveal a card gets, by its place in the deal: the first card is the one the player reads, the rest cascade in behind it.
- L331-332 `static flight_time_for(stagger_index: int) -> float` — The flight time of a card at this place in the deal, before the accessibility and battle-speed scales shorten it.
- L340-354 `apply_draw_pose(t: float, start_offset: Vector2, arc: float, drama: float = 0.0) -> void` — One frame of the deal: the card cuts in on a single low arc, holds its back to the viewer until it is most of the way home, then turns face up and eases dead fl…
- L359-369 `apply_flat_pose() -> void` — Puts the card back on the layout grid: flat, opaque, at 1:1 surface resolution and back in the ordinary draw order.
- L374-377 `set_tilt(yaw: float, pitch: float) -> void` — Pushes a fake-3D orientation into the warp shader. Only the deal, the merge and a hover reset ever move it away from flat, so a resting card is never warped.
- L382-384 `set_sheen(progress: float) -> void` — Pushes the gloss ribbon's position into the warp shader. 0 is the stripe entering past the bottom-left corner, 1 the moment it has left by the top-right one, an…
- L390-431 `play_merge(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void` — Merges two cards into this one, starting from where the player let the carried card go. The two plates drift together and fold edge on, this card takes over fro…
- L435-439 `finish_merge_immediate() -> void` — Ends a merge at once, leaving the card flat, visible and grabbable.
- L444-447 `kill_merge_tween() -> void` — Kills the merge tween without ending the forge state, for teardown on `CardUI._exit_tree()`.
- L452-455 `cancel_on_consume() -> void` — Drops any deal or merge still in flight, so a card that is leaving the hand is never left invisible by a forge that was cancelled mid-burn.
- L461-467 `mount_merge_plate(plate: ForgePlate, start_centre: Vector2, plate_name: String) -> void` — Parents one of the two cards of a merge under the bounds and puts its centre at `start_centre` (viewport space). The plates are posed in viewport space, where t…
- L472-477 `pose_converge(u: float) -> void` — One frame of the two cards drifting into each other: they travel flat, then bank and fold to edge on as they meet, fading out over the last stretch of the fold.
- L482-492 `pose_reveal(u: float) -> void` — One frame of this card swinging open out of the fold: it continues the same fold back to flat while it returns to full strength and swells to its resting size.
- L496-500 `clear_merge_plates() -> void` — Frees both plates of the merge, so nothing of it is left on a resting card.
- L508-509 `static fold_visibility(yaw: float) -> float` — How much of a card folded to `yaw` should be drawn. A card near edge on has nothing left facing the viewer but its own pale border and its content squeezed into…
- L514-516 `static settle(x: float) -> float` — A damped settle, so a merge's fold arrives with a small natural overshoot instead of a dead stop. `x` is the normalised progress, 0 to 1.
- L520-522 `static ease_out_cubic(x: float) -> float` — Easing: quick to start, easing into the end.
- L526-530 `static ease_in_out_cubic(x: float) -> float` — Easing: slow, fast, slow.
- L534-536 `static ease_out_quart(x: float) -> float` — Easing: a sharper start than `ease_out_cubic`, for the deal's travel.
- L541-543 `static smootherstep(x: float) -> float` — A quintic ease: steeper through the middle than `smoothstep`, so a card turning over snaps across edge on and then arrives at flat with almost no velocity left.
- L547-549 `static quadratic_bezier(a: Vector2, control: Vector2, b: Vector2, t: float) -> Vector2` — A quadratic Bezier from `a` to `b`, pulled towards `control` by `t`.

Private:
- L556-557 `_turn_of`
- L561-567 `_pop_envelope`
- L570-572 `_consumed`
- L575-580 `_finish_draw`
- L583-586 `_finish_merge`
- L589-591 `_discard_merge_plate`
- L594-609 `_pose_merge_plate`
- L612-623 `_on_merge_folded`
- L626-630 `_put_forge_plates_behind_card`
- L633-650 `_start_brand_pop`
- L653-662 `_end_forge_state`

Uses: AccessibilityProfile, ForgePlate, OutlineGlow
Used by: GDTest/CardDrawAnimationTest.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/PileViewerPopup.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

