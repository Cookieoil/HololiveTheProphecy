<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`873` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L110 `hover_visual: PanelContainer`
- L111 `icon_row: HBoxContainer`
- L112 `art: TextureRect`
- L113 `value_label: Label`
- L114 `merge_glow: Panel`
- L115 `bounds: Control`

State:
- L83 `card: Card`
- L84 `hand_bar: HandBar`
- L86 `_slide_tween: Tween`
- L89 `_hover_wanted: bool = false`
- L90 `_pick_selectable: bool = false`
- L91 `_flash_active: bool = false`
- L93 `_flash_hostile: bool = false`
- L94 `_keyboard_selected: bool = false`
- L96 `_drag_in_progress: bool = false`
- L97 `_is_consumed: bool = false`
- L98 `_return_tween: Tween`
- L99 `_return_layer: CanvasLayer`
- L100 `_glow: OutlineGlow`
- L101 `_value_tween: Tween`
- L102 `_animator: CardAnimator = CardAnimator.new()`
- L105 `_visual_root: Control`
- L106 `_card_quad: TextureRect`
- L107 `_card_surface: SubViewport`
- L108 `_card_material: ShaderMaterial`

Public API:
- L187-193 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L199-201 `set_keyboard_selected(active: bool) -> void` — Lights this card while the keyboard is holding it (HandBar's `set_keyboard_selection`). Deliberately a separate flag from the pick prompt's highlight, so the tw…
- L208-211 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L219-234 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L237-238 `is_consumed() -> bool`
- L285-286 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L422-437 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L465-466 `is_drawing() -> bool`
- L469-470 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void`
- L503-504 `is_merging() -> bool`
- L507-508 `centre() -> Vector2`
- L511-512 `make_merge_plate() -> ForgePlate`
- L515-522 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L555-558 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L118-156 `_ready`
- L159-166 `_process`
- L169-181 `_refresh_glow`
- L241-248 `_gui_input`
- L251-261 `_exit_tree`
- L264-280 `_style_card_panel`
- L289-304 `_style_merge_glow`
- L321-381 `_build_fake_3d_rig`
- L386-395 `_on_card_mouse_entered`
- L398-403 `_on_card_mouse_exited`
- L408-409 `_animate_hover`
- L414-415 `_reset_hover_immediate`
- L440-443 `_stop_slide`
- L451-460 `_set_surface_scale`
- L473-474 `_finish_draw_immediate`
- L477-479 `_stop_pose_tweens`
- L482-485 `_stop_hover_for_animation`
- L488-490 `_restore_hover_if_wanted`
- L493-494 `_apply_draw_pose`
- L497-498 `_settle`
- L525-526 `_finish_merge_immediate`
- L529-530 `_mount_merge_plate`
- L533-534 `_pose_converge`
- L537-538 `_fold_visibility`
- L541-542 `_pose_reveal`
- L545-546 `_clear_merge_plates`
- L561-570 `_refresh`
- L573-598 `_build_stars_and_indicators`
- L603-636 `_get_drag_data`
- L639-652 `_make_drag_preview`
- L658-677 `_make_visual_copy`
- L680-685 `_set_mouse_filter_recursive`
- L690-712 `_notification`
- L715-721 `_restore_if_unconsumed`
- L724-734 `_cancel_return_animation`
- L737-779 `_animate_return_to_hand`
- L782-793 `_on_return_finished`
- L798-817 `_can_drop_data`
- L820-841 `_drop_data`
- L848-851 `_resolve_hand_bar`
- L860-871 `_on_card_value_changed`

Uses: Card, CardAnimator, CardDrag, CardIconCatalog, ForgePlate, GameState, HandBar, OutlineGlow
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, Scenes/Cards/HandBar.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Shaders/FakeCard3D.gdshader

