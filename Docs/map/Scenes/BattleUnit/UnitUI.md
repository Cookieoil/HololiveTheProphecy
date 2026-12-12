<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.gd` — `class_name UnitUI` extends `PanelContainer`

`899` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L688 `SHOW_SKILL_PREVIEW_STRIP: bool = false` — Legacy skill-category preview rows in the same section (kept off).
- L690 `SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS` — The badge strip's own switch, mirrored so the layout can ask without reaching into it.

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
- L103 `health_bar: UnitHealthBar = UnitHealthBar.new()`
- L105 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`

Public API:
- L173-199 `setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void`
- L221-230 `set_staggered(is_lower: bool) -> void`
- L257-262 `refresh_accessibility() -> void` — Repaints the parts of this widget that read the accessibility profile. The options window calls it after an apply, so switching High-Contrast Text repaints an i…
- L265-268 `set_intent_ult_warning(warn: bool) -> void`
- L282-314 `show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void` — delay: seconds to wait before fading in (used to stagger enemies).
- L318-337 `clear_intent(animated: bool = false) -> void` — animated = true fades out; false hides instantly.
- L365-367 `set_target_highlight(highlight: bool) -> void`
- L370-372 `set_orb_linked_highlight(highlight: bool) -> void`
- L508-519 `play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — skill_index: 1 for odd, 2 for even. rank: 0 normal, 1 merged/condition met, 2 double merged. lead: fraction of the skill animation to wait for before returning.…
- L521-530 `play_ultimate_animation() -> void`
- L547-549 `play_character_animation(anim_name: StringName) -> void`
- L625-645 `play_intro(extra_delay: float = 0.0) -> void` — Hides HUD + intent, then fades them in once the born animation ends. Called automatically by setup(). Call again with extra_delay to stagger units.
- L694-695 `set_manual_statuses(statuses: Array[Dictionary]) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.

Private:
- L111-152 `_ready`
- L155-166 `_process`
- L202-218 `_bind_unit`
- L237-251 `_setup_intent_badge_style`
- L271-273 `_on_intent_mouse_entered`
- L276-278 `_on_intent_mouse_exited`
- L340-343 `_kill_intent_tween`
- L350-362 `_setup_glow_style`
- L375-386 `_refresh_outline_glow`
- L392-393 `_enemy_holds_full_gauge`
- L399-404 `_on_unit_moxie_changed`
- L406-424 `_update_glow_visibility`
- L431-434 `_gui_input`
- L437-466 `_can_drop_data`
- L469-475 `_drop_data`
- L478-480 `_notification`
- L483-495 `_reset_preview`
- L533-544 `_play_skill_animation_for_card`
- L556-560 `_is_skill_anim`
- L563-566 `_on_sprite_action_started`
- L569-572 `_on_sprite_action_finished`
- L575-581 `_get_hud_nodes`
- L584-585 `_update_hud_visibility`
- L590-616 `_set_hud_hidden`
- L648-662 `_finish_intro`
- L665-668 `_cancel_intro`
- L671-674 `_kill_intro_tween`
- L677-681 `_get_intro_duration`
- L698-699 `_on_unit_statuses_changed`
- L705-730 `_refresh_display`
- L733-734 `_draw_health_bar`
- L737-741 `_bar_delays`
- L744-745 `_bar_canvas_size`
- L748-753 `_on_death_visual_started`
- L756-762 `_on_unit_damaged`
- L763-774 `_get_effective_hit_flash_delay`
- L779-782 `_get_effective_status_delay`
- L785-794 `_get_effective_death_delay`
- L801-818 `_render_skill_preview_icons`
- L823-826 `_normalize_unit_key`
- L829-839 `_load_unit_texture`
- L842-848 `_apply_spine_portrait`
- L851-867 `_find_first_tres`
- L870-889 `_apply_sample_texture`
- L892-896 `_ignore_mouse_recursively`

Uses: AccessibilityProfile, Card, CardDrag, CardIconCatalog, OutlineGlow, SkillData, SpinePortrait, StatusIconCatalog, Unit, UnitHealthBar, UnitStatusStrip
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitHealthBarTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/Spine/, res://Scenes/Textures/sampleUnits/

