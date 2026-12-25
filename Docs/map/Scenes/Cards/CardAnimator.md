<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardAnimator.gd` — `class_name CardAnimator` extends `RefCounted`

`687` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the fake-3D deal flight and the two-card merge choreography for one `CardUI`. Extracted from `Scenes/Cards/CardUI.gd` so the card widget stays focused on l…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L10 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L11 `RENDER_SUPERSAMPLE: float = 2.0`
- L15 `DRAW_Z_BASE: int = 30` — The deal's motion and its light live in `CardDrawMotion`; the animator only stacks cards in depth and applies what that class samples.
- L18 `SHEEN_OFF: float = -1.0` — The value `sheen_progress` rests at, which the shader reads as no gleam at all.
- L20 `FORGE_PLATE_A: String = "ForgePlateA"`
- L21 `FORGE_PLATE_B: String = "ForgePlateB"`
- L22 `MERGE_CONVERGE_TIME: float = 0.30`
- L23 `MERGE_REVEAL_TIME: float = 0.26`
- L24 `MERGE_FOLD_YAW: float = 88.0`
- L25 `MERGE_FOLD_PITCH: float = 12.0`
- L26 `MERGE_UNFOLD_PITCH: float = 10.0`
- L27 `MERGE_FADE_FROM_YAW: float = 70.0`
- L28 `MERGE_POP_SCALE: float = 0.10`
- L29 `MERGE_BRAND_SCALE: float = 1.32`
- L30 `MERGE_BRAND_DELAY: float = 0.06`
- L31 `MERGE_BRAND_TIME: float = 0.16`
- L32 `MERGE_Z_INDEX: int = 45`
- L35 `SETTLE_FREQUENCY: float = 7.0` — Damping of the merge's fold. Wide enough that the two plates arrive with a small natural overshoot instead of a dead stop.
- L36 `SETTLE_DAMPING: float = 6.5`
- L40 `HOVER_SCALE: float = 1.12` — Hovering only scales and lifts the card: it is never warped, so its footprint - and therefore the size and spacing of the hand - stays exactly as laid out.
- L41 `HOVER_LIFT: float = 18.0`
- L42 `HOVER_TWEEN_TIME: float = 0.12`
- L43 `HOVER_Z_INDEX: int = 20`
- L50 `CARD_BACK_LOGO: Texture2D = preload(` — Emblem painted in the middle of the card back - the side a card shows while it flips over on its way out of the deck. The back itself is drawn by res://Shaders/…
- L54 `CARD_BACK_LOGO_SIZE: float = 34.0` — Side of the square, in card pixels, the emblem is fitted into.

State:
- L55 `_back_logo_texture: Texture2D = null`
- L59 `merge_plate_a: ForgePlate`
- L60 `merge_plate_b: ForgePlate`
- L61 `merge_start_a: Vector2 = Vector2.ZERO`
- L62 `merge_start_b: Vector2 = Vector2.ZERO`
- L63 `merge_start_scale_a: float = 1.0`
- L67 `_host: Control`
- L68 `_bounds: Control`
- L69 `_visual_root: Control`
- L70 `_card_material: ShaderMaterial`
- L71 `_value_label: Label`
- L72 `_icon_row: HBoxContainer`
- L73 `_glow: OutlineGlow`
- L75 `_set_surface_scale: Callable`
- L76 `_refresh_glow: Callable`
- L77 `_restore_hover_if_wanted: Callable`
- L78 `_stop_hover: Callable`
- L79 `_make_visual_copy: Callable`
- L80 `_is_consumed: Callable`
- L82 `_draw_tween: Tween`
- L83 `_light_tween: Tween`
- L84 `_hover_tween: Tween`
- L85 `_is_drawing: bool = false`
- L86 `_is_merging: bool = false`
- L87 `_merge_tween: Tween`
- L88 `_brand_tween: Tween`
- L89 `_draw_index: int = 0`
- L90 `_light_batch: int = 1`
- L91 `_light_progress: float = 0.0`

Public API:
- L100-128 `bind(host: Control, bounds: Control, visual_root: Control, card_material: ShaderMaterial, value_label: Label, icon_row: HBoxContainer, glow: OutlineGlow, set_surface_scale: Callable, refresh_glow: Callable, restore_hover_if_wanted: Callable, stop_hover: Callable, make_visual_copy: Callable, is_consumed: Callable) -> void` — Hands the animator the nodes and callbacks it drives. Called once from `CardUI._ready()`, after the fake-3D rig exists. The callables are how the animator asks…
- L133-146 `configure_draw_light() -> void` — Writes the deal's light into a fresh card's material, at rest. Every value here is a parameter the band and the glint move later; a card that is never dealt kee…
- L150-151 `is_drawing() -> bool` — True while the deal flight owns the card transform.
- L155-156 `is_merging() -> bool` — True while the merge owns the card transform.
- L160-161 `centre() -> Vector2` — The card's centre on screen, which is where a merge lands.
- L166-170 `make_merge_plate() -> ForgePlate` — A `ForgePlate` holding a flat copy of the card face, ready to be one of the two cards of a merge. The caller mounts it with `mount_merge_plate()`.
- L176-192 `animate_hover(active: bool) -> void` — One frame of the hover pose. The card is scaled about its bottom-centre and lifted, but never warped, so its footprint stays exactly as laid out. A deal or a me…
- L197-206 `reset_hover_immediate() -> void` — Snaps the card back to its resting transform, so a drag preview starts from the normal pose rather than from an enlarged / lifted hover one.
- L210-213 `kill_hover_tween() -> void` — Kills a hover in flight, leaving the transform where it is.
- L219-225 `update_hover_pivot() -> void` — Scaling around the bottom-centre makes the card grow primarily upward instead of appearing to expand equally in every direction. The outline glow is a child of…
- L236-251 `static card_back_logo_texture() -> Texture2D` — The card-back emblem, guaranteed to carry mipmaps. The back is only ever seen while a card is flipping over, so the emblem is always drawn far smaller than its…
- L260-285 `play_draw(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0, batch_total: int = 0) -> void` — Deals the card in from `start_offset` (viewport space), flipping it from back to front above its slot so it lands straight in its place. `delay` and `stagger_in…
- L291-299 `finish_draw_immediate() -> void` — Snaps a deal in flight to its resting pose, so a fast player can grab a card without waiting the animation out. The light goes with it: a grabbed card must not…
- L303-306 `stop_draw_tween() -> void` — Kills the deal tween without touching the pose it left the card in.
- L312-319 `start_draw_light(stagger_index: int, batch_total: int) -> void` — Runs the deal's light band from the top, for the whole batch. A second clock on purpose: the pose can land and the hand become playable while the band is still…
- L326-335 `retarget_draw_batch(batch_total: int) -> void` — Re-spans the deal's light for a batch that grew after this card started. The band's position is a pure function of its progress, so restarting from where it is…
- L340-355 `apply_draw_light(progress: float, batch_total: int) -> void` — One frame of the deal's light. `progress` is batch-normalised, so every card of the deal evaluates the same band and the row reads as one roll of light instead…
- L359-364 `reset_draw_lighting() -> void` — Puts the deal's light back to rest: band off the hand and the glint at its idle values.
- L368-371 `stop_draw_light() -> void` — Kills the deal's light tween where it is, for a card that is being consumed.
- L377-385 `apply_draw_pose(t: float, start_offset: Vector2, stagger_index: int = 0) -> void` — One frame of the deal: the card cuts in on a low arch, holds its back to the viewer until it is most of the way home, crosses face-up with momentum still in han…
- L390-400 `apply_flat_pose() -> void` — Puts the card back on the layout grid: flat, opaque, at 1:1 surface resolution and back in the ordinary draw order.
- L405-408 `set_tilt(yaw: float, pitch: float) -> void` — Pushes a fake-3D orientation into the warp shader. Only the deal, the merge and a hover reset ever move it away from flat, so a resting card is never warped.
- L413-415 `set_sheen(progress: float) -> void` — Pushes the gloss ribbon's position into the warp shader. 0 is the stripe entering past the bottom-left corner, 1 the moment it has left by the top-right one, an…
- L421-462 `play_merge(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void` — Merges two cards into this one, starting from where the player let the carried card go. The two plates drift together and fold edge on, this card takes over fro…
- L466-470 `finish_merge_immediate() -> void` — Ends a merge at once, leaving the card flat, visible and grabbable.
- L475-478 `kill_merge_tween() -> void` — Kills the merge tween without ending the forge state, for teardown on `CardUI._exit_tree()`.
- L483-488 `cancel_on_consume() -> void` — Drops any deal or merge still in flight, so a card that is leaving the hand is never left invisible by a forge that was cancelled mid-burn.
- L494-500 `mount_merge_plate(plate: ForgePlate, start_centre: Vector2, plate_name: String) -> void` — Parents one of the two cards of a merge under the bounds and puts its centre at `start_centre` (viewport space). The plates are posed in viewport space, where t…
- L505-510 `pose_converge(u: float) -> void` — One frame of the two cards drifting into each other: they travel flat, then bank and fold to edge on as they meet, fading out over the last stretch of the fold.
- L515-525 `pose_reveal(u: float) -> void` — One frame of this card swinging open out of the fold: it continues the same fold back to flat while it returns to full strength and swells to its resting size.
- L529-533 `clear_merge_plates() -> void` — Frees both plates of the merge, so nothing of it is left on a resting card.
- L541-542 `static fold_visibility(yaw: float) -> float` — How much of a card folded to `yaw` should be drawn. A card near edge on has nothing left facing the viewer but its own pale border and its content squeezed into…
- L547-549 `static settle(x: float) -> float` — A damped settle, so a merge's fold arrives with a small natural overshoot instead of a dead stop. `x` is the normalised progress, 0 to 1.
- L553-555 `static ease_out_cubic(x: float) -> float` — Easing: quick to start, easing into the end.
- L559-563 `static ease_in_out_cubic(x: float) -> float` — Easing: slow, fast, slow.

Private:
- L570-571 `_light_is_wanted`
- L575-590 `_run_draw_light`
- L593-595 `_consumed`
- L598-603 `_finish_draw`
- L606-609 `_finish_merge`
- L612-614 `_discard_merge_plate`
- L617-632 `_pose_merge_plate`
- L635-646 `_on_merge_folded`
- L649-653 `_put_forge_plates_behind_card`
- L656-673 `_start_brand_pop`
- L676-685 `_end_forge_state`

Uses: AccessibilityProfile, CardDrawMotion, ForgePlate, OutlineGlow
Used by: GDTest/CardDrawAnimationTest.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/PileViewerPopup.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

