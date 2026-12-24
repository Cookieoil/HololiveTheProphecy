<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardAnimator.gd` — `class_name CardAnimator` extends `RefCounted`

`721` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the fake-3D deal flight and the two-card merge choreography for one `CardUI`. Extracted from `Scenes/Cards/CardUI.gd` so the card widget stays focused on l…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L10 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L11 `RENDER_SUPERSAMPLE: float = 2.0`
- L13 `DRAW_FLIGHT_TIME: float = 0.42`
- L16 `DRAW_REVEAL_FLIGHT_TIME: float = 0.58` — A lone draw is the turn's whole reward, so it flies slower and hangs higher than the cards of a batch, which cascade past each other.
- L20 `DRAW_PULL_END: float = 0.30` — Beat 1 ends when the card crests its apex above the slot, beat 2 when the reveal is over and the tuck into the hand begins. Three beats with their own easing ar…
- L21 `DRAW_APEX_END: float = 0.66`
- L23 `DRAW_APEX_LIFT: float = 22.0` — How far above its slot a card hangs while it turns over.
- L24 `DRAW_REVEAL_LIFT: float = 8.0`
- L27 `DRAW_HANG_DRIFT: float = 0.16` — How much of the tuck the card has drifted through by the end of the reveal, so the hang is a slow float instead of a freeze.
- L29 `DRAW_SEAT_SWING: float = 5.0` — Sideways bow of the tuck, so the card seats along a curve instead of dropping.
- L30 `DRAW_START_YAW: float = 168.0`
- L31 `DRAW_HOLD_YAW: float = 150.0`
- L32 `DRAW_START_PITCH: float = 20.0`
- L33 `DRAW_MID_PITCH: float = -7.0`
- L34 `DRAW_START_BANK: float = 15.0`
- L36 `DRAW_SEAT_BANK: float = 4.0` — Counter-roll the card answers its own landing with.
- L37 `DRAW_START_SCALE: float = 0.74`
- L38 `DRAW_APEX_GAIN: float = 0.05`
- L39 `DRAW_REVEAL_GAIN: float = 0.08`
- L41 `DRAW_STRETCH: float = 0.06` — The card stretches along its travel while it is fast and squashes as it seats.
- L42 `DRAW_LANDING_SQUASH: float = 0.045`
- L44 `DRAW_LANDING_FLUTTER: float = 5.0` — Pitch flutter of the cardstock after it comes to rest.
- L45 `DRAW_FADE_IN: float = 0.12`
- L46 `DRAW_ARC_BASE: float = 78.0`
- L47 `DRAW_ARC_STEP: float = 10.0`
- L48 `DRAW_ARC_SWING: float = 0.34`
- L52 `DRAW_DRAMA_FALLOFF: float = 0.3` — How steeply the drama falls off along a deal: the first card gets the full hero reveal, the cards behind it tuck in tighter so a full hand still lands inside th…
- L53 `DRAW_Z_BASE: int = 30`
- L55 `GLINT_BASE: float = 0.55` — SYNC: FakeCard3D.gdshader's `glint_strength` default; only a reveal adds to it.
- L58 `GLINT_FLIP_FLASH: float = 0.8` — The lacquer sheen swells while the face turns toward the viewer and is gone once the card is flat, so the reveal catches the light.
- L59 `GLINT_FLIP_CENTER: float = 116.0`
- L60 `GLINT_FLIP_WIDTH: float = 32.0`
- L62 `NUDGE_TIME: float = 0.2` — A neighbour answers a card landing beside it with a short shove and roll.
- L63 `NUDGE_PUSH: float = 3.0`
- L64 `NUDGE_BANK: float = 3.0`
- L65 `SETTLE_FREQUENCY: float = 7.0`
- L66 `SETTLE_DAMPING: float = 6.5`
- L68 `FORGE_PLATE_A: String = "ForgePlateA"`
- L69 `FORGE_PLATE_B: String = "ForgePlateB"`
- L70 `MERGE_CONVERGE_TIME: float = 0.30`
- L71 `MERGE_REVEAL_TIME: float = 0.26`
- L72 `MERGE_FOLD_YAW: float = 88.0`
- L73 `MERGE_FOLD_PITCH: float = 12.0`
- L74 `MERGE_UNFOLD_PITCH: float = 10.0`
- L75 `MERGE_FADE_FROM_YAW: float = 70.0`
- L76 `MERGE_POP_SCALE: float = 0.10`
- L77 `MERGE_BRAND_SCALE: float = 1.32`
- L78 `MERGE_BRAND_DELAY: float = 0.06`
- L79 `MERGE_BRAND_TIME: float = 0.16`
- L80 `MERGE_Z_INDEX: int = 45`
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
- L284-309 `play_draw(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void` — Deals the card in from `start_offset` (viewport space), flipping it from back to front above its slot so it lands straight in its place. `delay` and `stagger_in…
- L314-320 `finish_draw_immediate() -> void` — Snaps a deal in flight to its resting pose, so a fast player can grab a card without waiting the animation out.
- L324-327 `stop_draw_tween() -> void` — Kills the deal tween without touching the pose it left the card in.
- L332-333 `static drama_for(stagger_index: int) -> float` — How much of the hero reveal a card gets, by its place in the deal: the first card is the one the player reads, the rest cascade in behind it.
- L338-339 `static flight_time_for(stagger_index: int) -> float` — The flight time of a card at this place in the deal, before the accessibility and battle-speed scales shorten it.
- L345-357 `nudge(direction: float) -> void` — A card landed beside this one: the hand answers with a short shove away from the impact and a roll that settles back. A deal or a merge owns the transform while…
- L361-362 `is_nudging() -> bool` — True while a landing nudge owns the card's offset.
- L366-372 `stop_nudge() -> void` — Kills a nudge in flight and puts the card back on its slot.
- L380-412 `apply_draw_pose(t: float, start_offset: Vector2, arc: float, drama: float = 0.0) -> void` — One frame of the deal, in three beats: the card whips out of the deck toward an apex above its slot (pull), turns over while it hangs there and catches the ligh…
- L417-427 `apply_flat_pose() -> void` — Puts the card back on the layout grid: flat, opaque, at 1:1 surface resolution and back in the ordinary draw order.
- L432-435 `set_tilt(yaw: float, pitch: float) -> void` — Pushes a fake-3D orientation into the warp shader. Only the deal, the merge and a hover reset ever move it away from flat, so a resting card is never warped.
- L441-482 `play_merge(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void` — Merges two cards into this one, starting from where the player let the carried card go. The two plates drift together and fold edge on, this card takes over fro…
- L486-490 `finish_merge_immediate() -> void` — Ends a merge at once, leaving the card flat, visible and grabbable.
- L495-498 `kill_merge_tween() -> void` — Kills the merge tween without ending the forge state, for teardown on `CardUI._exit_tree()`.
- L503-507 `cancel_on_consume() -> void` — Drops any deal or merge still in flight, so a card that is leaving the hand is never left invisible by a forge that was cancelled mid-burn.
- L513-519 `mount_merge_plate(plate: ForgePlate, start_centre: Vector2, plate_name: String) -> void` — Parents one of the two cards of a merge under the bounds and puts its centre at `start_centre` (viewport space). The plates are posed in viewport space, where t…
- L524-529 `pose_converge(u: float) -> void` — One frame of the two cards drifting into each other: they travel flat, then bank and fold to edge on as they meet, fading out over the last stretch of the fold.
- L534-543 `pose_reveal(u: float) -> void` — One frame of this card swinging open out of the fold: it continues the same fold back to flat while it returns to full strength and swells to its resting size.
- L547-551 `clear_merge_plates() -> void` — Frees both plates of the merge, so nothing of it is left on a resting card.
- L559-560 `static fold_visibility(yaw: float) -> float` — How much of a card folded to `yaw` should be drawn. A card near edge on has nothing left facing the viewer but its own pale border and its content squeezed into…
- L565-567 `static settle(x: float) -> float` — A critically damped settle, so the flip arrives with a small natural overshoot instead of a dead stop. `x` is the normalised progress, 0 to 1.
- L571-573 `static ease_out_cubic(x: float) -> float` — Easing: quick to start, easing into the end.
- L577-581 `static ease_in_out_cubic(x: float) -> float` — Easing: slow, fast, slow.
- L585-587 `static ease_out_quart(x: float) -> float` — Easing: a sharper start than `ease_out_cubic`, for the deal's travel.
- L591-593 `static quadratic_bezier(a: Vector2, control: Vector2, b: Vector2, t: float) -> Vector2` — A quadratic Bezier from `a` to `b`, pulled towards `control` by `t`.

Private:
- L596-597 `_beat`
- L601-604 `_landing_squash`
- L607-609 `_flip_glint`
- L613-615 `_consumed`
- L618-624 `_finish_draw`
- L627-632 `_apply_nudge`
- L635-637 `_set_glint`
- L640-643 `_finish_merge`
- L646-648 `_discard_merge_plate`
- L651-666 `_pose_merge_plate`
- L669-680 `_on_merge_folded`
- L683-687 `_put_forge_plates_behind_card`
- L690-707 `_start_brand_pop`
- L710-719 `_end_forge_state`

Uses: AccessibilityProfile, ForgePlate, OutlineGlow
Used by: GDTest/CardDrawAnimationTest.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/PileViewerPopup.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

