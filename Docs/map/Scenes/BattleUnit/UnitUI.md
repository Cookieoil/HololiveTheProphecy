<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.gd` — `class_name UnitUI` extends `PanelContainer`

`868` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends PanelContainer, 6 signal(s), 12 export(s), 57 function(s)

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
- L657 `SHOW_SKILL_PREVIEW_STRIP: bool = false` — Legacy skill-category preview rows in the same section (kept off).
- L659 `SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS` — The badge strip's own switch, mirrored so the layout can ask without reaching into it.

Exports:
- L15 `icon_catalog: CardIconCatalog`
- L16 `status_icon_catalog: StatusIconCatalog`
- L20 `use_override_spine: bool = false` — Toggle this on to manually assign a .tres file below.
- L21 `override_spine_data: Resource`
- L24 `hit_flash_delay: float = 0.0`
- L31 `status_apply_delay: float = -1.0` — How long the badge strip waits before showing a new/stacked status, so it lands together with the hit reaction. -1 = reuse the damage delay above (hit_flash_del…
- L34 `hud_fade_out_time: float = 0.12`
- L35 `hud_fade_in_time: float = 0.25`
- L41 `intent_fade_in_time: float = 0.25`
- L42 `intent_fade_out_time: float = 0.2`
- L49 `intro_extra_delay: float = 0.0` — Extra wait after the born animation ends. Negative = start fading before born ends.
- L50 `intro_fade_in_time: float = 0.35`

Onready:
- L59 `intent_label: Label`
- L60 `status_section: VBoxContainer`
- L61 `status_icons_grid: GridContainer`
- L62 `skill_preview_box: VBoxContainer`
- L63 `skill_1_row: HBoxContainer`
- L64 `skill_1_icons: HBoxContainer`
- L65 `skill_2_row: HBoxContainer`
- L66 `skill_2_icons: HBoxContainer`
- L68 `health_bar_canvas: Control`
- L69 `health_shield_container: Control`
- L70 `hp_bar: ProgressBar`
- L71 `shield_bar: ProgressBar`
- L73 `oval_body: PanelContainer`
- L74 `sprite: Control`
- L75 `name_label: Label`
- L76 `hover_glow: Panel`

State:
- L37 `_hud_tween: Tween`
- L38 `_hud_hidden: bool = false`
- L44 `_intent_tween: Tween`
- L45 `_intent_visible: bool = false`
- L52 `_intro_active: bool = false`
- L53 `_intro_tween: Tween`
- L54 `_pending_intent: Dictionary = {}`
- L55 `_skill_hud_active: bool = false`
- L57 `unit: Unit`
- L78 `_stagger_style: StyleBoxEmpty`
- L79 `_is_target_highlighted: bool = false`
- L80 `_is_drag_hovering: bool = false`
- L81 `_is_orb_linked_highlighted: bool = false`
- L82 `_hovered_drag_card: Card = null`
- L83 `_intent_style: StyleBoxEmpty`
- L84 `_glow: OutlineGlow`
- L85 `_ult_warning_active: bool = false`
- L92 `_health_bar: UnitHealthBar = UnitHealthBar.new()`
- L94 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`

Public API:
- L162-188 `setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void`
- L210-219 `set_staggered(is_lower: bool) -> void`
- L239-242 `set_intent_ult_warning(warn: bool) -> void`
- L256-285 `show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void` — delay: seconds to wait before fading in (used to stagger enemies).
- L289-307 `clear_intent(animated: bool = false) -> void` — animated = true fades out; false hides instantly.
- L335-337 `set_target_highlight(highlight: bool) -> void`
- L340-342 `set_orb_linked_highlight(highlight: bool) -> void`
- L478-489 `play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — skill_index: 1 for odd, 2 for even. rank: 0 normal, 1 merged/condition met, 2 double merged. lead: fraction of the skill animation to wait for before returning.…
- L491-500 `play_ultimate_animation() -> void`
- L517-519 `play_character_animation(anim_name: StringName) -> void`
- L594-614 `play_intro(extra_delay: float = 0.0) -> void` — Hides HUD + intent, then fades them in once the born animation ends. Called automatically by setup(). Call again with extra_delay to stagger units.
- L663-664 `set_manual_statuses(statuses: Array[Dictionary]) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.

Private:
- L100-141 `_ready`
- L144-155 `_process`
- L191-207 `_bind_unit`
- L226-236 `_setup_intent_badge_style`
- L245-247 `_on_intent_mouse_entered`
- L250-252 `_on_intent_mouse_exited`
- L310-313 `_kill_intent_tween`
- L320-332 `_setup_glow_style`
- L345-356 `_refresh_outline_glow`
- L362-363 `_enemy_holds_full_gauge`
- L369-374 `_on_unit_moxie_changed`
- L376-394 `_update_glow_visibility`
- L401-404 `_gui_input`
- L407-436 `_can_drop_data`
- L439-445 `_drop_data`
- L448-450 `_notification`
- L453-465 `_reset_preview`
- L503-514 `_play_skill_animation_for_card`
- L526-530 `_is_skill_anim`
- L533-536 `_on_sprite_action_started`
- L539-542 `_on_sprite_action_finished`
- L545-551 `_get_hud_nodes`
- L554-555 `_update_hud_visibility`
- L560-585 `_set_hud_hidden`
- L617-631 `_finish_intro`
- L634-637 `_cancel_intro`
- L640-643 `_kill_intro_tween`
- L646-650 `_get_intro_duration`
- L667-668 `_on_unit_statuses_changed`
- L674-699 `_refresh_display`
- L702-703 `_draw_health_bar`
- L706-710 `_bar_delays`
- L713-714 `_bar_canvas_size`
- L717-722 `_on_death_visual_started`
- L725-731 `_on_unit_damaged`
- L732-743 `_get_effective_hit_flash_delay`
- L748-751 `_get_effective_status_delay`
- L754-763 `_get_effective_death_delay`
- L770-787 `_render_skill_preview_icons`
- L792-795 `_normalize_unit_key`
- L798-808 `_load_unit_texture`
- L811-817 `_apply_spine_portrait`
- L820-836 `_find_first_tres`
- L839-858 `_apply_sample_texture`
- L861-865 `_ignore_mouse_recursively`

Uses: Card, CardDrag, CardIconCatalog, OutlineGlow, SkillData, SpinePortrait, StatusIconCatalog, Unit, UnitHealthBar, UnitStatusStrip
Used by: GDTest/EnemyUltAuraTest.gd, GDTest/UnitHealthBarTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/Spine/, res://Scenes/Textures/sampleUnits/

