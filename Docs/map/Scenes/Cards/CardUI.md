<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`864` lines · [back to the map](../../../CODEBASE_MAP.md)

> Visual representation of one Card in hand. Drag source (play / merge) and drop target (merge only). The card is rendered into an offscreen SubViewport and that…

Sections: Fake-3D rig · Draw animation · Merge animation · Card frame · Card back · Consumed guard · Fake-3D rig · Hover Animation · (+9 more)

Signals:
- L12 `play_requested(card: Card)`

Constants:
- L14 `DRAG_PREVIEW_SIZE: Vector2 = Vector2(100, 145)`
- L15 `DRAG_PREVIEW_SCALE: float = 1.04`
- L16 `DRAG_SOURCE_ALPHA: float = 0.0 # Hide the source card`
- L17 `RETURN_TWEEN_TIME: float = 0.18`
- L18 `RETURN_CANVAS_LAYER: int = 100`
- L19 `PLACEHOLDER_ICON: Texture2D`
- L21 `HOVER_SCALE: float = CardAnimator.HOVER_SCALE`
- L22 `HOVER_LIFT: float = CardAnimator.HOVER_LIFT`
- L23 `HOVER_TWEEN_TIME: float = CardAnimator.HOVER_TWEEN_TIME`
- L24 `HOVER_Z_INDEX: int = CardAnimator.HOVER_Z_INDEX`
- L27 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L28 `CARD_CORNER_RADIUS: float = 6.0`
- L31 `CARD_PADDING: Vector2 = Vector2(20, 20)` — Transparent padding around the card body, so a strongly tilted card has room to stretch its near corners inside the quad instead of being clipped.
- L33 `QUAD_SIZE: Vector2 = Vector2(140, 185)` — Padded quad (and matching SubViewport logical size) in logical pixels.
- L36 `RENDER_SUPERSAMPLE: float = 2.0` — Offscreen supersampling used only while the deal is in flight, so the text and borders stay crisp under the perspective warp. A resting card renders 1:1.
- L37 `FAKE_3D_SHADER: Shader`
- L44 `DRAW_FLIGHT_TIME: float = CardAnimator.DRAW_FLIGHT_TIME` — A drawn card is dealt in from beyond the right edge of the hand and flips from back to front in mid-air, landing straight in its slot: it never stops in the mid…
- L45 `DRAW_START_YAW: float = CardAnimator.DRAW_START_YAW`
- L46 `DRAW_START_PITCH: float = CardAnimator.DRAW_START_PITCH`
- L47 `DRAW_START_BANK: float = CardAnimator.DRAW_START_BANK`
- L48 `DRAW_START_SCALE: float = CardAnimator.DRAW_START_SCALE`
- L49 `DRAW_ARC_BASE: float = CardAnimator.DRAW_ARC_BASE`
- L53 `FORGE_PLATE_A: String = CardAnimator.FORGE_PLATE_A`
- L54 `FORGE_PLATE_B: String = CardAnimator.FORGE_PLATE_B`
- L55 `MERGE_CONVERGE_TIME: float = CardAnimator.MERGE_CONVERGE_TIME`
- L56 `MERGE_FOLD_YAW: float = CardAnimator.MERGE_FOLD_YAW`
- L57 `MERGE_FADE_FROM_YAW: float = CardAnimator.MERGE_FADE_FROM_YAW`
- L64 `CARD_BG_COLOR: Color = Color(0.16, 0.18, 0.22, 0.96)` — Every card wears the same frame, whatever it has been through. Merging used to repaint the frame (gilded for a merge, cyan for a free-play card), which made a m…
- L65 `CARD_BORDER_COLOR: Color = Color(0.75, 0.78, 0.85, 1.0)`
- L66 `CARD_BORDER_WIDTH: int = 2`
- L67 `CARD_BOX_RADIUS: int = 6`
- L71 `CARD_BACK_LOGO: Texture2D = CardAnimator.CARD_BACK_LOGO`
- L72 `CARD_BACK_LOGO_SIZE: float = CardAnimator.CARD_BACK_LOGO_SIZE`

Exports:
- L75 `icon_catalog: CardIconCatalog`
- L81 `value_change_delay: float = 0.35` — How long the value label waits before it re-renders after a runtime value change (e.g. an enemy card debuff), mirroring the unit hit-reaction delay so the numbe…

Onready:
- L109 `hover_visual: PanelContainer`
- L110 `icon_row: HBoxContainer`
- L111 `art: TextureRect`
- L112 `value_label: Label`
- L113 `merge_glow: Panel`
- L114 `bounds: Control`

State:
- L83 `card: Card`
- L84 `hand_bar: HandBar`
- L86 `_slide_tween: Tween`
- L89 `_hover_wanted: bool = false`
- L90 `_pick_selectable: bool = false`
- L91 `_flash_active: bool = false`
- L93 `_flash_hostile: bool = false`
- L95 `_drag_in_progress: bool = false`
- L96 `_is_consumed: bool = false`
- L97 `_return_tween: Tween`
- L98 `_return_layer: CanvasLayer`
- L99 `_glow: OutlineGlow`
- L100 `_value_tween: Tween`
- L101 `_animator: CardAnimator = CardAnimator.new()`
- L104 `_visual_root: Control`
- L105 `_card_quad: TextureRect`
- L106 `_card_surface: SubViewport`
- L107 `_card_material: ShaderMaterial`

Public API:
- L186-192 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L199-202 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L210-225 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L228-229 `is_consumed() -> bool`
- L276-277 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L413-428 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L456-457 `is_drawing() -> bool`
- L460-461 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void`
- L494-495 `is_merging() -> bool`
- L498-499 `centre() -> Vector2`
- L502-503 `make_merge_plate() -> ForgePlate`
- L506-513 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L546-549 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L117-155 `_ready`
- L158-165 `_process`
- L168-180 `_refresh_glow`
- L232-239 `_gui_input`
- L242-252 `_exit_tree`
- L255-271 `_style_card_panel`
- L280-295 `_style_merge_glow`
- L312-372 `_build_fake_3d_rig`
- L377-386 `_on_card_mouse_entered`
- L389-394 `_on_card_mouse_exited`
- L399-400 `_animate_hover`
- L405-406 `_reset_hover_immediate`
- L431-434 `_stop_slide`
- L442-451 `_set_surface_scale`
- L464-465 `_finish_draw_immediate`
- L468-470 `_stop_pose_tweens`
- L473-476 `_stop_hover_for_animation`
- L479-481 `_restore_hover_if_wanted`
- L484-485 `_apply_draw_pose`
- L488-489 `_settle`
- L516-517 `_finish_merge_immediate`
- L520-521 `_mount_merge_plate`
- L524-525 `_pose_converge`
- L528-529 `_fold_visibility`
- L532-533 `_pose_reveal`
- L536-537 `_clear_merge_plates`
- L552-561 `_refresh`
- L564-589 `_build_stars_and_indicators`
- L594-627 `_get_drag_data`
- L630-643 `_make_drag_preview`
- L649-668 `_make_visual_copy`
- L671-676 `_set_mouse_filter_recursive`
- L681-703 `_notification`
- L706-712 `_restore_if_unconsumed`
- L715-725 `_cancel_return_animation`
- L728-770 `_animate_return_to_hand`
- L773-784 `_on_return_finished`
- L789-808 `_can_drop_data`
- L811-832 `_drop_data`
- L839-842 `_resolve_hand_bar`
- L851-862 `_on_card_value_changed`

Uses: Card, CardAnimator, CardDrag, CardIconCatalog, ForgePlate, GameState, HandBar, OutlineGlow
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, Scenes/Cards/HandBar.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Shaders/FakeCard3D.gdshader

