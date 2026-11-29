<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.gd` — `class_name UnitUI` extends `PanelContainer`

`895` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L662 `SHOW_SKILL_PREVIEW_STRIP: bool = false` — Legacy skill-category preview rows in the same section (kept off).
- L664 `SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS` — The badge strip's own switch, mirrored so the layout can ask without reaching into it.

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
- L50 `intro_extra_delay: float = 0.0` — Extra wait after the born animation ends. Negative = start fading before born ends.
- L51 `intro_fade_in_time: float = 0.35`

Onready:
- L60 `intent_label: Label`
- L61 `status_section: VBoxContainer`
- L62 `status_icons_grid: GridContainer`
- L63 `skill_preview_box: VBoxContainer`
- L64 `skill_1_row: HBoxContainer`
- L65 `skill_1_icons: HBoxContainer`
- L66 `skill_2_row: HBoxContainer`
- L67 `skill_2_icons: HBoxContainer`
- L69 `health_bar_canvas: Control`
- L70 `health_shield_container: Control`
- L71 `hp_bar: ProgressBar`
- L72 `shield_bar: ProgressBar`
- L74 `oval_body: PanelContainer`
- L75 `sprite: Control`
- L76 `name_label: Label`
- L77 `hover_glow: Panel`

State:
- L37 `_hud_tween: Tween`
- L38 `_hud_hidden: bool = false`
- L44 `_intent_tween: Tween`
- L46 `_intent_visible: bool = false` — Whether the label should end up shown, even mid-fade
- L53 `_intro_active: bool = false`
- L54 `_intro_tween: Tween`
- L55 `_pending_intent: Dictionary = {}`
- L56 `_skill_hud_active: bool = false`
- L58 `unit: Unit`
- L79 `_stagger_style: StyleBoxEmpty`
- L80 `_is_target_highlighted: bool = false`
- L81 `_is_drag_hovering: bool = false`
- L82 `_is_orb_linked_highlighted: bool = false`
- L83 `_hovered_drag_card: Card = null`
- L84 `_intent_style: StyleBoxEmpty`
- L85 `_glow: OutlineGlow`
- L86 `_ult_warning_active: bool = false`
- L93 `_health_bar: UnitHealthBar = UnitHealthBar.new()` — Everything about the HP / shield bar - the display lag behind the model, the damage chip, the shield flash, the dynamic scale, the death shatter and every pixel…
- L97 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()` — Everything about the status badge strip - which statuses are shown, when it rebuilds and the badges themselves - lives in UnitStatusStrip.

Public API:
- L165-192 `setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void`
- L214-223 `set_staggered(is_lower: bool) -> void`
- L243-246 `set_intent_ult_warning(warn: bool) -> void`
- L260-289 `show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void` — delay: seconds to wait before fading in (used to stagger enemies).
- L293-311 `clear_intent(animated: bool = false) -> void` — animated = true fades out; false hides instantly.
- L339-341 `set_target_highlight(highlight: bool) -> void`
- L344-346 `set_orb_linked_highlight(highlight: bool) -> void`
- L482-493 `play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — skill_index: 1 for odd, 2 for even. rank: 0 normal, 1 merged/condition met, 2 double merged. lead: fraction of the skill animation to wait for before returning.…
- L495-504 `play_ultimate_animation() -> void`
- L521-523 `play_character_animation(anim_name: StringName) -> void`
- L599-619 `play_intro(extra_delay: float = 0.0) -> void` — Hides HUD + intent, then fades them in once the born animation ends. Called automatically by setup(). Call again with extra_delay to stagger units.
- L668-669 `set_manual_statuses(statuses: Array[Dictionary]) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.

Private:
- L103-144 `_ready`
- L147-158 `_process`
- L195-211 `_bind_unit`
- L230-240 `_setup_intent_badge_style`
- L249-251 `_on_intent_mouse_entered`
- L254-256 `_on_intent_mouse_exited`
- L314-317 `_kill_intent_tween`
- L324-336 `_setup_glow_style`
- L349-360 `_refresh_outline_glow`
- L366-367 `_enemy_holds_full_gauge`
- L373-378 `_on_unit_moxie_changed`
- L380-398 `_update_glow_visibility`
- L405-408 `_gui_input`
- L411-440 `_can_drop_data`
- L443-449 `_drop_data`
- L452-454 `_notification`
- L457-469 `_reset_preview`
- L507-518 `_play_skill_animation_for_card`
- L530-534 `_is_skill_anim`
- L537-540 `_on_sprite_action_started`
- L543-546 `_on_sprite_action_finished`
- L549-555 `_get_hud_nodes`
- L559-560 `_update_hud_visibility`
- L565-590 `_set_hud_hidden`
- L622-636 `_finish_intro`
- L639-642 `_cancel_intro`
- L645-648 `_kill_intro_tween`
- L651-655 `_get_intro_duration`
- L673-674 `_on_unit_statuses_changed`
- L682-707 `_refresh_display`
- L712-713 `_draw_health_bar`
- L718-722 `_bar_delays`
- L726-729 `_bar_canvas_size`
- L735-740 `_on_death_visual_started`
- L745-751 `_on_unit_damaged`
- L752-763 `_get_effective_hit_flash_delay`
- L768-771 `_get_effective_status_delay`
- L774-783 `_get_effective_death_delay`
- L790-807 `_render_skill_preview_icons`
- L812-815 `_normalize_unit_key`
- L820-830 `_load_unit_texture`
- L835-841 `_apply_spine_portrait`
- L845-861 `_find_first_tres`
- L866-885 `_apply_sample_texture`
- L888-892 `_ignore_mouse_recursively`

Uses: Card, CardDrag, CardIconCatalog, OutlineGlow, SkillData, SpinePortrait, StatusIconCatalog, Unit, UnitHealthBar, UnitStatusStrip
Used by: GDTest/EnemyUltAuraTest.gd, GDTest/UnitHealthBarTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/Spine/, res://Scenes/Textures/sampleUnits/

