<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardAnimator.gd` — `class_name CardAnimator` extends `RefCounted`

`676` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the fake-3D deal flight and the two-card merge choreography for one `CardUI`. Extracted from `Scenes/Cards/CardUI.gd` so the card widget stays focused on l…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L10 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L11 `RENDER_SUPERSAMPLE: float = 2.0`
- L15 `DRAW_Z_BASE: int = 30` — The deal's motion and its light live in `CardDrawMotion`; the animator only stacks cards in depth and applies what that class samples.
- L18 `SHEEN_OFF: float = -1.0` — The value `sheen_progress` rests at, which the shader reads as no gleam at all.
- L20 `FORGE_PLATE_A: String = "ForgePlateA"`
- L21 `FORGE_PLATE_B: String = "ForgePlateB"`
- L23 `MERGE_CONVERGE_TIME: float = CardMergeMotion.CONVERGE_TIME` — SYNC: CardMergeMotion owns the merge's numbers; these only name them for the tween clock.
- L24 `MERGE_REVEAL_TIME: float = CardMergeMotion.REVEAL_TIME`
- L25 `MERGE_BRAND_SCALE: float = 1.32`
- L26 `MERGE_BRAND_DELAY: float = 0.06`
- L27 `MERGE_BRAND_TIME: float = 0.16`
- L28 `MERGE_Z_INDEX: int = 45`
- L32 `HOVER_SCALE: float = 1.12` — Hovering only scales and lifts the card: it is never warped, so its footprint - and therefore the size and spacing of the hand - stays exactly as laid out.
- L33 `HOVER_LIFT: float = 18.0`
- L34 `HOVER_TWEEN_TIME: float = 0.12`
- L35 `HOVER_Z_INDEX: int = 20`
- L42 `CARD_BACK_LOGO: Texture2D = preload(` — Emblem painted in the middle of the card back - the side a card shows while it flips over on its way out of the deck. The back itself is drawn by res://Shaders/…
- L46 `CARD_BACK_LOGO_SIZE: float = 34.0` — Side of the square, in card pixels, the emblem is fitted into.

State:
- L47 `_back_logo_texture: Texture2D = null`
- L51 `merge_plate_a: ForgePlate`
- L52 `merge_plate_b: ForgePlate`
- L53 `merge_start_a: Vector2 = Vector2.ZERO`
- L54 `merge_start_b: Vector2 = Vector2.ZERO`
- L55 `merge_start_scale_a: float = 1.0`
- L59 `_host: Control`
- L60 `_bounds: Control`
- L61 `_visual_root: Control`
- L62 `_card_material: ShaderMaterial`
- L63 `_value_label: Label`
- L64 `_icon_row: HBoxContainer`
- L65 `_glow: OutlineGlow`
- L67 `_set_surface_scale: Callable`
- L68 `_refresh_glow: Callable`
- L69 `_restore_hover_if_wanted: Callable`
- L70 `_stop_hover: Callable`
- L71 `_make_visual_copy: Callable`
- L72 `_is_consumed: Callable`
- L74 `_draw_tween: Tween`
- L75 `_light_tween: Tween`
- L76 `_hover_tween: Tween`
- L77 `_is_drawing: bool = false`
- L78 `_is_merging: bool = false`
- L79 `_merge_tween: Tween`
- L80 `_brand_tween: Tween`
- L81 `_draw_index: int = 0`
- L82 `_light_batch: int = 1`
- L83 `_light_progress: float = 0.0`

Public API:
- L92-120 `bind(host: Control, bounds: Control, visual_root: Control, card_material: ShaderMaterial, value_label: Label, icon_row: HBoxContainer, glow: OutlineGlow, set_surface_scale: Callable, refresh_glow: Callable, restore_hover_if_wanted: Callable, stop_hover: Callable, make_visual_copy: Callable, is_consumed: Callable) -> void` — Hands the animator the nodes and callbacks it drives. Called once from `CardUI._ready()`, after the fake-3D rig exists. The callables are how the animator asks…
- L125-138 `configure_draw_light() -> void` — Writes the deal's light into a fresh card's material, at rest. Every value here is a parameter the band and the glint move later; a card that is never dealt kee…
- L142-143 `is_drawing() -> bool` — True while the deal flight owns the card transform.
- L147-148 `is_merging() -> bool` — True while the merge owns the card transform.
- L152-153 `centre() -> Vector2` — The card's centre on screen, which is where a merge lands.
- L158-162 `make_merge_plate() -> ForgePlate` — A `ForgePlate` holding a flat copy of the card face, ready to be one of the two cards of a merge. The caller mounts it with `mount_merge_plate()`.
- L168-184 `animate_hover(active: bool) -> void` — One frame of the hover pose. The card is scaled about its bottom-centre and lifted, but never warped, so its footprint stays exactly as laid out. A deal or a me…
- L189-198 `reset_hover_immediate() -> void` — Snaps the card back to its resting transform, so a drag preview starts from the normal pose rather than from an enlarged / lifted hover one.
- L202-205 `kill_hover_tween() -> void` — Kills a hover in flight, leaving the transform where it is.
- L211-217 `update_hover_pivot() -> void` — Scaling around the bottom-centre makes the card grow primarily upward instead of appearing to expand equally in every direction. The outline glow is a child of…
- L228-243 `static card_back_logo_texture() -> Texture2D` — The card-back emblem, guaranteed to carry mipmaps. The back is only ever seen while a card is flipping over, so the emblem is always drawn far smaller than its…
- L252-277 `play_draw(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0, batch_total: int = 0) -> void` — Deals the card in from `start_offset` (viewport space), flipping it from back to front above its slot so it lands straight in its place. `delay` and `stagger_in…
- L283-291 `finish_draw_immediate() -> void` — Snaps a deal in flight to its resting pose, so a fast player can grab a card without waiting the animation out. The light goes with it: a grabbed card must not…
- L295-298 `stop_draw_tween() -> void` — Kills the deal tween without touching the pose it left the card in.
- L304-311 `start_draw_light(stagger_index: int, batch_total: int) -> void` — Runs the deal's light band from the top, for the whole batch. A second clock on purpose: the pose can land and the hand become playable while the band is still…
- L318-327 `retarget_draw_batch(batch_total: int) -> void` — Re-spans the deal's light for a batch that grew after this card started. The band's position is a pure function of its progress, so restarting from where it is…
- L332-347 `apply_draw_light(progress: float, batch_total: int) -> void` — One frame of the deal's light. `progress` is batch-normalised, so every card of the deal evaluates the same band and the row reads as one roll of light instead…
- L352-358 `reset_draw_lighting() -> void` — Puts the deal's light back to rest: band off the hand and the glint at its idle values. The merge's band shares these uniforms, so this is also what hands a car…
- L362-365 `stop_draw_light() -> void` — Kills the deal's light tween where it is, for a card that is being consumed.
- L371-379 `apply_draw_pose(t: float, start_offset: Vector2, stagger_index: int = 0) -> void` — One frame of the deal: the card cuts in on a low arch, holds its back to the viewer until it is most of the way home, crosses face-up with momentum still in han…
- L384-394 `apply_flat_pose() -> void` — Puts the card back on the layout grid: flat, opaque, at 1:1 surface resolution and back in the ordinary draw order.
- L399-402 `set_tilt(yaw: float, pitch: float) -> void` — Pushes a fake-3D orientation into the warp shader. Only the deal, the merge and a hover reset ever move it away from flat, so a resting card is never warped.
- L407-409 `set_sheen(progress: float) -> void` — Pushes the gloss ribbon's position into the warp shader. 0 is the stripe entering past the bottom-left corner, 1 the moment it has left by the top-right one, an…
- L415-457 `play_merge(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void` — Merges two cards into this one, starting from where the player let the carried card go. The two plates drift together and fold edge on, this card takes over fro…
- L461-465 `finish_merge_immediate() -> void` — Ends a merge at once, leaving the card flat, visible and grabbable.
- L470-473 `kill_merge_tween() -> void` — Kills the merge tween without ending the forge state, for teardown on `CardUI._exit_tree()`.
- L478-483 `cancel_on_consume() -> void` — Drops any deal or merge still in flight, so a card that is leaving the hand is never left invisible by a forge that was cancelled mid-burn.
- L489-495 `mount_merge_plate(plate: ForgePlate, start_centre: Vector2, plate_name: String) -> void` — Parents one of the two cards of a merge under the bounds and puts its centre at `start_centre` (viewport space). The plates are posed in viewport space, where t…
- L501-505 `pose_converge(u: float) -> void` — One frame of the two cards drifting into each other: they travel flat, then bank and fold to edge on as they meet.
- L511-521 `pose_reveal(u: float) -> void` — One frame of this card turning out of the seam: it takes the fold's edge on the far winding and turns through its printed side to flat, at full strength the who…
- L526-541 `apply_merge_light(u: float) -> void` — One frame of the merge's light: the deal's band, re-measured across the single card the merge leaves. A reduced-flash player gets none of it and the card instea…
- L545-549 `clear_merge_plates() -> void` — Frees both plates of the merge, so nothing of it is left on a resting card.

Private:
- L556-557 `_light_is_wanted`
- L561-576 `_run_draw_light`
- L579-581 `_consumed`
- L584-589 `_finish_draw`
- L592-595 `_finish_merge`
- L598-600 `_discard_merge_plate`
- L603-617 `_pose_merge_plate`
- L621-634 `_on_merge_folded`
- L637-641 `_put_forge_plates_behind_card`
- L644-661 `_start_brand_pop`
- L664-674 `_end_forge_state`

Uses: AccessibilityProfile, CardDrawMotion, CardMergeMotion, ForgePlate, OutlineGlow
Used by: GDTest/CardDrawAnimationTest.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/PileViewerPopup.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

