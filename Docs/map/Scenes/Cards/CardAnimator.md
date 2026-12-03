<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardAnimator.gd` — `class_name CardAnimator` extends `RefCounted`

`580` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the fake-3D deal flight and the two-card merge choreography for one `CardUI`. Extracted from `Scenes/Cards/CardUI.gd` so the card widget stays focused on l…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L10 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L11 `RENDER_SUPERSAMPLE: float = 2.0`
- L13 `DRAW_FLIGHT_TIME: float = 0.42`
- L14 `DRAW_ROTATION_DELAY: float = 0.22`
- L15 `DRAW_START_YAW: float = 168.0`
- L16 `DRAW_START_PITCH: float = 20.0`
- L17 `DRAW_MID_PITCH: float = -7.0`
- L18 `DRAW_START_BANK: float = 15.0`
- L19 `DRAW_START_SCALE: float = 0.74`
- L20 `DRAW_POP_SCALE: float = 0.035`
- L21 `DRAW_FADE_IN: float = 0.12`
- L22 `DRAW_ARC_BASE: float = 78.0`
- L23 `DRAW_ARC_STEP: float = 10.0`
- L24 `DRAW_ARC_SWING: float = 0.34`
- L25 `DRAW_Z_BASE: int = 30`
- L26 `SETTLE_FREQUENCY: float = 7.0`
- L27 `SETTLE_DAMPING: float = 6.5`
- L29 `FORGE_PLATE_A: String = "ForgePlateA"`
- L30 `FORGE_PLATE_B: String = "ForgePlateB"`
- L31 `MERGE_CONVERGE_TIME: float = 0.30`
- L32 `MERGE_REVEAL_TIME: float = 0.26`
- L33 `MERGE_FOLD_YAW: float = 88.0`
- L34 `MERGE_FOLD_PITCH: float = 12.0`
- L35 `MERGE_UNFOLD_PITCH: float = 10.0`
- L36 `MERGE_FADE_FROM_YAW: float = 70.0`
- L37 `MERGE_POP_SCALE: float = 0.10`
- L38 `MERGE_BRAND_SCALE: float = 1.32`
- L39 `MERGE_BRAND_DELAY: float = 0.06`
- L40 `MERGE_BRAND_TIME: float = 0.16`
- L41 `MERGE_Z_INDEX: int = 45`
- L45 `HOVER_SCALE: float = 1.12` — Hovering only scales and lifts the card: it is never warped, so its footprint - and therefore the size and spacing of the hand - stays exactly as laid out.
- L46 `HOVER_LIFT: float = 18.0`
- L47 `HOVER_TWEEN_TIME: float = 0.12`
- L48 `HOVER_Z_INDEX: int = 20`
- L55 `CARD_BACK_LOGO: Texture2D = preload(` — Emblem painted in the middle of the card back - the side a card shows while it flips over on its way out of the deck. The back itself is drawn by res://Shaders/…
- L59 `CARD_BACK_LOGO_SIZE: float = 34.0` — Side of the square, in card pixels, the emblem is fitted into.

State:
- L60 `_back_logo_texture: Texture2D = null`
- L64 `merge_plate_a: ForgePlate`
- L65 `merge_plate_b: ForgePlate`
- L66 `merge_start_a: Vector2 = Vector2.ZERO`
- L67 `merge_start_b: Vector2 = Vector2.ZERO`
- L68 `merge_start_scale_a: float = 1.0`
- L72 `_host: Control`
- L73 `_bounds: Control`
- L74 `_visual_root: Control`
- L75 `_card_material: ShaderMaterial`
- L76 `_value_label: Label`
- L77 `_icon_row: HBoxContainer`
- L78 `_glow: OutlineGlow`
- L80 `_set_surface_scale: Callable`
- L81 `_refresh_glow: Callable`
- L82 `_restore_hover_if_wanted: Callable`
- L83 `_stop_hover: Callable`
- L84 `_make_visual_copy: Callable`
- L85 `_is_consumed: Callable`
- L87 `_draw_tween: Tween`
- L88 `_hover_tween: Tween`
- L89 `_is_drawing: bool = false`
- L90 `_is_merging: bool = false`
- L91 `_merge_tween: Tween`
- L92 `_brand_tween: Tween`

Public API:
- L101-128 `bind(host: Control, bounds: Control, visual_root: Control, card_material: ShaderMaterial, value_label: Label, icon_row: HBoxContainer, glow: OutlineGlow, set_surface_scale: Callable, refresh_glow: Callable, restore_hover_if_wanted: Callable, stop_hover: Callable, make_visual_copy: Callable, is_consumed: Callable) -> void` — Hands the animator the nodes and callbacks it drives. Called once from `CardUI._ready()`, after the fake-3D rig exists. The callables are how the animator asks…
- L132-133 `is_drawing() -> bool` — True while the deal flight owns the card transform.
- L137-138 `is_merging() -> bool` — True while the merge owns the card transform.
- L142-143 `centre() -> Vector2` — The card's centre on screen, which is where a merge lands.
- L148-155 `make_merge_plate() -> ForgePlate` — A `ForgePlate` holding a flat copy of the card face, ready to be one of the two cards of a merge. The caller mounts it with `mount_merge_plate()`.
- L161-179 `animate_hover(active: bool) -> void` — One frame of the hover pose. The card is scaled about its bottom-centre and lifted, but never warped, so its footprint stays exactly as laid out. A deal or a me…
- L184-192 `reset_hover_immediate() -> void` — Snaps the card back to its resting transform, so a drag preview starts from the normal pose rather than from an enlarged / lifted hover one.
- L196-199 `kill_hover_tween() -> void` — Kills a hover in flight, leaving the transform where it is.
- L205-211 `update_hover_pivot() -> void` — Scaling around the bottom-centre makes the card grow primarily upward instead of appearing to expand equally in every direction. The outline glow is a child of…
- L222-237 `static card_back_logo_texture() -> Texture2D` — The card-back emblem, guaranteed to carry mipmaps. The back is only ever seen while a card is flipping over, so the emblem is always drawn far smaller than its…
- L244-265 `play_draw(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void` — Deals the card in from `start_offset` (viewport space), flipping it from back to front in mid-air so it lands straight in its slot. `delay` and `stagger_index`…
- L270-276 `finish_draw_immediate() -> void` — Snaps a deal in flight to its resting pose, so a fast player can grab a card without waiting the animation out.
- L280-283 `stop_draw_tween() -> void` — Kills the deal tween without touching the pose it left the card in.
- L289-301 `apply_draw_pose(t: float, start_offset: Vector2, arc: float) -> void` — One frame of the deal: the card travels a quadratic Bezier from `start_offset` into its slot while it flips from `DRAW_START_YAW` to flat, banks back to level a…
- L306-315 `apply_flat_pose() -> void` — Puts the card back on the layout grid: flat, opaque, at 1:1 surface resolution and back in the ordinary draw order.
- L320-323 `set_tilt(yaw: float, pitch: float) -> void` — Pushes a fake-3D orientation into the warp shader. Only the deal, the merge and a hover reset ever move it away from flat, so a resting card is never warped.
- L329-370 `play_merge(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void` — Merges two cards into this one, starting from where the player let the carried card go. The two plates drift together and fold edge on, this card takes over fro…
- L374-378 `finish_merge_immediate() -> void` — Ends a merge at once, leaving the card flat, visible and grabbable.
- L383-386 `kill_merge_tween() -> void` — Kills the merge tween without ending the forge state, for teardown on `CardUI._exit_tree()`.
- L391-394 `cancel_on_consume() -> void` — Drops any deal or merge still in flight, so a card that is leaving the hand is never left invisible by a forge that was cancelled mid-burn.
- L400-406 `mount_merge_plate(plate: ForgePlate, start_centre: Vector2, plate_name: String) -> void` — Parents one of the two cards of a merge under the bounds and puts its centre at `start_centre` (viewport space). The plates are posed in viewport space, where t…
- L411-416 `pose_converge(u: float) -> void` — One frame of the two cards drifting into each other: they travel flat, then bank and fold to edge on as they meet, fading out over the last stretch of the fold.
- L421-430 `pose_reveal(u: float) -> void` — One frame of this card swinging open out of the fold: it continues the same fold back to flat while it returns to full strength and swells to its resting size.
- L434-438 `clear_merge_plates() -> void` — Frees both plates of the merge, so nothing of it is left on a resting card.
- L446-447 `static fold_visibility(yaw: float) -> float` — How much of a card folded to `yaw` should be drawn. A card near edge on has nothing left facing the viewer but its own pale border and its content squeezed into…
- L452-454 `static settle(x: float) -> float` — A critically damped settle, so the flip arrives with a small natural overshoot instead of a dead stop. `x` is the normalised progress, 0 to 1.
- L458-460 `static ease_out_cubic(x: float) -> float` — Easing: quick to start, easing into the end.
- L464-468 `static ease_in_out_cubic(x: float) -> float` — Easing: slow, fast, slow.
- L472-474 `static ease_out_quart(x: float) -> float` — Easing: a sharper start than `ease_out_cubic`, for the deal's travel.
- L478-480 `static quadratic_bezier(a: Vector2, control: Vector2, b: Vector2, t: float) -> Vector2` — A quadratic Bezier from `a` to `b`, pulled towards `control` by `t`.

Private:
- L484-488 `_consumed`
- L491-496 `_finish_draw`
- L499-502 `_finish_merge`
- L505-507 `_discard_merge_plate`
- L510-525 `_pose_merge_plate`
- L528-539 `_on_merge_folded`
- L542-546 `_put_forge_plates_behind_card`
- L549-566 `_start_brand_pop`
- L569-578 `_end_forge_state`

Uses: AccessibilityProfile, ForgePlate, OutlineGlow
Used by: Scenes/Cards/CardUI.gd, Scenes/HUD/PileViewerPopup.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

