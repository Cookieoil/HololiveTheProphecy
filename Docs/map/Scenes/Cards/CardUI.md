<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`710` lines · [back to the map](../../../CODEBASE_MAP.md)

> Visual representation of one Card in hand. Drag source (play / merge) and drop target (merge only). The card is rendered into an offscreen SubViewport and that…

Sections: Signals · Fake-3D rig · Draw animation · Merge animation · Card frame · Card back · Consumed guard · Fake-3D rig · (+9 more)

Signals:
- L15 `draw_landed(card: Card)` — A deal that was in flight has seated: the card is flat, in its slot and visible. HandBar answers by nudging the cards either side of it.

Constants:
- L18 `DRAG_PREVIEW_SIZE: Vector2 = Vector2(100, 145)`
- L19 `DRAG_PREVIEW_SCALE: float = 1.04`
- L20 `DRAG_SOURCE_ALPHA: float = 0.0 # Hide the source card`
- L21 `RETURN_TWEEN_TIME: float = 0.18`
- L22 `RETURN_CANVAS_LAYER: int = 100`
- L23 `PLACEHOLDER_ICON: Texture2D`
- L25 `HOVER_SCALE: float = CardAnimator.HOVER_SCALE`
- L26 `HOVER_LIFT: float = CardAnimator.HOVER_LIFT`
- L27 `HOVER_TWEEN_TIME: float = CardAnimator.HOVER_TWEEN_TIME`
- L28 `HOVER_Z_INDEX: int = CardAnimator.HOVER_Z_INDEX`
- L33 `CARD_SIZE: Vector2 = CardSurfaceRig.CARD_SIZE` — The card face's layout, borrowed from the rig that composites it (Scenes/Cards/CardSurfaceRig.gd), so the numbers a layout reads and the numbers the surface is…
- L34 `CARD_CORNER_RADIUS: float = CardSurfaceRig.CORNER_RADIUS`
- L35 `CARD_PADDING: Vector2 = CardSurfaceRig.CARD_PADDING`
- L36 `QUAD_SIZE: Vector2 = CardSurfaceRig.QUAD_SIZE`
- L40 `RENDER_SUPERSAMPLE: float = 2.0` — Offscreen supersampling used only while the deal is in flight, so the text and borders stay crisp under the perspective warp. A resting card renders at the canv…
- L47 `DRAW_FLIGHT_TIME: float = CardAnimator.DRAW_FLIGHT_TIME` — A drawn card is dealt in from beyond the right edge of the hand, hangs above its slot as it turns from back to front, then tucks into place: it never stops in t…
- L48 `DRAW_REVEAL_FLIGHT_TIME: float = CardAnimator.DRAW_REVEAL_FLIGHT_TIME`
- L49 `DRAW_START_YAW: float = CardAnimator.DRAW_START_YAW`
- L50 `DRAW_START_PITCH: float = CardAnimator.DRAW_START_PITCH`
- L51 `DRAW_START_BANK: float = CardAnimator.DRAW_START_BANK`
- L52 `DRAW_START_SCALE: float = CardAnimator.DRAW_START_SCALE`
- L53 `DRAW_ARC_BASE: float = CardAnimator.DRAW_ARC_BASE`
- L57 `FORGE_PLATE_A: String = CardAnimator.FORGE_PLATE_A`
- L58 `FORGE_PLATE_B: String = CardAnimator.FORGE_PLATE_B`
- L59 `MERGE_CONVERGE_TIME: float = CardAnimator.MERGE_CONVERGE_TIME`
- L60 `MERGE_FOLD_YAW: float = CardAnimator.MERGE_FOLD_YAW`
- L61 `MERGE_FADE_FROM_YAW: float = CardAnimator.MERGE_FADE_FROM_YAW`
- L67 `CARD_BG_COLOR: Color = CardFace.FRAME_BG_COLOR` — The frame every card wears, borrowed from the painter in Scenes/Cards/CardFace.gd: the hand and a pile list draw the same frame, so the numbers live in one plac…
- L68 `CARD_BORDER_COLOR: Color = CardFace.FRAME_BORDER_COLOR`
- L69 `CARD_BORDER_WIDTH: int = CardFace.FRAME_BORDER_WIDTH`
- L70 `CARD_BOX_RADIUS: int = CardFace.FRAME_CORNER_RADIUS`
- L74 `CARD_BACK_LOGO: Texture2D = CardAnimator.CARD_BACK_LOGO`
- L75 `CARD_BACK_LOGO_SIZE: float = CardAnimator.CARD_BACK_LOGO_SIZE`

Exports:
- L78 `icon_catalog: CardIconCatalog`
- L84 `value_change_delay: float = 0.35` — How long the value label waits before it re-renders after a runtime value change (e.g. an enemy card debuff), mirroring the unit hit-reaction delay so the numbe…

Onready:
- L107 `hover_visual: PanelContainer`
- L108 `icon_row: HBoxContainer`
- L109 `art: TextureRect`
- L110 `value_label: Label`
- L111 `merge_glow: Panel`
- L112 `bounds: Control`

State:
- L86 `card: Card`
- L87 `hand_bar: HandBar`
- L89 `_slide_tween: Tween`
- L90 `_hover_wanted: bool = false`
- L91 `_pick_selectable: bool = false`
- L92 `_flash_active: bool = false`
- L93 `_flash_hostile: bool = false`
- L94 `_keyboard_selected: bool = false`
- L96 `_drag_in_progress: bool = false`
- L97 `_is_consumed: bool = false`
- L98 `_return_tween: Tween`
- L99 `_return_layer: CanvasLayer`
- L100 `_glow: OutlineGlow`
- L101 `_value_tween: Tween`
- L102 `_animator: CardAnimator = CardAnimator.new()`
- L104 `_visual_root: Control`
- L105 `_rig: CardSurfaceRig`

Public API:
- L179-183 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L189-191 `set_keyboard_selected(active: bool) -> void` — Lights this card while the keyboard is holding it (HandBar's `set_keyboard_selection`). Deliberately a separate flag from the pick prompt's highlight, so the tw…
- L198-201 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L209-224 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L227-228 `is_consumed() -> bool`
- L261-262 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L335-350 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L366-367 `is_drawing() -> bool`
- L370-371 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void`
- L376-377 `nudge(direction: float) -> void` — A neighbouring card just landed beside this one: this card answers with a short shove and roll and settles back (see CardAnimator.nudge).
- L380-381 `is_nudging() -> bool`
- L415-416 `is_merging() -> bool`
- L419-420 `centre() -> Vector2`
- L423-424 `make_merge_plate() -> ForgePlate`
- L427-434 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L467-470 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L115-149 `_ready`
- L152-158 `_process`
- L161-173 `_refresh_glow`
- L231-238 `_gui_input`
- L241-251 `_exit_tree`
- L254-256 `_style_card_panel`
- L265-280 `_style_merge_glow`
- L285-300 `_build_fake_3d_rig`
- L305-312 `_on_card_mouse_entered`
- L315-320 `_on_card_mouse_exited`
- L323-324 `_animate_hover`
- L327-328 `_reset_hover_immediate`
- L353-356 `_stop_slide`
- L359-361 `_on_viewport_resized`
- L384-385 `_finish_draw_immediate`
- L388-391 `_stop_pose_tweens`
- L394-397 `_stop_hover_for_animation`
- L400-402 `_restore_hover_if_wanted`
- L405-406 `_apply_draw_pose`
- L409-410 `_settle`
- L437-438 `_finish_merge_immediate`
- L441-442 `_mount_merge_plate`
- L445-446 `_pose_converge`
- L449-450 `_fold_visibility`
- L453-454 `_pose_reveal`
- L457-458 `_clear_merge_plates`
- L473-474 `_refresh`
- L481-503 `_get_drag_data`
- L506-518 `_make_drag_preview`
- L520-541 `_make_visual_copy`
- L546-566 `_notification`
- L569-575 `_restore_if_unconsumed`
- L578-588 `_cancel_return_animation`
- L591-631 `_animate_return_to_hand`
- L634-644 `_on_return_finished`
- L649-668 `_can_drop_data`
- L671-686 `_drop_data`
- L689-692 `_resolve_hand_bar`
- L697-708 `_on_card_value_changed`

Uses: AccessibilityProfile, Card, CardAnimator, CardDrag, CardFace, CardIconCatalog, CardSurfaceRig, ForgePlate, GameState, HandBar, OutlineGlow
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/Cards/HandBar.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg

