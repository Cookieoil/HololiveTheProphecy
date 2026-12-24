<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`702` lines · [back to the map](../../../CODEBASE_MAP.md)

> Visual representation of one Card in hand. Drag source (play / merge) and drop target (merge only). The card is rendered into an offscreen SubViewport and that…

Sections: Fake-3D rig · Draw animation · Merge animation · Card frame · Card back · Consumed guard · Fake-3D rig · Hover Animation · (+8 more)

Constants:
- L12 `DRAG_PREVIEW_SIZE: Vector2 = Vector2(100, 145)`
- L13 `DRAG_PREVIEW_SCALE: float = 1.04`
- L14 `DRAG_SOURCE_ALPHA: float = 0.0 # Hide the source card`
- L15 `RETURN_TWEEN_TIME: float = 0.18`
- L16 `RETURN_CANVAS_LAYER: int = 100`
- L17 `PLACEHOLDER_ICON: Texture2D`
- L19 `HOVER_SCALE: float = CardAnimator.HOVER_SCALE`
- L20 `HOVER_LIFT: float = CardAnimator.HOVER_LIFT`
- L21 `HOVER_TWEEN_TIME: float = CardAnimator.HOVER_TWEEN_TIME`
- L22 `HOVER_Z_INDEX: int = CardAnimator.HOVER_Z_INDEX`
- L27 `CARD_SIZE: Vector2 = CardSurfaceRig.CARD_SIZE` — The card face's layout, borrowed from the rig that composites it (Scenes/Cards/CardSurfaceRig.gd), so the numbers a layout reads and the numbers the surface is…
- L28 `CARD_CORNER_RADIUS: float = CardSurfaceRig.CORNER_RADIUS`
- L29 `CARD_PADDING: Vector2 = CardSurfaceRig.CARD_PADDING`
- L30 `QUAD_SIZE: Vector2 = CardSurfaceRig.QUAD_SIZE`
- L34 `RENDER_SUPERSAMPLE: float = 2.0` — Offscreen supersampling used only while the deal is in flight, so the text and borders stay crisp under the perspective warp. A resting card renders at the canv…
- L41 `DRAW_FLIGHT_TIME: float = CardDrawMotion.FLIGHT_TIME` — A drawn card is dealt in from beyond the right edge of the hand, hangs above its slot as it turns from back to front, then tucks into place: it never stops in t…
- L42 `DRAW_REVEAL_FLIGHT_TIME: float = CardDrawMotion.REVEAL_FLIGHT_TIME`
- L43 `DRAW_START_YAW: float = CardDrawMotion.START_YAW`
- L44 `DRAW_START_PITCH: float = CardDrawMotion.START_PITCH`
- L45 `DRAW_START_BANK: float = CardDrawMotion.START_BANK`
- L46 `DRAW_START_SCALE: float = CardDrawMotion.START_SCALE`
- L50 `FORGE_PLATE_A: String = CardAnimator.FORGE_PLATE_A`
- L51 `FORGE_PLATE_B: String = CardAnimator.FORGE_PLATE_B`
- L52 `MERGE_CONVERGE_TIME: float = CardAnimator.MERGE_CONVERGE_TIME`
- L53 `MERGE_FOLD_YAW: float = CardAnimator.MERGE_FOLD_YAW`
- L54 `MERGE_FADE_FROM_YAW: float = CardAnimator.MERGE_FADE_FROM_YAW`
- L60 `CARD_BG_COLOR: Color = CardFace.FRAME_BG_COLOR` — The frame every card wears, borrowed from the painter in Scenes/Cards/CardFace.gd: the hand and a pile list draw the same frame, so the numbers live in one plac…
- L61 `CARD_BORDER_COLOR: Color = CardFace.FRAME_BORDER_COLOR`
- L62 `CARD_BORDER_WIDTH: int = CardFace.FRAME_BORDER_WIDTH`
- L63 `CARD_BOX_RADIUS: int = CardFace.FRAME_CORNER_RADIUS`
- L67 `CARD_BACK_LOGO: Texture2D = CardAnimator.CARD_BACK_LOGO`
- L68 `CARD_BACK_LOGO_SIZE: float = CardAnimator.CARD_BACK_LOGO_SIZE`

Exports:
- L71 `icon_catalog: CardIconCatalog`
- L77 `value_change_delay: float = 0.35` — How long the value label waits before it re-renders after a runtime value change (e.g. an enemy card debuff), mirroring the unit hit-reaction delay so the numbe…

Onready:
- L100 `hover_visual: PanelContainer`
- L101 `icon_row: HBoxContainer`
- L102 `art: TextureRect`
- L103 `value_label: Label`
- L104 `merge_glow: Panel`
- L105 `bounds: Control`

State:
- L79 `card: Card`
- L80 `hand_bar: HandBar`
- L82 `_slide_tween: Tween`
- L83 `_hover_wanted: bool = false`
- L84 `_pick_selectable: bool = false`
- L85 `_flash_active: bool = false`
- L86 `_flash_hostile: bool = false`
- L87 `_keyboard_selected: bool = false`
- L89 `_drag_in_progress: bool = false`
- L90 `_is_consumed: bool = false`
- L91 `_return_tween: Tween`
- L92 `_return_layer: CanvasLayer`
- L93 `_glow: OutlineGlow`
- L94 `_value_tween: Tween`
- L95 `_animator: CardAnimator = CardAnimator.new()`
- L97 `_visual_root: Control`
- L98 `_rig: CardSurfaceRig`

Public API:
- L171-175 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L181-183 `set_keyboard_selected(active: bool) -> void` — Lights this card while the keyboard is holding it (HandBar's `set_keyboard_selection`). Deliberately a separate flag from the pick prompt's highlight, so the tw…
- L190-193 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L201-216 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L219-220 `is_consumed() -> bool`
- L253-254 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L327-342 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L358-359 `is_drawing() -> bool`
- L365-368 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0, batch_total: int = 0) -> void` — Deals this card in from `start_offset`, after `delay` seconds, as card `stagger_index` of a deal `batch_total` cards wide. The light band spans that many, so a…
- L373-374 `retarget_draw_batch(batch_total: int) -> void` — Re-spans the deal's light for a batch that grew after this card started, so a burst of draws lights the row as one band instead of one per card.
- L407-408 `is_merging() -> bool`
- L411-412 `centre() -> Vector2`
- L415-416 `make_merge_plate() -> ForgePlate`
- L419-426 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L459-462 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L108-141 `_ready`
- L144-150 `_process`
- L153-165 `_refresh_glow`
- L223-230 `_gui_input`
- L233-243 `_exit_tree`
- L246-248 `_style_card_panel`
- L257-272 `_style_merge_glow`
- L277-292 `_build_fake_3d_rig`
- L297-304 `_on_card_mouse_entered`
- L307-312 `_on_card_mouse_exited`
- L315-316 `_animate_hover`
- L319-320 `_reset_hover_immediate`
- L345-348 `_stop_slide`
- L351-353 `_on_viewport_resized`
- L377-378 `_finish_draw_immediate`
- L381-383 `_stop_pose_tweens`
- L386-389 `_stop_hover_for_animation`
- L392-394 `_restore_hover_if_wanted`
- L397-398 `_apply_draw_pose`
- L401-402 `_settle`
- L429-430 `_finish_merge_immediate`
- L433-434 `_mount_merge_plate`
- L437-438 `_pose_converge`
- L441-442 `_fold_visibility`
- L445-446 `_pose_reveal`
- L449-450 `_clear_merge_plates`
- L465-466 `_refresh`
- L473-495 `_get_drag_data`
- L498-510 `_make_drag_preview`
- L512-533 `_make_visual_copy`
- L538-558 `_notification`
- L561-567 `_restore_if_unconsumed`
- L570-580 `_cancel_return_animation`
- L583-623 `_animate_return_to_hand`
- L626-636 `_on_return_finished`
- L641-660 `_can_drop_data`
- L663-678 `_drop_data`
- L681-684 `_resolve_hand_bar`
- L689-700 `_on_card_value_changed`

Uses: AccessibilityProfile, Card, CardAnimator, CardDrag, CardDrawMotion, CardFace, CardIconCatalog, CardSurfaceRig, ForgePlate, GameState, HandBar, OutlineGlow
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/Cards/HandBar.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg

