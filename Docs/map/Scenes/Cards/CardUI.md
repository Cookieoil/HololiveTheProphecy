<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardUI.gd` — `class_name CardUI` extends `PanelContainer`

`871` lines · [back to the map](../../../CODEBASE_MAP.md)

> Visual representation of one Card in hand. Drag source (play / merge) and drop target (merge only). The card is rendered into an offscreen SubViewport and that…

Sections: Fake-3D rig · Draw animation · Merge animation · Card frame · Card back · Consumed guard · Fake-3D rig · Hover Animation · (+9 more)

Signals:
- L13 `play_requested(card: Card)`

Constants:
- L15 `DRAG_PREVIEW_SIZE: Vector2 = Vector2(100, 145)`
- L16 `DRAG_PREVIEW_SCALE: float = 1.04`
- L17 `DRAG_SOURCE_ALPHA: float = 0.0 # Hide the source card`
- L18 `RETURN_TWEEN_TIME: float = 0.18`
- L19 `RETURN_CANVAS_LAYER: int = 100`
- L20 `PLACEHOLDER_ICON: Texture2D`
- L22 `HOVER_SCALE: float = CardAnimator.HOVER_SCALE`
- L23 `HOVER_LIFT: float = CardAnimator.HOVER_LIFT`
- L24 `HOVER_TWEEN_TIME: float = CardAnimator.HOVER_TWEEN_TIME`
- L25 `HOVER_Z_INDEX: int = CardAnimator.HOVER_Z_INDEX`
- L28 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L29 `CARD_CORNER_RADIUS: float = 6.0`
- L32 `CARD_PADDING: Vector2 = Vector2(20, 20)` — Transparent padding around the card body, so a strongly tilted card has room to stretch its near corners inside the quad instead of being clipped.
- L34 `QUAD_SIZE: Vector2 = Vector2(140, 185)` — Padded quad (and matching SubViewport logical size) in logical pixels.
- L37 `RENDER_SUPERSAMPLE: float = 2.0` — Offscreen supersampling used only while the deal is in flight, so the text and borders stay crisp under the perspective warp. A resting card renders 1:1.
- L38 `FAKE_3D_SHADER: Shader`
- L45 `DRAW_FLIGHT_TIME: float = CardAnimator.DRAW_FLIGHT_TIME` — A drawn card is dealt in from beyond the right edge of the hand and flips from back to front in mid-air, landing straight in its slot: it never stops in the mid…
- L46 `DRAW_START_YAW: float = CardAnimator.DRAW_START_YAW`
- L47 `DRAW_START_PITCH: float = CardAnimator.DRAW_START_PITCH`
- L48 `DRAW_START_BANK: float = CardAnimator.DRAW_START_BANK`
- L49 `DRAW_START_SCALE: float = CardAnimator.DRAW_START_SCALE`
- L50 `DRAW_ARC_BASE: float = CardAnimator.DRAW_ARC_BASE`
- L54 `FORGE_PLATE_A: String = CardAnimator.FORGE_PLATE_A`
- L55 `FORGE_PLATE_B: String = CardAnimator.FORGE_PLATE_B`
- L56 `MERGE_CONVERGE_TIME: float = CardAnimator.MERGE_CONVERGE_TIME`
- L57 `MERGE_FOLD_YAW: float = CardAnimator.MERGE_FOLD_YAW`
- L58 `MERGE_FADE_FROM_YAW: float = CardAnimator.MERGE_FADE_FROM_YAW`
- L65 `CARD_BG_COLOR: Color = Color(0.16, 0.18, 0.22, 0.96)` — Every card wears the same frame, whatever it has been through. Merging used to repaint the frame (gilded for a merge, cyan for a free-play card), which made a m…
- L66 `CARD_BORDER_COLOR: Color = Color(0.75, 0.78, 0.85, 1.0)`
- L67 `CARD_BORDER_WIDTH: int = 2`
- L68 `CARD_BOX_RADIUS: int = 6`
- L72 `CARD_BACK_LOGO: Texture2D = CardAnimator.CARD_BACK_LOGO`
- L73 `CARD_BACK_LOGO_SIZE: float = CardAnimator.CARD_BACK_LOGO_SIZE`

Exports:
- L76 `icon_catalog: CardIconCatalog`
- L82 `value_change_delay: float = 0.35` — How long the value label waits before it re-renders after a runtime value change (e.g. an enemy card debuff), mirroring the unit hit-reaction delay so the numbe…

Onready:
- L111 `hover_visual: PanelContainer`
- L112 `icon_row: HBoxContainer`
- L113 `art: TextureRect`
- L114 `value_label: Label`
- L115 `merge_glow: Panel`
- L116 `bounds: Control`

State:
- L84 `card: Card`
- L85 `hand_bar: HandBar`
- L87 `_slide_tween: Tween`
- L90 `_hover_wanted: bool = false` — True while the cursor sits inside the slot, even if the card is still flying in from the deck. The hover is applied the moment it lands.
- L91 `_pick_selectable: bool = false`
- L92 `_flash_active: bool = false`
- L94 `_flash_hostile: bool = false` — True when the flash was caused by an enemy, so the glow turns red.
- L96 `_drag_in_progress: bool = false`
- L97 `_is_consumed: bool = false`
- L98 `_return_tween: Tween`
- L99 `_return_layer: CanvasLayer`
- L100 `_glow: OutlineGlow`
- L102 `_value_tween: Tween` — Pending delayed re-render of the value label after a runtime value change.
- L103 `_animator: CardAnimator = CardAnimator.new()`
- L106 `_visual_root: Control` — Fake-3D rig, built in _ready() so CardUI.tscn stays a plain flat layout.
- L107 `_card_quad: TextureRect`
- L108 `_card_surface: SubViewport`
- L109 `_card_material: ShaderMaterial`

Public API:
- L193-199 `set_pick_selectable(active: bool) -> void` — Highlights this card while the game is asking the player to choose cards in hand. HandBar calls this for every candidate; candidates that have already been pick…
- L206-209 `set_flash_active(active: bool, hostile: bool = false) -> void` — Highlights this card while the game shows which cards it picked on its own (auto_top_n / auto_highest). HandBar times the flash and clears it again. `hostile` i…
- L217-232 `mark_consumed() -> void` — Permanently locks this card against further interaction. Called by HandBar immediately before the removal tween starts, so nothing (drag start, drop target, hov…
- L235-236 `is_consumed() -> bool`
- L283-284 `frame_style() -> StyleBoxFlat` — The frame this card is drawn with. The same one for every card: a merge is something a card has been through, not something that makes it a new object.
- L420-435 `slide_to(target: Vector2, duration: float) -> void` — Glides this card's layout slot to `target` (row-local), so the hand closes up or opens smoothly when another card leaves or arrives instead of snapping.
- L463-464 `is_drawing() -> bool`
- L467-468 `play_draw_animation(start_offset: Vector2, delay: float = 0.0, stagger_index: int = 0) -> void`
- L501-502 `is_merging() -> bool`
- L505-506 `centre() -> Vector2`
- L509-510 `make_merge_plate() -> ForgePlate`
- L513-520 `play_merge_animation(plate_a: ForgePlate, plate_b: ForgePlate, start_centre_a: Vector2, start_centre_b: Vector2, start_scale_a: float) -> void`
- L553-556 `setup(p_card: Card, p_hand_bar: HandBar = null) -> void` — Binds this widget to its model and repaints the face from it.

Private:
- L119-157 `_ready`
- L160-167 `_process`
- L175-187 `_refresh_glow`
- L239-246 `_gui_input`
- L249-259 `_exit_tree`
- L262-278 `_style_card_panel`
- L287-302 `_style_merge_glow`
- L319-379 `_build_fake_3d_rig`
- L384-393 `_on_card_mouse_entered`
- L396-401 `_on_card_mouse_exited`
- L406-407 `_animate_hover`
- L412-413 `_reset_hover_immediate`
- L438-441 `_stop_slide`
- L449-458 `_set_surface_scale`
- L471-472 `_finish_draw_immediate`
- L475-477 `_stop_pose_tweens`
- L480-483 `_stop_hover_for_animation`
- L486-488 `_restore_hover_if_wanted`
- L491-492 `_apply_draw_pose`
- L495-496 `_settle`
- L523-524 `_finish_merge_immediate`
- L527-528 `_mount_merge_plate`
- L531-532 `_pose_converge`
- L535-536 `_fold_visibility`
- L539-540 `_pose_reveal`
- L543-544 `_clear_merge_plates`
- L559-568 `_refresh`
- L571-596 `_build_stars_and_indicators`
- L601-634 `_get_drag_data`
- L637-650 `_make_drag_preview`
- L656-675 `_make_visual_copy`
- L678-683 `_set_mouse_filter_recursive`
- L688-710 `_notification`
- L713-719 `_restore_if_unconsumed`
- L722-732 `_cancel_return_animation`
- L735-777 `_animate_return_to_hand`
- L780-791 `_on_return_finished`
- L796-815 `_can_drop_data`
- L818-839 `_drop_data`
- L846-849 `_resolve_hand_bar`
- L858-869 `_on_card_value_changed`

Uses: Card, CardAnimator, CardDrag, CardIconCatalog, ForgePlate, GameState, HandBar, OutlineGlow
Used by: GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardUITest.gd, Scenes/Cards/HandBar.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Shaders/FakeCard3D.gdshader

