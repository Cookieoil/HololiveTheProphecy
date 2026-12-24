<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`692` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L41 `DRAW_FLIGHT_TIME: float = CardAnimator.DRAW_FLIGHT_TIME` — A drawn card is dealt in from beyond the right edge of the hand, hangs above its slot as it turns from back to front, then tucks into place: it never stops in t…
- L42 `DRAW_REVEAL_FLIGHT_TIME: float = CardAnimator.DRAW_REVEAL_FLIGHT_TIME`
- L43 `DRAW_START_YAW: float = CardAnimator.DRAW_START_YAW`
- L44 `DRAW_START_PITCH: float = CardAnimator.DRAW_START_PITCH`
- L45 `DRAW_START_BANK: float = CardAnimator.DRAW_START_BANK`
- L46 `DRAW_START_SCALE: float = CardAnimator.DRAW_START_SCALE`
- L47 `DRAW_ARC_BASE: float = CardAnimator.DRAW_ARC_BASE`
- L51 `FORGE_PLATE_A: String = CardAnimator.FORGE_PLATE_A`
- L52 `FORGE_PLATE_B: String = CardAnimator.FORGE_PLATE_B`
- L53 `MERGE_CONVERGE_TIME: float = CardAnimator.MERGE_CONVERGE_TIME`
- L54 `MERGE_FOLD_YAW: float = CardAnimator.MERGE_FOLD_YAW`
- L55 `MERGE_FADE_FROM_YAW: float = CardAnimator.MERGE_FADE_FROM_YAW`
- L61 `CARD_BG_COLOR: Color = CardFace.FRAME_BG_COLOR` — The frame every card wears, borrowed from the painter in Scenes/Cards/CardFace.gd: the hand and a pile list draw the same frame, so the numbers live in one plac…
- L62 `CARD_BORDER_COLOR: Color = CardFace.FRAME_BORDER_COLOR`
- L63 `CARD_BORDER_WIDTH: int = CardFace.FRAME_BORDER_WIDTH`
- L64 `CARD_BOX_RADIUS: int = CardFace.FRAME_CORNER_RADIUS`
- L68 `CARD_BACK_LOGO: Texture2D = CardAnimator.CARD_BACK_LOGO`
- L69 `CARD_BACK_LOGO_SIZE: float = CardAnimator.CARD_BACK_LOGO_SIZE`

Exports:
- L72 `icon_catalog: CardIconCatalog`
- L78 `value_change_delay: float = 0.35` — How long the value label waits before it re-renders after a runtime value change (e.g. an enemy card debuff), mirroring the unit hit-reaction delay so the numbe…

Onready:
- L101 `hover_visual: PanelContainer`
- L102 `icon_row: HBoxContainer`
- L103 `art: TextureRect`
- L104 `value_label: Label`
- L105 `merge_glow: Panel`
- L106 `bounds: Control`

State:
- L80 `card: Card`
- L81 `hand_bar: HandBar`
- L83 `_slide_tween: Tween`
- L84 `_hover_wanted: bool = false`
- L85 `_pick_selectable: bool = false`
- L86 `_flash_active: bool = false`
- L87 `_flash_hostile: bool = false`
- L88 `_keyboard_selected: bool = false`
- L90 `_drag_in_progress: bool = false`
- L91 `_is_consumed: bool = false`
- L92 `_return_tween: Tween`
- L93 `_return_layer: CanvasLayer`
- L94 `_glow: OutlineGlow`
- L95 `_value_tween: Tween`
- L96 `_animator: CardAnimator = CardAnimator.new()`
- L98 `_visual_root: Control`
- L99 `_rig: CardSurfaceRig`

Public API:
- L172-176 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L182-184 `set_keyboard_selected(active: bool) -> void` — Lights this card while the keyboard is holding it (HandBar's `set_keyboard_selection`). Deliberately a separate flag from the pick prompt's highlight, so the tw…
- L191-194 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L202-217 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L220-221 `is_consumed() -> bool`
- L254-255 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L328-343 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L359-360 `is_drawing() -> bool`
- L363-364 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void`
- L397-398 `is_merging() -> bool`
- L401-402 `centre() -> Vector2`
- L405-406 `make_merge_plate() -> ForgePlate`
- L409-416 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L449-452 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L109-142 `_ready`
- L145-151 `_process`
- L154-166 `_refresh_glow`
- L224-231 `_gui_input`
- L234-244 `_exit_tree`
- L247-249 `_style_card_panel`
- L258-273 `_style_merge_glow`
- L278-293 `_build_fake_3d_rig`
- L298-305 `_on_card_mouse_entered`
- L308-313 `_on_card_mouse_exited`
- L316-317 `_animate_hover`
- L320-321 `_reset_hover_immediate`
- L346-349 `_stop_slide`
- L352-354 `_on_viewport_resized`
- L367-368 `_finish_draw_immediate`
- L371-373 `_stop_pose_tweens`
- L376-379 `_stop_hover_for_animation`
- L382-384 `_restore_hover_if_wanted`
- L387-388 `_apply_draw_pose`
- L391-392 `_settle`
- L419-420 `_finish_merge_immediate`
- L423-424 `_mount_merge_plate`
- L427-428 `_pose_converge`
- L431-432 `_fold_visibility`
- L435-436 `_pose_reveal`
- L439-440 `_clear_merge_plates`
- L455-456 `_refresh`
- L463-485 `_get_drag_data`
- L488-500 `_make_drag_preview`
- L502-523 `_make_visual_copy`
- L528-548 `_notification`
- L551-557 `_restore_if_unconsumed`
- L560-570 `_cancel_return_animation`
- L573-613 `_animate_return_to_hand`
- L616-626 `_on_return_finished`
- L631-650 `_can_drop_data`
- L653-668 `_drop_data`
- L671-674 `_resolve_hand_bar`
- L679-690 `_on_card_value_changed`

Uses: AccessibilityProfile, Card, CardAnimator, CardDrag, CardFace, CardIconCatalog, CardSurfaceRig, ForgePlate, GameState, HandBar, OutlineGlow
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/Cards/HandBar.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg

