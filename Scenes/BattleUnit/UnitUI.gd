class_name UnitUI
extends PanelContainer

signal card_dropped_on_unit(card: Card, unit: Unit)
signal unit_clicked(unit: Unit)
signal card_hover_started(unit: Unit, card: Card, anchor_rect: Rect2)
signal card_hover_ended(unit: Unit)
signal intent_hover_started(unit: Unit, anchor_rect: Rect2)
signal intent_hover_ended(unit: Unit)

const PLACEHOLDER_ICON: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")
const STAGGER_OFFSET_Y: float = 65.0
const SPINE_BASE_DIR = "res://Scenes/BattleUnit/Spine/"

@export var icon_catalog: CardIconCatalog
@export var status_icon_catalog: StatusIconCatalog

@export_group("Spine Override")
## Toggle this on to manually assign a .tres file below.
@export var use_override_spine: bool = false
@export var override_spine_data: Resource

@export_group("Hit Flash Timing")
@export_range(0.0, 3.0, 0.05) var hit_flash_delay: float = 0.0

@export_group("Status Apply Delay")
## How long the badge strip waits before showing a new/stacked status, so it
## lands together with the hit reaction.
## -1 = reuse the damage delay above (hit_flash_delay / sprite hit_reaction_delay).
## TEMPORARY: this is a stand-in until a full animation track drives the timing.
@export_range(-1.0, 3.0, 0.05) var status_apply_delay: float = -1.0

@export_group("Skill HUD Fade")
@export_range(0.0, 1.0, 0.01) var hud_fade_out_time: float = 0.12
@export_range(0.0, 1.0, 0.01) var hud_fade_in_time: float = 0.25

var _hud_tween: Tween
var _hud_hidden: bool = false

@export_group("Intent Label")
@export_range(0.0, 1.0, 0.01) var intent_fade_in_time: float = 0.25
@export_range(0.0, 1.0, 0.01) var intent_fade_out_time: float = 0.2

var _intent_tween: Tween
## Whether the label should end up shown, even mid-fade
var _intent_visible: bool = false

@export_group("Intro Fade")
## Extra wait after the born animation ends. Negative = start fading before born ends.
@export_range(-2.0, 2.0, 0.05) var intro_extra_delay: float = 0.0
@export_range(0.0, 2.0, 0.01) var intro_fade_in_time: float = 0.35

var _intro_active: bool = false
var _intro_tween: Tween
var _pending_intent: Dictionary = {}
var _skill_hud_active: bool = false

var unit: Unit

@onready var intent_label: Label = $VBox/IntentLabel
@onready var status_section: VBoxContainer = $VBox/StatusSection
@onready var status_icons_grid: GridContainer = $VBox/StatusSection/StatusIconsGrid
@onready var skill_preview_box: VBoxContainer = $VBox/StatusSection/SkillPreview
@onready var skill_1_row: HBoxContainer = $VBox/StatusSection/SkillPreview/Skill1Row
@onready var skill_1_icons: HBoxContainer = $VBox/StatusSection/SkillPreview/Skill1Row/Icons
@onready var skill_2_row: HBoxContainer = $VBox/StatusSection/SkillPreview/Skill2Row
@onready var skill_2_icons: HBoxContainer = $VBox/StatusSection/SkillPreview/Skill2Row/Icons

@onready var health_bar_canvas: Control = $VBox/HealthShieldContainer/BarCanvas
@onready var health_shield_container: Control = $VBox/HealthShieldContainer
@onready var hp_bar: ProgressBar = $VBox/HealthShieldContainer/HpBar
@onready var shield_bar: ProgressBar = $VBox/HealthShieldContainer/ShieldBar

@onready var oval_body: PanelContainer = $VBox/OvalBody
@onready var sprite: Control = $VBox/OvalBody/BodyVBox/CharacterSprite
@onready var name_label: Label = $VBox/OvalBody/BodyVBox/NameLabel
@onready var hover_glow: Panel = $HoverGlow

var _stagger_style: StyleBoxEmpty
var _is_target_highlighted: bool = false
var _is_drag_hovering: bool = false
var _is_orb_linked_highlighted: bool = false
var _hovered_drag_card: Card = null
var _intent_style: StyleBoxEmpty
var _glow: OutlineGlow
var _ult_warning_active: bool = false

#region Health bar
## Everything about the HP / shield bar - the display lag behind the model, the damage
## chip, the shield flash, the dynamic scale, the death shatter and every pixel of it -
## lives in UnitHealthBar. This widget keeps only the side effects the bar must not know
## about: the sprite, the HUD, the outline glow and the intent label.
var _health_bar: UnitHealthBar = UnitHealthBar.new()

## Everything about the status badge strip - which statuses are shown, when it rebuilds
## and the badges themselves - lives in UnitStatusStrip.
var _status_strip: UnitStatusStrip = UnitStatusStrip.new()
#endregion


#region Lifecycle

func _ready() -> void:
	clip_contents = false
	if is_instance_valid(sprite):
		sprite.clip_contents = false
		_glow = OutlineGlow.attach_to(sprite, 8.0, 15.0)
	else:
		_glow = OutlineGlow.attach_to(self, 8.0, 15.0)
	
	_ignore_mouse_recursively(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	intent_label.mouse_filter = Control.MOUSE_FILTER_PASS
	intent_label.mouse_entered.connect(_on_intent_mouse_entered)
	intent_label.mouse_exited.connect(_on_intent_mouse_exited)
	_setup_intent_badge_style(false)

	if status_icon_catalog == null:
		status_icon_catalog = StatusIconCatalog.new()

	_stagger_style = StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", _stagger_style)

	oval_body.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	name_label.visible = false
	skill_preview_box.visible = false
	status_icons_grid.visible = SHOW_STATUS_ICONS
	# Hidden Controls are skipped by the VBox, so the strip leaves no empty gap.
	status_section.visible = SHOW_STATUS_ICONS or SHOW_SKILL_PREVIEW_STRIP

	_setup_glow_style()
	if health_bar_canvas:
		health_bar_canvas.draw.connect(_draw_health_bar)
		
	clear_intent()
	
	# Use connect() by name: `sprite` is typed as Control, so
	# `sprite.action_started` would not pass the static type check.
	if sprite.has_signal("action_started"):
		sprite.connect("action_started", _on_sprite_action_started)
	if sprite.has_signal("action_finished"):
		sprite.connect("action_finished", _on_sprite_action_finished)
		
	_set_hud_hidden(true, true)


func _process(delta: float) -> void:
	if _is_drag_hovering:
		if not get_viewport().gui_is_dragging() or not get_global_rect().has_point(get_global_mouse_position()):
			_reset_preview()

	if unit == null or unit.data == null: return

	# The strip counts down a pending status change and rebuilds the badges once the
	# reaction delay has elapsed, so the badge lands with the hit animation (temporary
	# until a real anim track).
	_status_strip.step(delta, unit)
	_refresh_display(delta)

#endregion


#region Setup & Binding

func setup(p_unit: Unit, p_card_catalog: CardIconCatalog, p_status_catalog: StatusIconCatalog = null) -> void:
	_bind_unit(p_unit)
	icon_catalog = p_card_catalog
	if p_status_catalog != null:
		status_icon_catalog = p_status_catalog
	elif status_icon_catalog == null:
		status_icon_catalog = StatusIconCatalog.new()

	name_label.text = unit.data.display_name
	name_label.visible = false

	_health_bar.reset(unit)
	_status_strip.bind(status_icons_grid, PLACEHOLDER_ICON, status_icon_catalog)
	_status_strip.reset()

	_load_unit_texture(sprite, unit.data.display_name)
	_render_skill_preview_icons(skill_1_icons, unit.data.skill_1, false)
	_render_skill_preview_icons(skill_2_icons, unit.data.skill_2, false)

	_status_strip.refresh(unit)
	_refresh_display(0.0)

	# Play born animation
	if sprite.has_method("play_animation"):
		sprite.call("play_animation", &"born")
		
	_skill_hud_active = false
	play_intro()


func _bind_unit(p_unit: Unit) -> void:
	if unit != null and unit.damaged.is_connected(_on_unit_damaged):
		unit.damaged.disconnect(_on_unit_damaged)
	if unit != null and unit.statuses_changed.is_connected(_on_unit_statuses_changed):
		unit.statuses_changed.disconnect(_on_unit_statuses_changed)
	if unit != null and unit.moxie_changed.is_connected(_on_unit_moxie_changed):
		unit.moxie_changed.disconnect(_on_unit_moxie_changed)
	unit = p_unit
	if unit != null and not unit.damaged.is_connected(_on_unit_damaged):
		unit.damaged.connect(_on_unit_damaged)
	if unit != null and not unit.statuses_changed.is_connected(_on_unit_statuses_changed):
		unit.statuses_changed.connect(_on_unit_statuses_changed)
	if unit != null and not unit.moxie_changed.is_connected(_on_unit_moxie_changed):
		unit.moxie_changed.connect(_on_unit_moxie_changed)
	# A freshly bound unit has no pending intent warning yet, and no statuses drawn.
	_ult_warning_active = false
	_status_strip.reset()


func set_staggered(is_lower: bool) -> void:
	if _stagger_style == null:
		_stagger_style = StyleBoxEmpty.new()
		add_theme_stylebox_override("panel", _stagger_style)
	if is_lower:
		_stagger_style.content_margin_top = STAGGER_OFFSET_Y
		_stagger_style.content_margin_bottom = 0.0
	else:
		_stagger_style.content_margin_top = 0.0
		_stagger_style.content_margin_bottom = STAGGER_OFFSET_Y

#endregion


#region Intent Label

func _setup_intent_badge_style(ult_warning: bool) -> void:
	if _intent_style == null:
		_intent_style = StyleBoxEmpty.new()

	intent_label.add_theme_stylebox_override("normal", _intent_style)
	intent_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.82, 0.40, 1.0) if ult_warning else Color(1.0, 0.55, 0.55, 1.0)
	)
	intent_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
	intent_label.add_theme_constant_override("outline_size", 3)


func set_intent_ult_warning(warn: bool) -> void:
	_setup_intent_badge_style(warn)
	_ult_warning_active = warn
	_refresh_outline_glow()


func _on_intent_mouse_entered() -> void:
	if _intent_visible and unit != null and not unit.is_dead and not get_viewport().gui_is_dragging():
		intent_hover_started.emit(unit, intent_label.get_global_rect())


func _on_intent_mouse_exited() -> void:
	if unit != null:
		intent_hover_ended.emit(unit)


## delay: seconds to wait before fading in (used to stagger enemies).
func show_intent(text: String, _categories: PackedStringArray, delay: float = 0.0) -> void:
	# During the intro, save the request. _finish_intro() replays it.
	if _intro_active:
		_pending_intent = {"text": text, "categories": _categories, "delay": delay}
		return
		
	# Already showing (or fading in) this exact text, so don't restart and flicker.
	if _intent_visible and intent_label.text == text:
		return

	_kill_intent_tween()
	_intent_visible = true

	# Different text is still on screen: fade the old text out before swapping.
	var needs_swap := intent_label.text != text and intent_label.modulate.a > 0.01

	_intent_tween = create_tween()
	if delay > 0.0:
		_intent_tween.tween_interval(delay)

	if needs_swap:
		_intent_tween.tween_property(intent_label, "modulate:a", 0.0, intent_fade_out_time * 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_intent_tween.tween_callback(func() -> void: intent_label.text = text)
	else:
		intent_label.text = text

	# Fades from the current alpha, so an interrupted fade-out turns back smoothly.
	_intent_tween.tween_property(intent_label, "modulate:a", 1.0, intent_fade_in_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## animated = true fades out; false hides instantly.
func clear_intent(animated: bool = false) -> void:
	# A unit that is gone can never hold a pending Ultimate warning.
	if unit == null or unit.is_dead:
		_ult_warning_active = false
		_refresh_outline_glow()

	_pending_intent = {}
	_intent_visible = false
	_kill_intent_tween()

	if not animated or intent_label.modulate.a <= 0.01:
		intent_label.text = ""
		intent_label.modulate.a = 0.0
		return

	# Text stays (invisible) so the layout doesn't jump mid-attack.
	_intent_tween = create_tween()
	_intent_tween.tween_property(intent_label, "modulate:a", 0.0, intent_fade_out_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _kill_intent_tween() -> void:
	if _intent_tween and _intent_tween.is_valid():
		_intent_tween.kill()
	_intent_tween = null

#endregion


#region Outline Glow & Highlights

func _setup_glow_style() -> void:
	var glow_style := StyleBoxFlat.new()
	glow_style.bg_color = Color(1.0, 1.0, 1.0, 0.05)
	glow_style.border_width_left = 2
	glow_style.border_width_top = 2
	glow_style.border_width_right = 2
	glow_style.border_width_bottom = 2
	glow_style.border_color = Color(1.0, 0.9, 0.4, 0.95)
	glow_style.corner_radius_top_left = 8
	glow_style.corner_radius_top_right = 8
	glow_style.corner_radius_bottom_left = 8
	glow_style.corner_radius_bottom_right = 8
	hover_glow.add_theme_stylebox_override("panel", glow_style)


func set_target_highlight(highlight: bool) -> void:
	_is_target_highlighted = highlight
	_update_glow_visibility()


func set_orb_linked_highlight(highlight: bool) -> void:
	_is_orb_linked_highlighted = highlight
	_update_glow_visibility()


func _refresh_outline_glow() -> void:
	if _glow == null:
		return
	if unit != null and unit.is_dead:
		_glow.set_active(false)
		return
	if _is_orb_linked_highlighted or _is_drag_hovering or _is_target_highlighted:
		_glow.set_active(true, OutlineGlow.Preset.RUNETERRA_BLUE)
	elif _ult_warning_active or _enemy_holds_full_gauge():
		_glow.set_active(true, OutlineGlow.Preset.THREAT_CRIMSON)
	else:
		_glow.set_active(false)


## An enemy that already holds a full Moxie gauge is one step away from its
## Ultimate, so its threat aura carries over from the pre-turn intent preview
## straight into the cast instead of flickering off in between.
func _enemy_holds_full_gauge() -> bool:
	return unit != null and not unit.is_ally and unit.can_cast_ultimate


## An enemy's pending intent is spent the moment its Moxie actually changes:
## either the rolled value just landed, or the Ultimate consumed the gauge.
## Player-phase debuffs re-sync the preview from the live intents instead.
func _on_unit_moxie_changed(_current: int, _maximum: int) -> void:
	if unit == null or unit.is_ally:
		return
	_ult_warning_active = false
	_refresh_outline_glow()
		

func _update_glow_visibility() -> void:
	_refresh_outline_glow()
	
	if _glow != null:
		hover_glow.visible = false
		return
	
	if _is_target_highlighted:
		hover_glow.visible = true
		hover_glow.modulate = Color(1.0, 0.35, 0.35, 1.0)
	elif _is_drag_hovering:
		hover_glow.visible = true
		hover_glow.modulate = Color.WHITE
	elif _is_orb_linked_highlighted:
		hover_glow.visible = true
		hover_glow.modulate = Color(0.75, 0.88, 1.0, 0.85)
	else:
		hover_glow.visible = false
		hover_glow.modulate = Color.WHITE

#endregion


#region Drag & Drop

func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		unit_clicked.emit(unit)


func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	var drag: CardDrag = null
	if data is CardDrag:
		drag = data
	if drag == null or unit == null or unit.is_dead or not unit.is_ally:
		if _is_drag_hovering:
			_reset_preview()
		return false
	
	var changed_card := (not _is_drag_hovering) or (_hovered_drag_card != drag.card)
	_is_drag_hovering = true
	_hovered_drag_card = drag.card
	_update_glow_visibility()
	skill_preview_box.visible = SHOW_SKILL_PREVIEW_STRIP
	
	var is_merged: bool = drag.card.is_merged or drag.card.is_double_merged
	if drag.card.is_odd():
		skill_1_row.modulate = Color(1.3, 1.3, 1.0, 1.0)
		skill_2_row.modulate = Color(0.5, 0.5, 0.5, 0.5)
		_render_skill_preview_icons(skill_1_icons, unit.data.skill_1, is_merged)
	else:
		skill_2_row.modulate = Color(1.3, 1.3, 1.0, 1.0)
		skill_1_row.modulate = Color(0.5, 0.5, 0.5, 0.5)
		_render_skill_preview_icons(skill_2_icons, unit.data.skill_2, is_merged)
	
	if changed_card:
		var anchor := oval_body.get_global_rect() if is_instance_valid(oval_body) else get_global_rect()
		card_hover_started.emit(unit, drag.card, anchor)
	
	return true


func _drop_data(_pos: Vector2, data: Variant) -> void:
	var drag: CardDrag = null
	if data is CardDrag:
		drag = data
	_reset_preview()
	if drag != null:
		card_dropped_on_unit.emit(drag.card, unit)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		if _is_drag_hovering: _reset_preview()


func _reset_preview() -> void:
	var was_hovering := _is_drag_hovering
	_is_drag_hovering = false
	_hovered_drag_card = null
	_update_glow_visibility()
	skill_preview_box.visible = false
	skill_1_row.modulate = Color.WHITE
	skill_2_row.modulate = Color.WHITE
	if unit and unit.data:
		_render_skill_preview_icons(skill_1_icons, unit.data.skill_1, false)
		_render_skill_preview_icons(skill_2_icons, unit.data.skill_2, false)
	if was_hovering and unit != null:
		card_hover_ended.emit(unit)

#endregion


#region Character Animation

## skill_index: 1 for odd, 2 for even.
## rank: 0 normal, 1 merged/condition met, 2 double merged.
## lead: fraction of the skill animation to wait for before returning. 1.0 waits
##       for the whole animation, which is what the player's own turn needs;
##       chained turns pass less so the next actor may start while this one
##       finishes its follow-through (see SpinePortrait.play_skill_and_wait).
func play_skill_animation(skill_index: int, rank: int = 0, lead: float = 1.0) -> void:
	if sprite == null:
		return
	var spine_portrait: SpinePortrait = sprite as SpinePortrait
	if spine_portrait != null:
		await spine_portrait.play_skill_and_wait(skill_index, rank, lead)
	elif sprite.has_method("play_skill_and_wait"):
		# Unknown sprite type: it has no overlap support, so it plays in full.
		await sprite.call("play_skill_and_wait", skill_index, rank)
	elif sprite.has_method("play_skill"):
		sprite.call("play_skill", skill_index, rank)
		

func play_ultimate_animation() -> void:
	if sprite == null:
		return
	var spine_portrait: SpinePortrait = sprite as SpinePortrait
	if spine_portrait != null:
		await spine_portrait.play_ultimate_and_wait()
	elif sprite.has_method("play_ultimate_and_wait"):
		await sprite.call("play_ultimate_and_wait")
	elif sprite.has_method("play_animation"):
		sprite.call("play_animation", &"unique")


func _play_skill_animation_for_card(card: Card) -> void:
	if not sprite or not sprite.has_method("play_animation"): return

	if card.is_odd():
		if card.is_double_merged:
			sprite.call("play_animation", &"skill1_2")
		elif card.is_merged:
			sprite.call("play_animation", &"skill1_1")
		else:
			sprite.call("play_animation", &"skill1")
	else:
		sprite.call("play_animation", &"skill2_1")


func play_character_animation(anim_name: StringName) -> void:
	if sprite and sprite.has_method("play_animation"):
		sprite.call("play_animation", anim_name)

#endregion


#region Skill HUD fade

func _is_skill_anim(anim: StringName) -> bool:
	if sprite == null or not sprite.has_method("is_skill_animation"):
		return false
	var res: bool = sprite.call("is_skill_animation", anim)
	return res


func _on_sprite_action_started(anim: StringName) -> void:
	if _is_skill_anim(anim):
		_skill_hud_active = true
		_update_hud_visibility()


func _on_sprite_action_finished(anim: StringName) -> void:
	if _is_skill_anim(anim):
		_skill_hud_active = false
		_update_hud_visibility()


func _get_hud_nodes() -> Array[Control]:
	var nodes: Array[Control] = []
	if is_instance_valid(health_shield_container):
		nodes.append(health_shield_container)
	if is_instance_valid(status_icons_grid):
		nodes.append(status_icons_grid)
	return nodes


## Single source of truth: hidden while the intro OR a skill is running.
func _update_hud_visibility(instant: bool = false, duration: float = -1.0) -> void:
	_set_hud_hidden(_intro_active or _skill_hud_active, instant, duration)


## Fades the health bar and status icons. Uses modulate (not visible)
## so the VBox layout, and therefore the character, never shifts.
func _set_hud_hidden(hidden: bool, instant: bool = false, duration_override: float = -1.0) -> void:
	if _hud_hidden == hidden and not instant:
		return
	_hud_hidden = hidden

	if _hud_tween != null and _hud_tween.is_valid():
		_hud_tween.kill()
	_hud_tween = null

	var nodes := _get_hud_nodes()
	if nodes.is_empty():
		return

	var target_alpha: float = 0.0 if hidden else 1.0
	if instant:
		for n in nodes:
			n.modulate.a = target_alpha
		return

	var duration: float = duration_override if duration_override >= 0.0 \
		else (hud_fade_out_time if hidden else hud_fade_in_time)
	_hud_tween = create_tween().set_parallel(true)
	_hud_tween.set_trans(Tween.TRANS_SINE)
	_hud_tween.set_ease(Tween.EASE_IN if hidden else Tween.EASE_OUT)
	for n in nodes:
		_hud_tween.tween_property(n, "modulate:a", target_alpha, duration)

#endregion


#region Intro fade

## Hides HUD + intent, then fades them in once the born animation ends.
## Called automatically by setup(). Call again with extra_delay to stagger units.
func play_intro(extra_delay: float = 0.0) -> void:
	_kill_intro_tween()

	# If an intent is already on screen (replayed intro), save it so it fades back in.
	if _intent_visible and not _intro_active and intent_label.text != "":
		_pending_intent = {
			"text": intent_label.text,
			"categories": PackedStringArray(),
			"delay": 0.0,
		}
	_intro_active = true

	_kill_intent_tween()
	_intent_visible = false
	intent_label.modulate.a = 0.0
	_update_hud_visibility(true)

	var delay: float = maxf(0.0, _get_intro_duration() + intro_extra_delay + extra_delay)
	_intro_tween = create_tween()
	_intro_tween.tween_interval(delay)
	_intro_tween.tween_callback(_finish_intro)


func _finish_intro() -> void:
	_intro_tween = null
	if not _intro_active:
		return
	_intro_active = false
	_update_hud_visibility(false, intro_fade_in_time)

	if not _pending_intent.is_empty():
		var p: Dictionary = _pending_intent
		_pending_intent = {}
		var p_text: String = p["text"]
		var p_cats: PackedStringArray = p["categories"]
		var p_delay: float = p["delay"]
		# The original stagger delay still applies, so intents cascade in.
		show_intent(p_text, p_cats, p_delay)


func _cancel_intro() -> void:
	_kill_intro_tween()
	_intro_active = false
	_pending_intent = {}


func _kill_intro_tween() -> void:
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	_intro_tween = null


func _get_intro_duration() -> float:
	if sprite != null and sprite.has_method("get_intro_duration"):
		var dur: float = sprite.call("get_intro_duration")
		return dur
	return 0.0  # Fallback TextureRect: fade in right away.

#endregion


#region Status Icons
## Legacy skill-category preview rows in the same section (kept off).
const SHOW_SKILL_PREVIEW_STRIP: bool = false
## The badge strip's own switch, mirrored so the layout can ask without reaching into it.
const SHOW_STATUS_ICONS: bool = UnitStatusStrip.SHOW_STATUS_ICONS

## Overrides the unit's own statuses, for tests and tooling. An empty array hands the
## strip back to the unit.
func set_manual_statuses(statuses: Array[Dictionary]) -> void:
	_status_strip.set_manual(statuses, unit)


## The unit applied/stacked/ticked a status; the strip decides when the badge appears.
func _on_unit_statuses_changed() -> void:
	_status_strip.note_status_change(_get_effective_status_delay(), unit)
#endregion


#region Health Bar

## One frame of the bar, plus the side effects the bar deliberately does not own: the
## sprite's dead / flinch / hit-flash state, the HUD, the outline glow and the intent
## label. The bar itself lives in UnitHealthBar.
func _refresh_display(delta: float) -> void:
	if unit == null or unit.data == null:
		return
	if sprite.has_method("set_dead"):
		sprite.call("set_dead", unit.is_dead)

	var result: Dictionary = _health_bar.step(delta, unit, _bar_delays(), _bar_canvas_size())
	var died_now: bool = result["died_now"]
	var hit_flash: float = result["hit_flash"]
	var is_dead_visual: bool = result["is_dead_visual"]
	var needs_redraw: bool = result["needs_redraw"]

	if died_now:
		_on_death_visual_started()
	if sprite.has_method("set_hit_flash"):
		sprite.call("set_hit_flash", hit_flash)

	# A dead unit is left as the shatter: the portrait fades with it, and none of the
	# living bar is drawn any more.
	if is_dead_visual:
		sprite.modulate = sprite.modulate.lerp(Color(0.35, 0.35, 0.35, 0.55), delta * 8.0)
	else:
		sprite.modulate = Color.WHITE

	if needs_redraw and health_bar_canvas != null:
		health_bar_canvas.queue_redraw()


## The bar draws itself: `health_bar_canvas.draw` is the signal, and every pixel of the
## HP / shield bar belongs to the bar.
func _draw_health_bar() -> void:
	_health_bar.draw(health_bar_canvas, unit)


## The two reaction delays the bar needs, read off the sprite exactly like the damage
## reaction itself (temporary until a real animation track drives the timing).
func _bar_delays() -> Dictionary:
	return {
		"hit_flash": _get_effective_hit_flash_delay(),
		"death": _get_effective_death_delay(),
	}


## The bar canvas' size, or zero before it has been laid out.
func _bar_canvas_size() -> Vector2:
	return Vector2.ZERO if health_bar_canvas == null else health_bar_canvas.size


## The unit's death has been visible for the reaction delay: drop the intro and the skill
## HUD, clear the intent a dead unit can no longer hold, and refresh the glow. The shatter
## itself is already running inside the bar.
func _on_death_visual_started() -> void:
	_cancel_intro()
	_skill_hud_active = false
	_set_hud_hidden(false, true)
	_refresh_outline_glow()
	clear_intent(true)


## The model already took the hit; the bar withholds it until the flinch connects. The
## flinch fires for shield-only hits too.
func _on_unit_damaged(hp_lost: int, shield_lost: int) -> void:
	if not _health_bar.record_damage(hp_lost, shield_lost, _get_effective_hit_flash_delay()):
		return
	if sprite.has_method("play_hit"):
		sprite.call("play_hit")
	elif sprite.has_method("play_animation"):
		sprite.call("play_animation", &"hit", false)
func _get_effective_hit_flash_delay() -> float:
	if hit_flash_delay > 0.0:
		return hit_flash_delay
	if sprite != null:
		var v: Variant = sprite.get("hit_reaction_delay")
		if v is float:
			var vf: float = v
			return vf
		elif v is int:
			var vi: int = v
			return float(vi)
	return 0.0


## Delay used to reveal a status change. Falls back to the damage reaction delay
## so badges, HP bar and flinch all resolve on the same beat.
func _get_effective_status_delay() -> float:
	if status_apply_delay >= 0.0:
		return status_apply_delay
	return _get_effective_hit_flash_delay()


func _get_effective_death_delay() -> float:
	if sprite != null:
		var v: Variant = sprite.get("death_animation_delay")
		if v is float:
			var vf: float = v
			return vf
		elif v is int:
			var vi: int = v
			return float(vi)
	return 0.0

#endregion


#region Helpers

func _render_skill_preview_icons(container: HBoxContainer, skill: SkillData, is_merged: bool) -> void:
	for child in container.get_children():
		child.queue_free()
	if not SHOW_SKILL_PREVIEW_STRIP:
		return
	if skill == null or icon_catalog == null: return

	var categories: PackedStringArray = skill.get_active_categories(is_merged)
	for cat in categories:
		var tex := icon_catalog.get_icon(cat)
		if tex == null: tex = PLACEHOLDER_ICON
		var rect := TextureRect.new()
		rect.texture = tex
		rect.custom_minimum_size = Vector2(16, 16)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		container.add_child(rect)


## Lower-case alphanumerics only, so "Normal Enemy!" and "normal_enemy" both match the
## same folder and file.
func _normalize_unit_key(display_name: String) -> String:
	var regex := RegEx.new()
	regex.compile("[^a-zA-Z0-9]")
	return regex.sub(display_name, "", true).to_lower()


## Points the sprite at the unit's art: a Spine portrait gets its skeleton, a plain
## texture gets the sample image whose filename normalises to the unit's name.
func _load_unit_texture(target_sprite: Control, unit_display_name: String) -> void:
	if target_sprite.has_method("configure_from_unit"):
		target_sprite.call("configure_from_unit", unit_display_name, not unit.is_ally)
		if target_sprite.has_method("set_skeleton_data"):
			_apply_spine_portrait(target_sprite, unit_display_name)
		return

	var texture_rect := target_sprite as TextureRect
	if texture_rect == null:
		return
	_apply_sample_texture(texture_rect, unit_display_name)


## A Spine portrait takes the manual override if one is switched on, else the first
## `.tres` in the folder named after the unit.
func _apply_spine_portrait(target_sprite: Control, display_name: String) -> void:
	if use_override_spine and override_spine_data != null:
		target_sprite.call("set_skeleton_data", override_spine_data)
		return
	var loaded: Resource = _find_first_tres(SPINE_BASE_DIR + _normalize_unit_key(display_name) + "/")
	if loaded != null:
		target_sprite.call("set_skeleton_data", loaded)


## The first `.tres` in `dir_path`, or null when the folder is missing or holds none.
func _find_first_tres(dir_path: String) -> Resource:
	if not DirAccess.dir_exists_absolute(dir_path):
		return null
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return null
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".tres"):
			var loaded: Resource = load(dir_path + file_name)
			if loaded != null:
				dir.list_dir_end()
				return loaded
		file_name = dir.get_next()
	dir.list_dir_end()
	return null


## A plain sprite wears the sample art whose filename normalises to the unit's name, or
## the placeholder icon when there is no match.
func _apply_sample_texture(texture_rect: TextureRect, display_name: String) -> void:
	texture_rect.texture = PLACEHOLDER_ICON
	var dir_path := "res://Scenes/Textures/sampleUnits/"
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var normalized_target := _normalize_unit_key(display_name)
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and not file_name.ends_with(".import"):
			var normalized_file := _normalize_unit_key(file_name.get_basename())
			if normalized_file == normalized_target:
				var loaded := load(dir_path + file_name.trim_suffix(".import")) as Texture2D
				if loaded != null:
					texture_rect.texture = loaded
					dir.list_dir_end()
					return
		file_name = dir.get_next()
	dir.list_dir_end()


func _ignore_mouse_recursively(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse_recursively(child)

#endregion
