<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.gd` — `class_name UnitUI` extends `PanelContainer`

`894` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L673 `SHOW_SKILL_PREVIEW_STRIP: bool = false` — Legacy skill-category preview rows in the same section (kept off).
- L675 `SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS` — The badge strip's own switch, mirrored so the layout can ask without reaching into it.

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
- L73 `intent_label: Label`
- L74 `status_section: VBoxContainer`
- L75 `status_icons_grid: GridContainer`
- L76 `skill_preview_box: VBoxContainer`
- L77 `skill_1_row: HBoxContainer`
- L78 `skill_1_icons: HBoxContainer`
- L79 `skill_2_row: HBoxContainer`
- L80 `skill_2_icons: HBoxContainer`
- L82 `health_bar_canvas: Control`
- L83 `health_shield_container: Control`
- L84 `hp_readout: Control`
- L85 `hp_label: Label`
- L86 `shield_label: Label`
- L88 `oval_body: PanelContainer`
- L89 `sprite: Control`
- L90 `name_label: Label`
- L91 `hover_glow: Panel`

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
- L93 `_stagger_style: StyleBoxEmpty`
- L94 `_is_target_highlighted: bool = false`
- L95 `_is_drag_hovering: bool = false`
- L96 `_is_orb_linked_highlighted: bool = false`
- L97 `_hovered_drag_card: Card = null`
- L98 `_intent_style: StyleBoxEmpty`
- L99 `_glow: OutlineGlow`
- L100 `_ult_warning_active: bool = false`
- L104 `health_bar: UnitHealthBar = UnitHealthBar.new()`
- L105 `_hp_readout: UnitHpReadout = UnitHpReadout.new()`
- L106 `_combat_text: FloatingCombatText = FloatingCombatText.new()`
- L108 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`

Public API:
- L173-199 `setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void`
- L221-230 `set_staggered(is_lower: bool) -> void`
- L257-264 `refresh_accessibility() -> void` — Repaints the parts of this widget that read the accessibility profile. The options window calls it after an apply, so switching High-Contrast Text repaints an i…
- L267-270 `set_intent_ult_warning(warn: bool) -> void`
- L284-312 `show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void` — delay: seconds to wait before fading in (used to stagger enemies).
- L316-333 `clear_intent(animated: bool = false) -> void` — animated = true fades out; false hides instantly.
- L361-363 `set_target_highlight(highlight: bool) -> void`
- L366-368 `set_orb_linked_highlight(highlight: bool) -> void`
- L498-508 `play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — skill_index: 1 for odd, 2 for even. rank: 0 normal, 1 merged/condition met, 2 double merged. lead: fraction of the skill animation to wait for before returning.…
- L510-519 `play_ultimate_animation() -> void`
- L536-538 `play_character_animation(anim_name: StringName) -> void`
- L612-631 `play_intro(extra_delay: float = 0.0) -> void` — Hides HUD + intent, then fades them in once the born animation ends. Called automatically by setup(). Call again with extra_delay to stagger units.
- L679-680 `set_manual_statuses(statuses: Array[Dictionary]) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.

Private:
- L114-155 `_ready`
- L158-166 `_process`
- L202-218 `_bind_unit`
- L237-251 `_setup_intent_badge_style`
- L273-275 `_on_intent_mouse_entered`
- L278-280 `_on_intent_mouse_exited`
- L336-339 `_kill_intent_tween`
- L346-358 `_setup_glow_style`
- L371-382 `_refresh_outline_glow`
- L385-386 `_enemy_holds_full_gauge`
- L389-394 `_on_unit_moxie_changed`
- L396-414 `_update_glow_visibility`
- L421-424 `_gui_input`
- L427-456 `_can_drop_data`
- L459-465 `_drop_data`
- L468-470 `_notification`
- L473-485 `_reset_preview`
- L522-533 `_play_skill_animation_for_card`
- L545-549 `_is_skill_anim`
- L552-555 `_on_sprite_action_started`
- L558-561 `_on_sprite_action_finished`
- L564-570 `_get_hud_nodes`
- L573-574 `_update_hud_visibility`
- L577-603 `_set_hud_hidden`
- L634-647 `_finish_intro`
- L650-653 `_cancel_intro`
- L656-659 `_kill_intro_tween`
- L662-666 `_get_intro_duration`
- L683-684 `_on_unit_statuses_changed`
- L690-720 `_refresh_display`
- L723-724 `_draw_health_bar`
- L727-733 `_build_combat_text_layer`
- L736-740 `_bar_delays`
- L743-744 `_bar_canvas_size`
- L747-752 `_on_death_visual_started`
- L755-761 `_on_unit_damaged`
- L762-773 `_get_effective_hit_flash_delay`
- L776-779 `_get_effective_status_delay`
- L782-791 `_get_effective_death_delay`
- L798-815 `_render_skill_preview_icons`
- L818-821 `_normalize_unit_key`
- L824-834 `_load_unit_texture`
- L837-843 `_apply_spine_portrait`
- L846-862 `_find_first_tres`
- L865-884 `_apply_sample_texture`
- L887-891 `_ignore_mouse_recursively`

Uses: AccessibilityProfile, Card, CardDrag, CardIconCatalog, FloatingCombatText, OutlineGlow, SkillData, SpinePortrait, StatusIconCatalog, Unit, UnitHealthBar, UnitHpReadout, UnitStatusStrip
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitHudReadabilityTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/Spine/, res://Scenes/Textures/sampleUnits/

