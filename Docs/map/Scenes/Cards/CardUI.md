<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`694` lines · [back to the map](../../../CODEBASE_MAP.md)

> Visual representation of one Card in hand. Drag source (play / merge) and drop target (merge only). The card is rendered into an offscreen SubViewport and that…

Sections: Fake-3D rig · Draw animation · Merge animation · Card frame · Card back · Consumed guard · Fake-3D rig · Hover Animation · (+8 more)

Constants:
- L12 `DRAG_PREVIEW_SIZE: Vector2 = Vector2(100, 145)`
- L13 `DRAG_PREVIEW_SCALE: float = 1.04`
- L14 `DRAG_SOURCE_ALPHA: float = 0.0 # Hide the source card`
- L15 `RETURN_TWEEN_TIME: float = 0.18`
- L16 `RETURN_CANVAS_LAYER: int = UiLayers.CARD_DRAG_RETURN`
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
- L53 `MERGE_REVEAL_TIME: float = CardAnimator.MERGE_REVEAL_TIME`
- L59 `CARD_BG_COLOR: Color = CardFace.FRAME_BG_COLOR` — The frame every card wears, borrowed from the painter in Scenes/Cards/CardFace.gd: the hand and a pile list draw the same frame, so the numbers live in one plac…
- L60 `CARD_BORDER_COLOR: Color = CardFace.FRAME_BORDER_COLOR`
- L61 `CARD_BORDER_WIDTH: int = CardFace.FRAME_BORDER_WIDTH`
- L62 `CARD_BOX_RADIUS: int = CardFace.FRAME_CORNER_RADIUS`
- L66 `CARD_BACK_LOGO: Texture2D = CardAnimator.CARD_BACK_LOGO`
- L67 `CARD_BACK_LOGO_SIZE: float = CardAnimator.CARD_BACK_LOGO_SIZE`

Exports:
- L70 `icon_catalog: CardIconCatalog`
- L76 `value_change_delay: float = 0.35` — How long the value label waits before it re-renders after a runtime value change (e.g. an enemy card debuff), mirroring the unit hit-reaction delay so the numbe…

Onready:
- L99 `hover_visual: PanelContainer`
- L100 `icon_row: HBoxContainer`
- L101 `art: TextureRect`
- L102 `value_label: Label`
- L103 `merge_glow: Panel`
- L104 `bounds: Control`

State:
- L78 `card: Card`
- L79 `hand_bar: HandBar`
- L81 `_slide_tween: Tween`
- L82 `_hover_wanted: bool = false`
- L83 `_pick_selectable: bool = false`
- L84 `_flash_active: bool = false`
- L85 `_flash_hostile: bool = false`
- L86 `_keyboard_selected: bool = false`
- L88 `_drag_in_progress: bool = false`
- L89 `_is_consumed: bool = false`
- L90 `_return_tween: Tween`
- L91 `_return_layer: CanvasLayer`
- L92 `_glow: OutlineGlow`
- L93 `_value_tween: Tween`
- L94 `_animator: CardAnimator = CardAnimator.new()`
- L96 `_visual_root: Control`
- L97 `_rig: CardSurfaceRig`

Public API:
- L170-174 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L180-182 `set_keyboard_selected(active: bool) -> void` — Lights this card while the keyboard is holding it (HandBar's `set_keyboard_selection`). Deliberately a separate flag from the pick prompt's highlight, so the tw…
- L189-192 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L200-215 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L218-219 `is_consumed() -> bool`
- L252-253 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L326-341 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L357-358 `is_drawing() -> bool`
- L365-368 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0, batch_total: int = 0) -> void` — Deals this card in from `start_offset`, after `delay` seconds, as card `stagger_index` of a deal `batch_total` cards wide. The light band spans that many, so a…
- L373-374 `retarget_draw_batch(batch_total: int) -> void` — Re-spans the deal's light for a batch that grew after this card started, so a burst of draws lights the row as one band instead of one per card.
- L403-404 `is_merging() -> bool`
- L407-408 `centre() -> Vector2`
- L411-412 `make_merge_plate() -> ForgePlate`
- L415-422 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L451-454 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L107-140 `_ready`
- L143-149 `_process`
- L152-164 `_refresh_glow`
- L222-229 `_gui_input`
- L232-242 `_exit_tree`
- L245-247 `_style_card_panel`
- L256-271 `_style_merge_glow`
- L276-291 `_build_fake_3d_rig`
- L296-303 `_on_card_mouse_entered`
- L306-311 `_on_card_mouse_exited`
- L314-315 `_animate_hover`
- L318-319 `_reset_hover_immediate`
- L344-347 `_stop_slide`
- L350-352 `_on_viewport_resized`
- L377-378 `_finish_draw_immediate`
- L381-383 `_stop_pose_tweens`
- L386-389 `_stop_hover_for_animation`
- L392-394 `_restore_hover_if_wanted`
- L397-398 `_apply_draw_pose`
- L425-426 `_finish_merge_immediate`
- L429-430 `_mount_merge_plate`
- L433-434 `_pose_converge`
- L437-438 `_pose_reveal`
- L441-442 `_clear_merge_plates`
- L457-458 `_refresh`
- L465-487 `_get_drag_data`
- L490-502 `_make_drag_preview`
- L504-525 `_make_visual_copy`
- L530-550 `_notification`
- L553-559 `_restore_if_unconsumed`
- L562-572 `_cancel_return_animation`
- L575-615 `_animate_return_to_hand`
- L618-628 `_on_return_finished`
- L633-652 `_can_drop_data`
- L655-670 `_drop_data`
- L673-676 `_resolve_hand_bar`
- L681-692 `_on_card_value_changed`

Uses: AccessibilityProfile, Card, CardAnimator, CardDrag, CardDrawMotion, CardFace, CardIconCatalog, CardSurfaceRig, ForgePlate, GameState, HandBar, OutlineGlow, UiLayers
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/Cards/HandBar.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg

