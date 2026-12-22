<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.gd` — `class_name UnitUI` extends `PanelContainer`

`899` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends PanelContainer, 6 signal(s), 13 export(s), 59 function(s)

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
- L676 `SHOW_SKILL_PREVIEW_STRIP: bool = false` — Legacy skill-category preview rows in the same section (kept off).
- L678 `SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS` — The badge strip's own switch, mirrored so the layout can ask without reaching into it.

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
- L98 `_hovered_drag_card: Card = null`
- L99 `_intent_style: StyleBoxEmpty`
- L100 `_glow: OutlineGlow`
- L101 `_ult_warning_active: bool = false`
- L105 `health_bar: UnitHealthBar = UnitHealthBar.new()`
- L106 `_hp_readout: UnitHpReadout = UnitHpReadout.new()`
- L107 `_combat_text: FloatingCombatText = FloatingCombatText.new()`
- L109 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`

Public API:
- L174-200 `setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void`
- L224-233 `set_staggered(is_lower: bool) -> void`
- L260-267 `refresh_accessibility() -> void` — Repaints the parts of this widget that read the accessibility profile. The options window calls it after an apply, so switching High-Contrast Text repaints an i…
- L270-273 `set_intent_ult_warning(warn: bool) -> void`
- L287-315 `show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void` — delay: seconds to wait before fading in (used to stagger enemies).
- L319-336 `clear_intent(animated: bool = false) -> void` — animated = true fades out; false hides instantly.
- L364-366 `set_target_highlight(highlight: bool) -> void`
- L369-371 `set_orb_linked_highlight(highlight: bool) -> void`
- L501-511 `play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — skill_index: 1 for odd, 2 for even. rank: 0 normal, 1 merged/condition met, 2 double merged. lead: fraction of the skill animation to wait for before returning.…
- L513-522 `play_ultimate_animation() -> void`
- L539-541 `play_character_animation(anim_name: StringName) -> void`
- L615-634 `play_intro(extra_delay: float = 0.0) -> void` — Hides HUD + intent, then fades them in once the born animation ends. Called automatically by setup(). Call again with extra_delay to stagger units.
- L682-683 `set_manual_statuses(statuses: Array[Dictionary]) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.

Private:
- L115-156 `_ready`
- L159-167 `_process`
- L203-221 `_bind_unit`
- L240-254 `_setup_intent_badge_style`
- L276-278 `_on_intent_mouse_entered`
- L281-283 `_on_intent_mouse_exited`
- L339-342 `_kill_intent_tween`
- L349-361 `_setup_glow_style`
- L374-385 `_refresh_outline_glow`
- L388-389 `_enemy_holds_full_gauge`
- L392-397 `_on_unit_moxie_changed`
- L399-417 `_update_glow_visibility`
- L424-427 `_gui_input`
- L430-459 `_can_drop_data`
- L462-468 `_drop_data`
- L471-473 `_notification`
- L476-488 `_reset_preview`
- L525-536 `_play_skill_animation_for_card`
- L548-552 `_is_skill_anim`
- L555-558 `_on_sprite_action_started`
- L561-564 `_on_sprite_action_finished`
- L567-573 `_get_hud_nodes`
- L576-577 `_update_hud_visibility`
- L580-606 `_set_hud_hidden`
- L637-650 `_finish_intro`
- L653-656 `_cancel_intro`
- L659-662 `_kill_intro_tween`
- L665-669 `_get_intro_duration`
- L686-687 `_on_unit_statuses_changed`
- L693-725 `_refresh_display`
- L728-729 `_draw_health_bar`
- L732-738 `_build_combat_text_layer`
- L741-745 `_bar_delays`
- L748-749 `_bar_canvas_size`
- L752-757 `_on_death_visual_started`
- L760-766 `_on_unit_damaged`
- L767-778 `_get_effective_hit_flash_delay`
- L781-784 `_get_effective_status_delay`
- L787-796 `_get_effective_death_delay`
- L803-820 `_render_skill_preview_icons`
- L823-826 `_normalize_unit_key`
- L829-839 `_load_unit_texture`
- L842-848 `_apply_spine_portrait`
- L851-867 `_find_first_tres`
- L870-889 `_apply_sample_texture`
- L892-896 `_ignore_mouse_recursively`

Uses: AccessibilityProfile, Card, CardDrag, CardIconCatalog, FloatingCombatText, OutlineGlow, SkillData, SpinePortrait, StatusIconCatalog, Unit, UnitHealthBar, UnitHpReadout, UnitStatusStrip
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitHudReadabilityTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/UnitInspectorChrome.gd, Scenes/HUD/UnitInspectorPanel.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/Spine/, res://Scenes/Textures/sampleUnits/

