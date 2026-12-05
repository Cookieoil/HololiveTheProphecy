<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`757` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L41 `DRAW_FLIGHT_TIME: float = CardAnimator.DRAW_FLIGHT_TIME` — A drawn card is dealt in from beyond the right edge of the hand and flips from back to front in mid-air, landing straight in its slot: it never stops in the mid…
- L42 `DRAW_START_YAW: float = CardAnimator.DRAW_START_YAW`
- L43 `DRAW_START_PITCH: float = CardAnimator.DRAW_START_PITCH`
- L44 `DRAW_START_BANK: float = CardAnimator.DRAW_START_BANK`
- L45 `DRAW_START_SCALE: float = CardAnimator.DRAW_START_SCALE`
- L46 `DRAW_ARC_BASE: float = CardAnimator.DRAW_ARC_BASE`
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
- L104 `hover_visual: PanelContainer`
- L105 `icon_row: HBoxContainer`
- L106 `art: TextureRect`
- L107 `value_label: Label`
- L108 `merge_glow: Panel`
- L109 `bounds: Control`

State:
- L79 `card: Card`
- L80 `hand_bar: HandBar`
- L82 `_slide_tween: Tween`
- L85 `_hover_wanted: bool = false`
- L86 `_pick_selectable: bool = false`
- L87 `_flash_active: bool = false`
- L89 `_flash_hostile: bool = false`
- L90 `_keyboard_selected: bool = false`
- L92 `_drag_in_progress: bool = false`
- L93 `_is_consumed: bool = false`
- L94 `_return_tween: Tween`
- L95 `_return_layer: CanvasLayer`
- L96 `_glow: OutlineGlow`
- L97 `_value_tween: Tween`
- L98 `_animator: CardAnimator = CardAnimator.new()`
- L101 `_visual_root: Control`
- L102 `_rig: CardSurfaceRig`

Public API:
- L184-190 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L196-198 `set_keyboard_selected(active: bool) -> void` — Lights this card while the keyboard is holding it (HandBar's `set_keyboard_selection`). Deliberately a separate flag from the pick prompt's highlight, so the tw…
- L205-208 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L216-231 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L234-235 `is_consumed() -> bool`
- L269-270 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L360-375 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L391-392 `is_drawing() -> bool`
- L395-396 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void`
- L429-430 `is_merging() -> bool`
- L433-434 `centre() -> Vector2`
- L437-438 `make_merge_plate() -> ForgePlate`
- L441-448 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L481-484 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L112-153 `_ready`
- L156-163 `_process`
- L166-178 `_refresh_glow`
- L238-245 `_gui_input`
- L248-258 `_exit_tree`
- L261-264 `_style_card_panel`
- L273-288 `_style_merge_glow`
- L301-319 `_build_fake_3d_rig`
- L324-333 `_on_card_mouse_entered`
- L336-341 `_on_card_mouse_exited`
- L346-347 `_animate_hover`
- L352-353 `_reset_hover_immediate`
- L378-381 `_stop_slide`
- L384-386 `_on_viewport_resized`
- L399-400 `_finish_draw_immediate`
- L403-405 `_stop_pose_tweens`
- L408-411 `_stop_hover_for_animation`
- L414-416 `_restore_hover_if_wanted`
- L419-420 `_apply_draw_pose`
- L423-424 `_settle`
- L451-452 `_finish_merge_immediate`
- L455-456 `_mount_merge_plate`
- L459-460 `_pose_converge`
- L463-464 `_fold_visibility`
- L467-468 `_pose_reveal`
- L471-472 `_clear_merge_plates`
- L487-488 `_refresh`
- L495-528 `_get_drag_data`
- L531-544 `_make_drag_preview`
- L550-569 `_make_visual_copy`
- L574-596 `_notification`
- L599-605 `_restore_if_unconsumed`
- L608-618 `_cancel_return_animation`
- L621-663 `_animate_return_to_hand`
- L666-677 `_on_return_finished`
- L682-701 `_can_drop_data`
- L704-725 `_drop_data`
- L732-735 `_resolve_hand_bar`
- L744-755 `_on_card_value_changed`

Uses: AccessibilityProfile, Card, CardAnimator, CardDrag, CardFace, CardIconCatalog, CardSurfaceRig, ForgePlate, GameState, HandBar, OutlineGlow
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/InventoryHeldPreview.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg

