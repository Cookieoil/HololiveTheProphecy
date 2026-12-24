<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardAnimator.gd` — `class_name CardAnimator` extends `RefCounted`

`717` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the fake-3D deal flight and the two-card merge choreography for one `CardUI`. Extracted from `Scenes/Cards/CardUI.gd` so the card widget stays focused on l…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L10 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L11 `RENDER_SUPERSAMPLE: float = 2.0`
- L13 `DRAW_FLIGHT_TIME: float = 0.28`
- L16 `DRAW_REVEAL_FLIGHT_TIME: float = 0.34` — A lone draw is the turn's whole reward, so it takes the longer flight instead of a pause; the cards of a batch ripple past each other behind it.
- L19 `DRAW_FLIP_END: float = 0.82` — The flip lands this far into the flight and the last fifth is the lock, so the card is already face up while it is still travelling into its slot.
- L22 `DRAW_FLIP_POWER: float = 1.65` — Exponents above 1 hold the back to the viewer early and whip the face round late, which is what gives the turn a snap instead of a constant rotation.
- L23 `DRAW_DETENT_START: float = 0.80`
- L26 `DRAW_DETENT_OVERSHOOT: float = -2.5` — Yaw the lock leans past flat before it holds. One half-sine, so the card stops dead instead of bouncing the way a damped spring does.
- L29 `DRAW_ARC_BASE: float = 52.0` — The tuck's control point: a low taper across the hand rather than an apex the card hangs under, which is what made the old deal read as a balloon let go.
- L30 `DRAW_ARC_STEP: float = 8.0`
- L31 `DRAW_HERO_ARC_LIFT: float = 14.0`
- L32 `DRAW_ARC_SWING: float = 0.28`
- L33 `DRAW_START_YAW: float = 174.0`
- L34 `DRAW_START_PITCH: float = -14.0`
- L35 `DRAW_START_BANK: float = 12.0`
- L36 `DRAW_START_SCALE: float = 0.86`
- L39 `DRAW_HERO_SCALE_GAIN: float = 0.03` — The featured card sits a hair larger at the crest of its arc. The scale stays isotropic at every frame: a lacquered card bends the light, never its outline.
- L40 `DRAW_FADE_IN: float = 0.08`
- L43 `DRAW_DRAMA_FALLOFF: float = 0.3` — How steeply the drama falls off along a deal: the first card gets the full arc, the cards behind it tuck in tighter so a full hand still lands on beat.
- L44 `DRAW_Z_BASE: int = 30`
- L46 `GLINT_BASE: float = 0.55` — SYNC: FakeCard3D.gdshader's `glint_strength` default; a resting card gets it back.
- L49 `EDGE_FLARE_CENTRE: float = 90.0` — The bevel flash the card catches while it passes edge on, gaussian over the yaw so it only exists for the instant the card is a blade.
- L50 `EDGE_FLARE_WIDTH: float = 18.0`
- L51 `EDGE_FLARE_MAX: float = 0.85`
- L54 `SWEEP_START: float = 0.56` — The printed face answers the flip with one blade of light, swept from before the top-left corner to past the bottom-right while the face is up.
- L55 `SWEEP_END: float = 0.98`
- L56 `SWEEP_FROM: float = -0.35`
- L57 `SWEEP_TO: float = 1.35`
- L58 `SWEEP_MAX: float = 0.55`
- L61 `NUDGE_TIME: float = 0.11` — A neighbour answers a landing beside it with a short shove along the row and settles back onto its slot.
- L62 `NUDGE_PUSH: float = 1.5`
- L64 `FORGE_PLATE_A: String = "ForgePlateA"`
- L65 `FORGE_PLATE_B: String = "ForgePlateB"`
- L66 `MERGE_CONVERGE_TIME: float = 0.30`
- L67 `MERGE_REVEAL_TIME: float = 0.26`
- L68 `MERGE_FOLD_YAW: float = 88.0`
- L69 `MERGE_FOLD_PITCH: float = 12.0`
- L70 `MERGE_UNFOLD_PITCH: float = 10.0`
- L71 `MERGE_FADE_FROM_YAW: float = 70.0`
- L72 `MERGE_POP_SCALE: float = 0.10`
- L73 `MERGE_BRAND_SCALE: float = 1.32`
- L74 `MERGE_BRAND_DELAY: float = 0.06`
- L75 `MERGE_BRAND_TIME: float = 0.16`
- L76 `MERGE_Z_INDEX: int = 45`
- L79 `SETTLE_FREQUENCY: float = 7.0` — Damping of the merge's fold. Wide enough that the two plates arrive with a small natural overshoot instead of a dead stop.
- L80 `SETTLE_DAMPING: float = 6.5`
- L84 `HOVER_SCALE: float = 1.12` — Hovering only scales and lifts the card: it is never warped, so its footprint - and therefore the size and spacing of the hand - stays exactly as laid out.
- L85 `HOVER_LIFT: float = 18.0`
- L86 `HOVER_TWEEN_TIME: float = 0.12`
- L87 `HOVER_Z_INDEX: int = 20`
- L94 `CARD_BACK_LOGO: Texture2D = preload(` — Emblem painted in the middle of the card back - the side a card shows while it flips over on its way out of the deck. The back itself is drawn by res://Shaders/…
- L98 `CARD_BACK_LOGO_SIZE: float = 34.0` — Side of the square, in card pixels, the emblem is fitted into.

State:
- L99 `_back_logo_texture: Texture2D = null`
- L103 `merge_plate_a: ForgePlate`
- L104 `merge_plate_b: ForgePlate`
- L105 `merge_start_a: Vector2 = Vector2.ZERO`
- L106 `merge_start_b: Vector2 = Vector2.ZERO`
- L107 `merge_start_scale_a: float = 1.0`
- L111 `_host: Control`
- L112 `_bounds: Control`
- L113 `_visual_root: Control`
- L114 `_card_material: ShaderMaterial`
- L115 `_value_label: Label`
- L116 `_icon_row: HBoxContainer`
- L117 `_glow: OutlineGlow`
- L119 `_set_surface_scale: Callable`
- L120 `_refresh_glow: Callable`
- L121 `_restore_hover_if_wanted: Callable`
- L122 `_stop_hover: Callable`
- L123 `_make_visual_copy: Callable`
- L124 `_is_consumed: Callable`
- L126 `_on_draw_landed: Callable`
- L127 `_draw_tween: Tween`
- L128 `_hover_tween: Tween`
- L129 `_nudge_tween: Tween`
- L130 `_is_drawing: bool = false`
- L131 `_is_merging: bool = false`
- L132 `_merge_tween: Tween`
- L133 `_brand_tween: Tween`

Public API:
- L143-172 `bind(host: Control, bounds: Control, visual_root: Control, card_material: ShaderMaterial, value_label: Label, icon_row: HBoxContainer, glow: OutlineGlow, set_surface_scale: Callable, refresh_glow: Callable, restore_hover_if_wanted: Callable, stop_hover: Callable, make_visual_copy: Callable, is_consumed: Callable, on_draw_landed: Callable) -> void` — Hands the animator the nodes and callbacks it drives. Called once from `CardUI._ready()`, after the fake-3D rig exists. The callables are how the animator asks…
- L176-177 `is_drawing() -> bool` — True while the deal flight owns the card transform.
- L181-182 `is_merging() -> bool` — True while the merge owns the card transform.
- L186-187 `centre() -> Vector2` — The card's centre on screen, which is where a merge lands.
- L192-196 `make_merge_plate() -> ForgePlate` — A `ForgePlate` holding a flat copy of the card face, ready to be one of the two cards of a merge. The caller mounts it with `mount_merge_plate()`.
- L202-218 `animate_hover(active: bool) -> void` — One frame of the hover pose. The card is scaled about its bottom-centre and lifted, but never warped, so its footprint stays exactly as laid out. A deal or a me…
- L223-232 `reset_hover_immediate() -> void` — Snaps the card back to its resting transform, so a drag preview starts from the normal pose rather than from an enlarged / lifted hover one.
- L236-239 `kill_hover_tween() -> void` — Kills a hover in flight, leaving the transform where it is.
- L245-251 `update_hover_pivot() -> void` — Scaling around the bottom-centre makes the card grow primarily upward instead of appearing to expand equally in every direction. The outline glow is a child of…
- L262-277 `static card_back_logo_texture() -> Texture2D` — The card-back emblem, guaranteed to carry mipmaps. The back is only ever seen while a card is flipping over, so the emblem is always drawn far smaller than its…
- L284-311 `play_draw(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void` — Deals the card in from `start_offset` (viewport space), flipping it from back to front above its slot so it lands straight in its place. `delay` and `stagger_in…
- L316-322 `finish_draw_immediate() -> void` — Snaps a deal in flight to its resting pose, so a fast player can grab a card without waiting the animation out.
- L326-329 `stop_draw_tween() -> void` — Kills the deal tween without touching the pose it left the card in.
- L334-335 `static drama_for(stagger_index: int) -> float` — How much of the hero reveal a card gets, by its place in the deal: the first card is the one the player reads, the rest cascade in behind it.
- L340-341 `static flight_time_for(stagger_index: int) -> float` — The flight time of a card at this place in the deal, before the accessibility and battle-speed scales shorten it.
- L348-360 `nudge(direction: float) -> void` — A card landed beside this one: the hand answers with a short shove away from the impact along the row and settles back. It never tilts, so a deal cannot bowl th…
- L364-365 `is_nudging() -> bool` — True while a landing nudge owns the card's offset.
- L369-375 `stop_nudge() -> void` — Kills a nudge in flight and puts the card back on its slot.
- L383-405 `apply_draw_pose(t: float, start_offset: Vector2, arc: float, drama: float = 0.0) -> void` — One frame of the deal: the card cuts in on a single low arc, holds its back to the viewer until it is most of the way home, then turns face up, catches one blad…
- L410-420 `apply_flat_pose() -> void` — Puts the card back on the layout grid: flat, opaque, at 1:1 surface resolution and back in the ordinary draw order.
- L425-428 `set_tilt(yaw: float, pitch: float) -> void` — Pushes a fake-3D orientation into the warp shader. Only the deal, the merge and a hover reset ever move it away from flat, so a resting card is never warped.
- L434-475 `play_merge(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void` — Merges two cards into this one, starting from where the player let the carried card go. The two plates drift together and fold edge on, this card takes over fro…
- L479-483 `finish_merge_immediate() -> void` — Ends a merge at once, leaving the card flat, visible and grabbable.
- L488-491 `kill_merge_tween() -> void` — Kills the merge tween without ending the forge state, for teardown on `CardUI._exit_tree()`.
- L496-500 `cancel_on_consume() -> void` — Drops any deal or merge still in flight, so a card that is leaving the hand is never left invisible by a forge that was cancelled mid-burn.
- L506-512 `mount_merge_plate(plate: ForgePlate, start_centre: Vector2, plate_name: String) -> void` — Parents one of the two cards of a merge under the bounds and puts its centre at `start_centre` (viewport space). The plates are posed in viewport space, where t…
- L517-522 `pose_converge(u: float) -> void` — One frame of the two cards drifting into each other: they travel flat, then bank and fold to edge on as they meet, fading out over the last stretch of the fold.
- L527-536 `pose_reveal(u: float) -> void` — One frame of this card swinging open out of the fold: it continues the same fold back to flat while it returns to full strength and swells to its resting size.
- L540-544 `clear_merge_plates() -> void` — Frees both plates of the merge, so nothing of it is left on a resting card.
- L552-553 `static fold_visibility(yaw: float) -> float` — How much of a card folded to `yaw` should be drawn. A card near edge on has nothing left facing the viewer but its own pale border and its content squeezed into…
- L558-560 `static settle(x: float) -> float` — A damped settle, so a merge's fold arrives with a small natural overshoot instead of a dead stop. `x` is the normalised progress, 0 to 1.
- L564-566 `static ease_out_cubic(x: float) -> float` — Easing: quick to start, easing into the end.
- L570-574 `static ease_in_out_cubic(x: float) -> float` — Easing: slow, fast, slow.
- L578-580 `static ease_out_quart(x: float) -> float` — Easing: a sharper start than `ease_out_cubic`, for the deal's travel.
- L584-586 `static quadratic_bezier(a: Vector2, control: Vector2, b: Vector2, t: float) -> Vector2` — A quadratic Bezier from `a` to `b`, pulled towards `control` by `t`.

Private:
- L589-590 `_beat`
- L594-595 `_detent`
- L599-601 `_edge_flare`
- L605-607 `_consumed`
- L610-616 `_finish_draw`
- L619-623 `_apply_nudge`
- L627-633 `_set_light`
- L636-639 `_finish_merge`
- L642-644 `_discard_merge_plate`
- L647-662 `_pose_merge_plate`
- L665-676 `_on_merge_folded`
- L679-683 `_put_forge_plates_behind_card`
- L686-703 `_start_brand_pop`
- L706-715 `_end_forge_state`

Uses: AccessibilityProfile, ForgePlate, OutlineGlow
Used by: GDTest/CardDrawAnimationTest.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/PileViewerPopup.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

