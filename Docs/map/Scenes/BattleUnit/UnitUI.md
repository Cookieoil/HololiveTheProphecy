<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.gd` — `class_name UnitUI` extends `PanelContainer`

`866` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends PanelContainer, 6 signal(s), 12 export(s), 58 function(s)

Sections: Health bar · Lifecycle · Setup & Binding · Intent Label · Outline Glow & Highlights · Drag & Drop · Character Animation · Skill HUD fade · (+4 more)

Signals:
- L4 `card_dropped_on_unit(card: Card, unit: Unit)`
- L5 `unit_clicked(unit: Unit)`
- L6 `card_hover_started(unit: Unit, card: Card, anchor_rect: Rect2)`
- L7 `card_hover_ended(unit: Unit)`
- L8 `intent_hover_started(unit: Unit, anchor_rect: Rect2)`
- L9 `intent_hover_ended(unit: Unit)`

Constants:
- L11 `PLACEHOLDER_ICON: Texture2D`
- L12 `STAGGER_OFFSET_Y: float = 65.0`
- L13 `SPINE_BASE_DIR = "res://Scenes/BattleUnit/Spine/"`
- L16 `INTENT_ACTION_COLOR: Color = Color(1.0, 0.55, 0.55, 1.0)` — An enemy's intent badge, in the two readings it has: a roll that is merely coming, and one that will trigger the enemy's Ultimate this turn.
- L17 `INTENT_WARNING_COLOR: Color = Color(1.0, 0.82, 0.40, 1.0)`
- L20 `INTENT_ACTION_CONTRAST: Color = Color(1.0, 0.88, 0.88, 1.0)` — The same two readings for a low-vision player: brighter ink and a thicker dark outline, so the badge still separates from the portrait behind it.
- L21 `INTENT_WARNING_CONTRAST: Color = Color(1.0, 0.96, 0.74, 1.0)`
- L22 `INTENT_OUTLINE_SIZE: int = 3`
- L23 `INTENT_OUTLINE_SIZE_CONTRAST: int = 4`
- L24 `INTENT_OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.92)`
- L661 `SHOW_SKILL_PREVIEW_STRIP: bool = false` — Legacy skill-category preview rows in the same section (kept off).
- L663 `SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS` — The badge strip's own switch, mirrored so the layout can ask without reaching into it.

Exports:
- L26 `icon_catalog: CardIconCatalog`
- L27 `status_icon_catalog: StatusIconCatalog`
- L31 `use_override_spine: bool = false` — Toggle this on to manually assign a .tres file below.
- L32 `override_spine_data: Resource`
- L35 `hit_flash_delay: float = 0.0`
- L42 `status_apply_delay: float = -1.0` — How long the badge strip waits before showing a new/stacked status, so it lands together with the hit reaction. -1 = reuse the damage delay above (hit_flash_del…
- L45 `hud_fade_out_time: float = 0.12`
- L46 `hud_fade_in_time: float = 0.25`
- L52 `intent_fade_in_time: float = 0.25`
- L53 `intent_fade_out_time: float = 0.2`
- L60 `intro_extra_delay: float = 0.0` — Extra wait after the born animation ends. Negative = start fading before born ends.
- L61 `intro_fade_in_time: float = 0.35`

Onready:
- L70 `intent_label: Label`
- L71 `status_section: VBoxContainer`
- L72 `status_icons_grid: GridContainer`
- L73 `skill_preview_box: VBoxContainer`
- L74 `skill_1_row: HBoxContainer`
- L75 `skill_1_icons: HBoxContainer`
- L76 `skill_2_row: HBoxContainer`
- L77 `skill_2_icons: HBoxContainer`
- L79 `health_bar_canvas: Control`
- L80 `health_shield_container: Control`
- L81 `hp_bar: ProgressBar`
- L82 `shield_bar: ProgressBar`
- L84 `oval_body: PanelContainer`
- L85 `sprite: Control`
- L86 `name_label: Label`
- L87 `hover_glow: Panel`

State:
- L48 `_hud_tween: Tween`
- L49 `_hud_hidden: bool = false`
- L55 `_intent_tween: Tween`
- L56 `_intent_visible: bool = false`
- L63 `_intro_active: bool = false`
- L64 `_intro_tween: Tween`
- L65 `_pending_intent: Dictionary = {}`
- L66 `_skill_hud_active: bool = false`
- L68 `unit: Unit`
- L89 `_stagger_style: StyleBoxEmpty`
- L90 `_is_target_highlighted: bool = false`
- L91 `_is_drag_hovering: bool = false`
- L92 `_is_orb_linked_highlighted: bool = false`
- L93 `_hovered_drag_card: Card = null`
- L94 `_intent_style: StyleBoxEmpty`
- L95 `_glow: OutlineGlow`
- L96 `_ult_warning_active: bool = false`
- L100 `health_bar: UnitHealthBar = UnitHealthBar.new()`
- L102 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`

Public API:
- L164-190 `setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void`
- L211-220 `set_staggered(is_lower: bool) -> void`
- L247-252 `refresh_accessibility() -> void` — Repaints the parts of this widget that read the accessibility profile. The options window calls it after an apply, so switching High-Contrast Text repaints an i…
- L255-258 `set_intent_ult_warning(warn: bool) -> void`
- L272-300 `show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void` — delay: seconds to wait before fading in (used to stagger enemies).
- L304-321 `clear_intent(animated: bool = false) -> void` — animated = true fades out; false hides instantly.
- L349-351 `set_target_highlight(highlight: bool) -> void`
- L354-356 `set_orb_linked_highlight(highlight: bool) -> void`
- L486-496 `play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — skill_index: 1 for odd, 2 for even. rank: 0 normal, 1 merged/condition met, 2 double merged. lead: fraction of the skill animation to wait for before returning.…
- L498-507 `play_ultimate_animation() -> void`
- L524-526 `play_character_animation(anim_name: StringName) -> void`
- L600-619 `play_intro(extra_delay: float = 0.0) -> void` — Hides HUD + intent, then fades them in once the born animation ends. Called automatically by setup(). Call again with extra_delay to stagger units.
- L667-668 `set_manual_statuses(statuses: Array[Dictionary]) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.

Private:
- L108-146 `_ready`
- L149-157 `_process`
- L193-208 `_bind_unit`
- L227-241 `_setup_intent_badge_style`
- L261-263 `_on_intent_mouse_entered`
- L266-268 `_on_intent_mouse_exited`
- L324-327 `_kill_intent_tween`
- L334-346 `_setup_glow_style`
- L359-370 `_refresh_outline_glow`
- L373-374 `_enemy_holds_full_gauge`
- L377-382 `_on_unit_moxie_changed`
- L384-402 `_update_glow_visibility`
- L409-412 `_gui_input`
- L415-444 `_can_drop_data`
- L447-453 `_drop_data`
- L456-458 `_notification`
- L461-473 `_reset_preview`
- L510-521 `_play_skill_animation_for_card`
- L533-537 `_is_skill_anim`
- L540-543 `_on_sprite_action_started`
- L546-549 `_on_sprite_action_finished`
- L552-558 `_get_hud_nodes`
- L561-562 `_update_hud_visibility`
- L565-591 `_set_hud_hidden`
- L622-635 `_finish_intro`
- L638-641 `_cancel_intro`
- L644-647 `_kill_intro_tween`
- L650-654 `_get_intro_duration`
- L671-672 `_on_unit_statuses_changed`
- L678-701 `_refresh_display`
- L704-705 `_draw_health_bar`
- L708-712 `_bar_delays`
- L715-716 `_bar_canvas_size`
- L719-724 `_on_death_visual_started`
- L727-733 `_on_unit_damaged`
- L734-745 `_get_effective_hit_flash_delay`
- L748-751 `_get_effective_status_delay`
- L754-763 `_get_effective_death_delay`
- L770-787 `_render_skill_preview_icons`
- L790-793 `_normalize_unit_key`
- L796-806 `_load_unit_texture`
- L809-815 `_apply_spine_portrait`
- L818-834 `_find_first_tres`
- L837-856 `_apply_sample_texture`
- L859-863 `_ignore_mouse_recursively`

Uses: AccessibilityProfile, Card, CardDrag, CardIconCatalog, OutlineGlow, SkillData, SpinePortrait, StatusIconCatalog, Unit, UnitHealthBar, UnitStatusStrip
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitHealthBarTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/Spine/, res://Scenes/Textures/sampleUnits/

