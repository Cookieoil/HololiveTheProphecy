<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`813` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L61 `CARD_BG_COLOR: Color = Color(0.16, 0.18, 0.22, 0.96)` — Every card wears the same frame, whatever it has been through. Merging used to repaint the frame (gilded for a merge, cyan for a free-play card), which made a m…
- L62 `CARD_BORDER_COLOR: Color = Color(0.75, 0.78, 0.85, 1.0)`
- L63 `CARD_BORDER_WIDTH: int = 2`
- L64 `CARD_BOX_RADIUS: int = 6`
- L68 `CARD_BACK_LOGO: Texture2D = CardAnimator.CARD_BACK_LOGO`
- L69 `CARD_BACK_LOGO_SIZE: float = CardAnimator.CARD_BACK_LOGO_SIZE`

Exports:
- L72 `icon_catalog: CardIconCatalog`
- L78 `value_change_delay: float = 0.35` — How long the value label waits before it re-renders after a runtime value change (e.g. an enemy card debuff), mirroring the unit hit-reaction delay so the numbe…

Onready:
- L105 `hover_visual: PanelContainer`
- L106 `icon_row: HBoxContainer`
- L107 `art: TextureRect`
- L108 `value_label: Label`
- L109 `merge_glow: Panel`
- L110 `bounds: Control`

State:
- L80 `card: Card`
- L81 `hand_bar: HandBar`
- L83 `_slide_tween: Tween`
- L86 `_hover_wanted: bool = false`
- L87 `_pick_selectable: bool = false`
- L88 `_flash_active: bool = false`
- L90 `_flash_hostile: bool = false`
- L91 `_keyboard_selected: bool = false`
- L93 `_drag_in_progress: bool = false`
- L94 `_is_consumed: bool = false`
- L95 `_return_tween: Tween`
- L96 `_return_layer: CanvasLayer`
- L97 `_glow: OutlineGlow`
- L98 `_value_tween: Tween`
- L99 `_animator: CardAnimator = CardAnimator.new()`
- L102 `_visual_root: Control`
- L103 `_rig: CardSurfaceRig`

Public API:
- L185-191 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L197-199 `set_keyboard_selected(active: bool) -> void` — Lights this card while the keyboard is holding it (HandBar's `set_keyboard_selection`). Deliberately a separate flag from the pick prompt's highlight, so the tw…
- L206-209 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L217-232 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L235-236 `is_consumed() -> bool`
- L283-284 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L374-389 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L405-406 `is_drawing() -> bool`
- L409-410 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void`
- L443-444 `is_merging() -> bool`
- L447-448 `centre() -> Vector2`
- L451-452 `make_merge_plate() -> ForgePlate`
- L455-462 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L495-498 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L113-154 `_ready`
- L157-164 `_process`
- L167-179 `_refresh_glow`
- L239-246 `_gui_input`
- L249-259 `_exit_tree`
- L262-278 `_style_card_panel`
- L287-302 `_style_merge_glow`
- L315-333 `_build_fake_3d_rig`
- L338-347 `_on_card_mouse_entered`
- L350-355 `_on_card_mouse_exited`
- L360-361 `_animate_hover`
- L366-367 `_reset_hover_immediate`
- L392-395 `_stop_slide`
- L398-400 `_on_viewport_resized`
- L413-414 `_finish_draw_immediate`
- L417-419 `_stop_pose_tweens`
- L422-425 `_stop_hover_for_animation`
- L428-430 `_restore_hover_if_wanted`
- L433-434 `_apply_draw_pose`
- L437-438 `_settle`
- L465-466 `_finish_merge_immediate`
- L469-470 `_mount_merge_plate`
- L473-474 `_pose_converge`
- L477-478 `_fold_visibility`
- L481-482 `_pose_reveal`
- L485-486 `_clear_merge_plates`
- L501-510 `_refresh`
- L513-538 `_build_stars_and_indicators`
- L543-576 `_get_drag_data`
- L579-592 `_make_drag_preview`
- L598-617 `_make_visual_copy`
- L620-625 `_set_mouse_filter_recursive`
- L630-652 `_notification`
- L655-661 `_restore_if_unconsumed`
- L664-674 `_cancel_return_animation`
- L677-719 `_animate_return_to_hand`
- L722-733 `_on_return_finished`
- L738-757 `_can_drop_data`
- L760-781 `_drop_data`
- L788-791 `_resolve_hand_bar`
- L800-811 `_on_card_value_changed`

Uses: AccessibilityProfile, Card, CardAnimator, CardDrag, CardIconCatalog, CardSurfaceRig, ForgePlate, GameState, HandBar, OutlineGlow
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/PileViewerPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg

