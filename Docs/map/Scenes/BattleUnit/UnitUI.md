<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.gd` — `class_name UnitUI` extends `PanelContainer`

`901` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends PanelContainer, 6 signal(s), 13 export(s), 60 function(s)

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
- L678 `SHOW_SKILL_PREVIEW_STRIP: bool = false` — Legacy skill-category preview rows in the same section (kept off).
- L680 `SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS` — The badge strip's own switch, mirrored so the layout can ask without reaching into it.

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
- L100 `_intent_style: StyleBoxEmpty`
- L101 `_glow: OutlineGlow`
- L102 `_ult_warning_active: bool = false`
- L106 `health_bar: UnitHealthBar = UnitHealthBar.new()`
- L107 `_hp_readout: UnitHpReadout = UnitHpReadout.new()`
- L108 `_combat_text: FloatingCombatText = FloatingCombatText.new()`
- L110 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`

Public API:
- L171-196 `setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void`
- L220-229 `set_staggered(is_lower: bool) -> void`
- L256-263 `refresh_accessibility() -> void` — Repaints the parts of this widget that read the accessibility profile. The options window calls it after an apply, so switching High-Contrast Text repaints an i…
- L266-269 `set_intent_ult_warning(warn: bool) -> void`
- L283-310 `show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void` — delay: seconds to wait before fading in (used to stagger enemies).
- L314-331 `clear_intent(animated: bool = false) -> void` — animated = true fades out; false hides instantly.
- L359-361 `set_target_highlight(highlight: bool) -> void`
- L364-366 `set_orb_linked_highlight(highlight: bool) -> void`
- L371-373 `set_inspected_highlight(highlight: bool) -> void` — The docked unit frame is reading this unit: the board marks it in gold, so three identical enemies never leave the frame's numbers ambiguous.
- L504-513 `play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — skill_index: 1 for odd, 2 for even. rank: 0 normal, 1 merged/condition met, 2 double merged. lead: fraction of the skill animation to wait for before returning.…
- L515-524 `play_ultimate_animation() -> void`
- L541-543 `play_character_animation(anim_name: StringName) -> void`
- L617-636 `play_intro(extra_delay: float = 0.0) -> void` — Hides HUD + intent, then fades them in once the born animation ends. Called automatically by setup(). Call again with extra_delay to stagger units.
- L684-685 `set_manual_statuses(statuses: Array[Dictionary]) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.

Private:
- L116-153 `_ready`
- L156-164 `_process`
- L199-217 `_bind_unit`
- L236-250 `_setup_intent_badge_style`
- L272-274 `_on_intent_mouse_entered`
- L277-279 `_on_intent_mouse_exited`
- L334-337 `_kill_intent_tween`
- L344-356 `_setup_glow_style`
- L376-389 `_refresh_outline_glow`
- L392-393 `_enemy_holds_full_gauge`
- L396-400 `_on_unit_moxie_changed`
- L402-421 `_update_glow_visibility`
- L428-434 `_gui_input`
- L437-462 `_can_drop_data`
- L465-471 `_drop_data`
- L474-476 `_notification`
- L479-491 `_reset_preview`
- L527-538 `_play_skill_animation_for_card`
- L550-554 `_is_skill_anim`
- L557-560 `_on_sprite_action_started`
- L563-566 `_on_sprite_action_finished`
- L569-575 `_get_hud_nodes`
- L578-579 `_update_hud_visibility`
- L582-608 `_set_hud_hidden`
- L639-652 `_finish_intro`
- L655-658 `_cancel_intro`
- L661-664 `_kill_intro_tween`
- L667-671 `_get_intro_duration`
- L688-689 `_on_unit_statuses_changed`
- L695-727 `_refresh_display`
- L730-731 `_draw_health_bar`
- L734-740 `_build_combat_text_layer`
- L743-747 `_bar_delays`
- L750-751 `_bar_canvas_size`
- L754-759 `_on_death_visual_started`
- L762-768 `_on_unit_damaged`
- L769-780 `_get_effective_hit_flash_delay`
- L783-786 `_get_effective_status_delay`
- L789-798 `_get_effective_death_delay`
- L805-822 `_render_skill_preview_icons`
- L825-828 `_normalize_unit_key`
- L831-841 `_load_unit_texture`
- L844-850 `_apply_spine_portrait`
- L853-869 `_find_first_tres`
- L872-891 `_apply_sample_texture`
- L894-898 `_ignore_mouse_recursively`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardDrag, CardIconCatalog, FloatingCombatText, OutlineGlow, SkillData, SpinePortrait, StatusIconCatalog, Unit, UnitHealthBar, UnitHpReadout, UnitStatusStrip
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitHudReadabilityTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/UnitInspectorChrome.gd, Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitPortraitResolver.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/Spine/, res://Scenes/Textures/sampleUnits/

