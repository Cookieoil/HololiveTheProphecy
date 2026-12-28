<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.gd` — `class_name UnitUI` extends `PanelContainer`

`869` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends PanelContainer, 6 signal(s), 13 export(s), 58 function(s)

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
- L653 `SHOW_SKILL_PREVIEW_STRIP: bool = false` — Legacy skill-category preview rows in the same section (kept off).
- L655 `SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS` — The badge strip's own switch, mirrored so the layout can ask without reaching into it.

Exports:
- L26 `icon_catalog: CardIconCatalog`
- L27 `status_icon_catalog: StatusIconCatalog`
- L30 `shield_icon: Texture2D = PLACEHOLDER_ICON` — The authored glyph a shield popup carries until a hand-drawn one lands: swapping this one resource in the Inspector is the whole icon change. The bar and its re…
- L34 `use_override_spine: bool = false` — Toggle this on to manually assign a .tres file below.
- L35 `override_spine_data: Resource`
- L38 `hit_flash_delay: float = 0.0`
- L45 `status_apply_delay: float = -1.0` — How long the badge strip waits before showing a new/stacked status, so it lands together with the hit reaction. -1 = reuse the damage delay above (hit_flash_del…
- L48 `hud_fade_out_time: float = 0.12`
- L49 `hud_fade_in_time: float = 0.25`
- L55 `intent_fade_in_time: float = 0.25`
- L56 `intent_fade_out_time: float = 0.2`
- L63 `intro_extra_delay: float = 0.0` — Extra wait after the born animation ends. Negative = start fading before born ends.
- L64 `intro_fade_in_time: float = 0.35`

Onready:
- L73 `v_box: VBoxContainer`
- L74 `intent_label: Label`
- L75 `status_section: VBoxContainer`
- L76 `status_icons_grid: GridContainer`
- L77 `skill_preview_box: VBoxContainer`
- L78 `skill_1_row: HBoxContainer`
- L79 `skill_1_icons: HBoxContainer`
- L80 `skill_2_row: HBoxContainer`
- L81 `skill_2_icons: HBoxContainer`
- L83 `health_bar_canvas: Control`
- L84 `health_shield_container: Control`
- L85 `hp_readout: Control`
- L86 `hp_label: Label`
- L87 `shield_label: Label`
- L89 `oval_body: PanelContainer`
- L90 `sprite: Control`
- L91 `name_label: Label`
- L92 `hover_glow: Panel`

State:
- L51 `_hud_tween: Tween`
- L52 `_hud_hidden: bool = false`
- L58 `_intent_tween: Tween`
- L59 `_intent_visible: bool = false`
- L66 `_intro_active: bool = false`
- L67 `_intro_tween: Tween`
- L68 `_pending_intent: Dictionary = {}`
- L69 `_skill_hud_active: bool = false`
- L71 `unit: Unit`
- L94 `_stagger_style: StyleBoxEmpty`
- L95 `_is_target_highlighted: bool = false`
- L96 `_is_drag_hovering: bool = false`
- L97 `_is_orb_linked_highlighted: bool = false`
- L98 `_is_inspected_highlighted: bool = false`
- L99 `_hovered_drag_card: Card = null`
- L100 `_glow: OutlineGlow`
- L101 `_ult_warning_active: bool = false`
- L105 `health_bar: UnitHealthBar = UnitHealthBar.new()`
- L106 `_hp_readout: UnitHpReadout = UnitHpReadout.new()`
- L107 `_combat_text: FloatingCombatText = FloatingCombatText.new()`
- L109 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`

Public API:
- L165-190 `setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void`
- L214-223 `set_staggered(is_lower: bool) -> void`
- L246-253 `refresh_accessibility() -> void` — Repaints the parts of this widget that read the accessibility profile. The options window calls it after an apply, so switching High-Contrast Text repaints an i…
- L256-259 `set_intent_ult_warning(warn: bool) -> void`
- L273-300 `show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void` — delay: seconds to wait before fading in (used to stagger enemies).
- L304-321 `clear_intent(animated: bool = false) -> void` — animated = true fades out; false hides instantly.
- L334-336 `set_target_highlight(highlight: bool) -> void`
- L339-341 `set_orb_linked_highlight(highlight: bool) -> void`
- L346-348 `set_inspected_highlight(highlight: bool) -> void` — The docked unit frame is reading this unit: the board marks it in gold, so three identical enemies never leave the frame's numbers ambiguous.
- L479-488 `play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — skill_index: 1 for odd, 2 for even. rank: 0 normal, 1 merged/condition met, 2 double merged. lead: fraction of the skill animation to wait for before returning.…
- L490-499 `play_ultimate_animation() -> void`
- L516-518 `play_character_animation(anim_name: StringName) -> void`
- L592-611 `play_intro(extra_delay: float = 0.0) -> void` — Hides HUD + intent, then fades them in once the born animation ends. Called automatically by setup(). Call again with extra_delay to stagger units.
- L659-660 `set_manual_statuses(statuses: Array[Dictionary]) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.

Private:
- L115-147 `_ready`
- L150-158 `_process`
- L193-211 `_bind_unit`
- L230-240 `_setup_intent_badge_style`
- L262-264 `_on_intent_mouse_entered`
- L267-269 `_on_intent_mouse_exited`
- L324-327 `_kill_intent_tween`
- L351-364 `_refresh_outline_glow`
- L367-368 `_enemy_holds_full_gauge`
- L371-375 `_on_unit_moxie_changed`
- L377-396 `_update_glow_visibility`
- L403-409 `_gui_input`
- L412-437 `_can_drop_data`
- L440-446 `_drop_data`
- L449-451 `_notification`
- L454-466 `_reset_preview`
- L502-513 `_play_skill_animation_for_card`
- L525-529 `_is_skill_anim`
- L532-535 `_on_sprite_action_started`
- L538-541 `_on_sprite_action_finished`
- L544-550 `_get_hud_nodes`
- L553-554 `_update_hud_visibility`
- L557-583 `_set_hud_hidden`
- L614-627 `_finish_intro`
- L630-633 `_cancel_intro`
- L636-639 `_kill_intro_tween`
- L642-646 `_get_intro_duration`
- L663-664 `_on_unit_statuses_changed`
- L670-702 `_refresh_display`
- L705-706 `_draw_health_bar`
- L709-715 `_build_combat_text_layer`
- L718-722 `_bar_delays`
- L725-726 `_bar_canvas_size`
- L729-734 `_on_death_visual_started`
- L737-743 `_on_unit_damaged`
- L744-755 `_get_effective_hit_flash_delay`
- L758-761 `_get_effective_status_delay`
- L764-773 `_get_effective_death_delay`
- L780-797 `_render_skill_preview_icons`
- L800-803 `_normalize_unit_key`
- L806-816 `_load_unit_texture`
- L819-825 `_apply_spine_portrait`
- L828-844 `_find_first_tres`
- L847-866 `_apply_sample_texture`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardDrag, CardIconCatalog, FloatingCombatText, OutlineGlow, SkillData, SpinePortrait, StatusIconCatalog, Unit, UnitHealthBar, UnitHpReadout, UnitStatusStrip
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitHudReadabilityTest.gd, GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitUIStyleTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorVitals.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/Spine/, res://Scenes/Textures/sampleUnits/

