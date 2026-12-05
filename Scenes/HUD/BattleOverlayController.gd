class_name BattleOverlayController
extends Node
## Builds E1–E3 on the left, A1–A3 on the right, manages the tooltip layer,
## and safely bridges UnitUI hover & wave transitions without freed-instance errors.

signal ally_ultimate_requested(ally: Unit)

## How long the rails take to step off stage when the battle ends.
const RAIL_RETREAT_TIME: float = 0.22

var icon_catalog: CardIconCatalog
var tooltip_icon_catalog: TooltipIconCatalog
var game_manager: Node
## The Deck / Discard pile viewer: two top-bar stats that open a read-only card list.
## The squad's shared grid inventory, opened from the Bag button on the same bar.
var pile_viewer: PileViewerBinding = PileViewerBinding.new()
var inventory_panel: InventoryBinding = InventoryBinding.new()
## The scene whose `EntityOverlay/AlliesRow` and `EnemiesRow` this controller binds to.
## Left unset it defaults to the scene root that owns this node; a test can inject a
## stand-in. The rows are resolved from it, never by walking up the tree.
var scene_root: Node

var _rail_layer: CanvasLayer
var _enemy_rail: VBoxContainer
var _ally_rail: VBoxContainer

var _tooltip_layer: CanvasLayer
var _tooltip: SkillTooltipPopup
var _keyword_stack: KeywordTooltipStack
var _inspection: TooltipInspectionState = TooltipInspectionState.new()
# The cards the player has followed; entry `n` explains a term `n` definitions deep, so only
# the terms actually inspected are ever on screen.
var _chain: Array[Dictionary] = []

var _orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {}
var _units_to_ui: Dictionary[Unit, UnitUI] = {}
var _current_ally_units: Array[Unit] = []
var _current_enemy_units: Array[Unit] = []

var _allies_row: Control
var _enemies_row: Control
var _player_input_enabled: bool = false
var _auto_sync_queued: bool = false
var _finger_down: bool = false
var _pointer: Vector2 = Vector2.ZERO
var _pointer_seen: bool = false
var _escape_swallowed: bool = false
var _anchor_rect: Rect2 = Rect2()


func _ready() -> void:
	if tooltip_icon_catalog == null:
		tooltip_icon_catalog = TooltipIconCatalog.new()
	_build_rails()
	_build_tooltip()
	EventBus.ultimate_cast.connect(_on_ultimate_cast)
	EventBus.wave_started.connect(_on_wave_or_turn_changed)
	EventBus.turn_started.connect(_on_wave_or_turn_changed)
	EventBus.game_over.connect(_on_game_over)
	call_deferred("_auto_bind_scene_rows")


# One frame of tooltip bookkeeping, and nothing at all while no callout is open.
func _process(delta: float) -> void:
	if not _inspection.is_open():
		return
	_update_pointer_surfaces()
	if not _inspection.step(delta):
		_dismiss_inspection()
		return
	_tooltip.set_locked_visual(_inspection.is_locked())
	if _inspection.keyword_id.is_empty() and _keyword_stack.is_open():
		_chain.clear()
		_keyword_stack.hide_keywords()


# The pointer's own report, from the events rather than from the OS cursor: no synthetic pointer
# moves that cursor, and a headless run has none at all.
func _update_pointer_surfaces() -> void:
	if _inspection.is_drag or not _pointer_seen:
		return
	_inspection.set_body_hovered(
		_tooltip != null and _tooltip.visible and _tooltip.is_pointer_on_body(_pointer)
	)
	_inspection.set_callout_hovered(
		_tooltip != null and _tooltip.visible and _tooltip.get_callout_rect().has_point(_pointer)
	)
	_inspection.set_sub_tooltip_hovered(
		_keyword_stack != null and _keyword_stack.is_open()
		and _keyword_stack.get_stack_rect().has_point(_pointer)
	)


func _track_pointer(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pointer = (event as InputEventMouseMotion).position
	elif event is InputEventMouseButton:
		_pointer = (event as InputEventMouseButton).position
	elif event is InputEventScreenTouch:
		_pointer = (event as InputEventScreenTouch).position
	elif event is InputEventScreenDrag:
		_pointer = (event as InputEventScreenDrag).position
	else:
		return
	_pointer_seen = true


# The keyboard and the two touch gestures a mouse does not have. Escape is swallowed on both
# edges, or its release would reach the hotkey route and toggle the settings window.
func _input(event: InputEvent) -> void:
	_track_pointer(event)
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	if event is InputEventKey and _handle_escape(event as InputEventKey):
		return
	if event is InputEventMouseButton:
		_handle_click(event as InputEventMouseButton)


# A click asks for an ally's kit - far too much text to flash under a passing pointer - and pins it.
func _handle_click(click: InputEventMouseButton) -> void:
	if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if inventory_panel != null and inventory_panel.is_open():
		return
	if not _inspection.is_open():
		_open_ally_kit_at(click.position)
		return
	_click_with_panel_open(click)


func _click_with_panel_open(click: InputEventMouseButton) -> void:
	if _inspection.is_drag or _target_prompt_pending():
		return
	if _pointer_on_panels(click.position):
		return
	if _open_ally_kit_at(click.position):
		return
	if _inspection.is_locked():
		_dismiss_inspection()
	elif _pointer_on_anchor(click.position):
		_pin_inspection()


func _handle_escape(key: InputEventKey) -> bool:
	if key.keycode != KEY_ESCAPE:
		return false
	if key.pressed and _inspection.is_open():
		_dismiss_inspection()
		_escape_swallowed = true
	elif not key.pressed and _escape_swallowed:
		_escape_swallowed = false
	else:
		return false
	get_viewport().set_input_as_handled()
	return true


func _handle_touch(touch: InputEventScreenTouch) -> void:
	_finger_down = touch.pressed
	if inventory_panel != null and inventory_panel.is_open():
		return
	if not _inspection.is_open():
		return
	if not touch.pressed:
		_inspection.cancel_hold()
	elif not _inspection.is_locked():
		_inspection.begin_hold()
	elif not _pointer_on_panels(touch.position) and not _pointer_on_ally(touch.position):
		_dismiss_inspection()


func _pointer_on_panels(point: Vector2) -> bool:
	if _tooltip != null and _tooltip.visible and _tooltip.get_callout_rect().has_point(point):
		return true
	return (
		_keyword_stack != null and _keyword_stack.is_open()
		and _keyword_stack.get_stack_rect().has_point(point)
	)


func _pointer_on_anchor(point: Vector2) -> bool:
	return _anchor_rect.has_area() and _anchor_rect.has_point(point)


# A tap on the unit its own kit describes is not a dismissal: the emulated press that follows it
# is what keeps the panel there.
func _pointer_on_ally(point: Vector2) -> bool:
	return AllyKitHitTest.ally_under(_units_to_ui, point) != null


# `target_candidates` is BattleScene's, and non-empty only while that click is a prompt's answer.
func _target_prompt_pending() -> bool:
	var root: Node = scene_root if scene_root != null else owner
	if root == null or not ("target_candidates" in root):
		return false
	var raw: Variant = root.get("target_candidates")
	if raw is Array:
		var candidates: Array = raw
		return not candidates.is_empty()
	return false


func _pin_inspection() -> void:
	if not _inspection.is_open():
		return
	_inspection.lock()
	_tooltip.set_locked_visual(true)


func setup(
	p_game_manager: Node,
	p_icon_catalog: CardIconCatalog,
	p_tooltip_icon_catalog: TooltipIconCatalog = null
) -> void:
	game_manager = p_game_manager
	icon_catalog = p_icon_catalog
	if p_tooltip_icon_catalog != null:
		tooltip_icon_catalog = p_tooltip_icon_catalog
	elif tooltip_icon_catalog == null:
		tooltip_icon_catalog = TooltipIconCatalog.new()
	if _tooltip != null:
		_tooltip.icon_catalog = icon_catalog
	if _keyword_stack != null:
		_keyword_stack.icon_catalog = tooltip_icon_catalog
	pile_viewer.game_manager = p_game_manager as GameManager
	inventory_panel.game_manager = p_game_manager as GameManager
	_auto_bind_scene_rows()
	_setup_top_bar_panels()

## Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
func rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void:
	var live_allies: Array[UnitUI] = _live_uis(ally_uis)
	var live_enemies: Array[UnitUI] = _live_uis(enemy_uis)

	# Re-bind the live nodes first, so the rails below can read each unit's portrait.
	_units_to_ui.clear()
	_rebind_uis(live_enemies)
	_rebind_uis(live_allies)

	_sync_rail(_enemy_rail, live_enemies, "E", true)
	_sync_rail(_ally_rail, live_allies, "A", false)

	sync_enemy_intent_previews()

	var run: GameManager = game_manager as GameManager
	pile_viewer.refresh(run.state if run != null else null)
	inventory_panel.refresh(run.state if run != null else null)


# The UnitUI nodes that are still usable: a freed node is not evidence of who is on the board.
func _live_uis(candidates: Array[UnitUI]) -> Array[UnitUI]:
	var live: Array[UnitUI] = []
	for uui: UnitUI in candidates:
		if _is_live_unit_ui(uui):
			live.append(uui)
	return live


func _rebind_uis(uis: Array[UnitUI]) -> void:
	for uui: UnitUI in uis:
		_bind_unit_ui(uui)
		var orb: MoxieOrbUI = _get_valid_orb(uui.unit)
		if orb != null:
			orb.set_portrait(_extract_unit_portrait(uui, uui.unit))


func _units_of(uis: Array[UnitUI]) -> Array[Unit]:
	var units: Array[Unit] = []
	for uui: UnitUI in uis:
		units.append(uui.unit)
	return units


func _sync_rail(rail: VBoxContainer, uis: Array[UnitUI], badge_prefix: String, is_enemy: bool) -> void:
	var units: Array[Unit] = _units_of(uis)
	var previous: Array[Unit] = _current_enemy_units if is_enemy else _current_ally_units
	if _same_units_and_valid_orbs(previous, units):
		if not is_enemy:
			set_player_turn_interactive(_player_input_enabled)
		return
	for unit: Unit in previous:
		_orbs_by_unit.erase(unit)
	_clear_container(rail)
	if is_enemy:
		_current_enemy_units = units
	else:
		_current_ally_units = units
	for index: int in range(uis.size()):
		var uui: UnitUI = uis[index]
		var orb: MoxieOrbUI = _spawn_orb(rail, uui.unit, "%s%d" % [badge_prefix, index + 1], uui)
		if not is_enemy:
			orb.set_interactable(_player_input_enabled)
		_orbs_by_unit[uui.unit] = orb


## Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
func set_player_turn_interactive(enabled: bool) -> void:
	_player_input_enabled = enabled
	for u: Unit in _orbs_by_unit.keys().duplicate():
		if u == null or not u.is_ally:
			continue
		var orb := _get_valid_orb(u)
		if orb != null:
			orb.set_interactable(enabled)


## Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
func sync_enemy_intent_previews() -> void:
	for u: Unit in _orbs_by_unit.keys().duplicate():
		if u == null or u.is_ally:
			continue

		var intent := _find_intent_for_enemy(u)
		var orb := _get_valid_orb(u)
		if orb != null:
			orb.set_preview_gain(intent.effective_value if intent != null and not u.is_dead else 0)

		var uui := _get_valid_unit_ui(u)
		if uui != null and uui.has_method("set_intent_ult_warning"):
			uui.set_intent_ult_warning(intent != null and intent.will_trigger_ultimate())


func clear_enemy_intent_previews() -> void:
	for u: Unit in _orbs_by_unit.keys().duplicate():
		if u == null or u.is_ally:
			continue

		var orb := _get_valid_orb(u)
		if orb != null:
			orb.set_preview_gain(0)

		var uui := _get_valid_unit_ui(u)
		if uui != null and uui.has_method("set_intent_ult_warning"):
			uui.set_intent_ult_warning(false)


## The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield
## - and the result cutscene - alone on screen. The caller awaits this, so the stage is clear first.
func retreat_for_result() -> void:
	if pile_viewer != null:
		pile_viewer.close_if_open()
	if inventory_panel != null:
		inventory_panel.close_if_open()
	if _enemy_rail == null and _ally_rail == null:
		return
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	for rail: VBoxContainer in [_enemy_rail, _ally_rail]:
		if rail != null:
			tween.tween_property(rail, "modulate:a", 0.0, AccessibilityProfile.motion_duration(RAIL_RETREAT_TIME)) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished


## Exposes the shared skill callout, so tooling (the snapshot runner) can render a populated one.
func get_skill_tooltip() -> SkillTooltipPopup:
	return _tooltip


## Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
func get_keyword_stack() -> KeywordTooltipStack:
	return _keyword_stack


## The callout's own state: what is open, what is pinned, and where the pointer report left the words.
func get_inspection() -> TooltipInspectionState:
	return _inspection


## Repaints every widget this controller mounts from the accessibility profile, so a contrast
## or motion switch in the options window reaches the board behind it, not the next wave.
func refresh_accessibility() -> void:
	for uui: UnitUI in _units_to_ui.values():
		if _is_live_unit_ui(uui):
			uui.refresh_accessibility()
	for orb: MoxieOrbUI in _orbs_by_unit.values():
		if orb != null and is_instance_valid(orb):
			orb.refresh_accessibility()


## Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and
## returns true once it was shown. Tooling/test seam: the real path is a hover.
##
## The callout is pinned, because the route that calls this - a key press or a pad button -
## leaves the player with no pointer on the orb, and an unpinned panel would expire on the
## next frame. A second press unleashes the Ultimate, and Escape releases the pin.
func show_ally_ultimate_callout(index: int) -> bool:
	if index < 0 or index >= _current_ally_units.size():
		return false
	var unit: Unit = _current_ally_units[index]
	var orb: MoxieOrbUI = _get_valid_orb(unit)
	if orb == null:
		return false
	_on_orb_hover_started(orb, unit)
	if not _inspection.is_open():
		return false
	_pin_inspection()
	return true


#region Safe Instance Lookup & Auto Row Sync

func _is_live_unit_ui(raw: Variant) -> bool:
	if raw == null or not is_instance_valid(raw):
		return false
	if not (raw is UnitUI):
		return false
	var uui: UnitUI = raw
	if uui.is_queued_for_deletion():
		return false
	return uui.unit != null


func _get_valid_orb(u: Unit) -> MoxieOrbUI:
	if u == null or not _orbs_by_unit.has(u):
		return null
	var orb: MoxieOrbUI = _orbs_by_unit[u]
	if orb == null or not is_instance_valid(orb) or orb.is_queued_for_deletion():
		_orbs_by_unit.erase(u)
		return null
	return orb


func _get_valid_unit_ui(u: Unit) -> UnitUI:
	if u == null:
		return null
	if _units_to_ui.has(u):
		var cached_uui: UnitUI = _units_to_ui[u]
		if _is_live_unit_ui(cached_uui) and cached_uui.unit == u:
			return cached_uui
		_units_to_ui.erase(u)

	var row: Control = _allies_row if u.is_ally else _enemies_row
	if row != null and is_instance_valid(row):
		for child: Node in row.get_children():
			var found: UnitUI = child as UnitUI
			if found != null and _is_live_unit_ui(found) and found.unit == u:
				_bind_unit_ui(found)
				return found
	return null


func _same_units_and_valid_orbs(old_list: Array[Unit], new_list: Array[Unit]) -> bool:
	if old_list.size() != new_list.size() or old_list.is_empty():
		return false
	for i in range(old_list.size()):
		if old_list[i] != new_list[i]:
			return false
		if _get_valid_orb(new_list[i]) == null:
			return false
	return true


func _auto_bind_scene_rows() -> void:
	# Resolved from the scene root, never by walking up from here.
	var root: Node = scene_root if scene_root != null else owner
	if root == null:
		return
	if _allies_row == null:
		_allies_row = root.get_node_or_null("EntityOverlay/AlliesRow") as Control
		if _allies_row != null:
			_allies_row.child_entered_tree.connect(_on_row_children_changed)
			_allies_row.child_exiting_tree.connect(_on_row_children_changed)
	if _enemies_row == null:
		_enemies_row = root.get_node_or_null("EntityOverlay/EnemiesRow") as Control
		if _enemies_row != null:
			_enemies_row.child_entered_tree.connect(_on_row_children_changed)
			_enemies_row.child_exiting_tree.connect(_on_row_children_changed)
	_queue_auto_sync()


func _on_row_children_changed(_node: Node) -> void:
	_queue_auto_sync()


func _on_wave_or_turn_changed(_idx: int) -> void:
	_dismiss_inspection()
	_queue_auto_sync()


func _queue_auto_sync() -> void:
	if _auto_sync_queued:
		return
	_auto_sync_queued = true
	call_deferred("_run_auto_sync")


func _run_auto_sync() -> void:
	_auto_sync_queued = false
	if _allies_row == null or _enemies_row == null:
		return
	var ally_uis: Array[UnitUI] = []
	for c in _allies_row.get_children():
		if _is_live_unit_ui(c):
			ally_uis.append(c as UnitUI)
	var enemy_uis: Array[UnitUI] = []
	for c in _enemies_row.get_children():
		if _is_live_unit_ui(c):
			enemy_uis.append(c as UnitUI)
	if not ally_uis.is_empty() or not enemy_uis.is_empty():
		rebuild_for_units(ally_uis, enemy_uis)


func _clear_container(box: Container) -> void:
	if box == null:
		return
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

#endregion


#region Internal Builders & Signal Handlers


func _build_rails() -> void:
	_rail_layer = CanvasLayer.new()
	_rail_layer.name = "MoxieRailsLayer"
	_rail_layer.layer = 3
	add_child(_rail_layer)

	var rail_w: float = MoxieOrbUI.MEDALLION_SIZE.x + 16.0
	var side_gap: float = 14.0

	_enemy_rail = VBoxContainer.new()
	_enemy_rail.name = "EnemyMoxieRail"
	_enemy_rail.anchor_top = 0.5
	_enemy_rail.anchor_bottom = 0.5
	_enemy_rail.offset_left = side_gap
	_enemy_rail.offset_right = side_gap + rail_w
	_enemy_rail.offset_top = -205.0
	_enemy_rail.offset_bottom = 135.0
	_enemy_rail.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_rail.add_theme_constant_override("separation", 8)
	_enemy_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail_layer.add_child(_enemy_rail)

	_ally_rail = VBoxContainer.new()
	_ally_rail.name = "AllyMoxieRail"
	_ally_rail.anchor_left = 1.0
	_ally_rail.anchor_right = 1.0
	_ally_rail.anchor_top = 0.5
	_ally_rail.anchor_bottom = 0.5
	_ally_rail.offset_left = -(side_gap + rail_w)
	_ally_rail.offset_right = -side_gap
	_ally_rail.offset_top = -205.0
	_ally_rail.offset_bottom = 135.0
	_ally_rail.alignment = BoxContainer.ALIGNMENT_CENTER
	_ally_rail.add_theme_constant_override("separation", 8)
	_ally_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail_layer.add_child(_ally_rail)


func _build_tooltip() -> void:
	_tooltip_layer = CanvasLayer.new()
	_tooltip_layer.name = "TooltipLayer"
	_tooltip_layer.layer = 10
	add_child(_tooltip_layer)

	_tooltip = SkillTooltipPopup.new()
	_tooltip.icon_catalog = icon_catalog
	_tooltip_layer.add_child(_tooltip)
	_tooltip.keyword_hover_started.connect(_on_keyword_hover_started.bind(0))
	_tooltip.keyword_hover_ended.connect(_on_keyword_hover_ended.bind(0))
	_tooltip.keyword_clicked.connect(_on_keyword_clicked.bind(0))

	_keyword_stack = KeywordTooltipStack.new()
	_keyword_stack.name = "KeywordTooltipStack"
	_keyword_stack.icon_catalog = tooltip_icon_catalog
	_tooltip_layer.add_child(_keyword_stack)
	_keyword_stack.keyword_hover_started.connect(_on_keyword_hover_started)
	_keyword_stack.keyword_hover_ended.connect(_on_keyword_hover_ended)
	_keyword_stack.keyword_clicked.connect(_on_keyword_clicked)


func _setup_top_bar_panels() -> void:
	var root: Node = scene_root if scene_root != null else owner
	if root == null:
		return
	pile_viewer.setup(root)
	inventory_panel.setup(root)


func _spawn_orb(parent: BoxContainer, unit: Unit, code: String, uui: UnitUI = null) -> MoxieOrbUI:
	var orb := MoxieOrbUI.new()
	parent.add_child(orb)
	orb.bind_unit(unit, code, _extract_unit_portrait(uui, unit))
	orb.orb_activated.connect(_on_orb_activated)
	orb.orb_hover_started.connect(_on_orb_hover_started)
	orb.orb_hover_ended.connect(_on_orb_hover_ended)
	return orb


func _extract_unit_portrait(uui: UnitUI, unit: Unit) -> Texture2D:
	if unit != null and unit.data != null:
		for prop: String in ["portrait", "avatar", "icon", "unit_portrait", "texture"]:
			var val: Variant = unit.data.get(prop)
			if val is Texture2D:
				var tex: Texture2D = val
				return tex


	if uui == null or not is_instance_valid(uui):
		return null
	for prop: String in ["portrait", "portrait_texture"]:
		var val: Variant = uui.get(prop)
		if val is Texture2D:
			var tex: Texture2D = val
			return tex

	return _find_character_texture_in_node(uui)


func _find_character_texture_in_node(root: Node) -> Texture2D:
	for child: Node in root.get_children():
		if _is_chrome_node(child):
			continue
		var own: Texture2D = _texture_of(child)
		if own != null:
			return own
		var nested: Texture2D = _find_character_texture_in_node(child)
		if nested != null:
			return nested
	return null


# Skipped by name because the row draws intent, shield and status art that would pass for a face.
func _is_chrome_node(node: Node) -> bool:
	var node_name: String = node.name.to_lower()
	return (
		node_name.contains("intent") or node_name.contains("shield")
		or node_name.contains("status") or node_name.contains("icon")
	)


func _texture_of(node: Node) -> Texture2D:
	if node is AnimatedSprite2D:
		return _animation_frame(node as AnimatedSprite2D)
	if node is Sprite2D:
		return _sprite_texture(node as Sprite2D)
	if node is TextureRect:
		return _rect_texture(node as TextureRect)
	return null


func _animation_frame(sprite: AnimatedSprite2D) -> Texture2D:
	if sprite.sprite_frames == null:
		return null
	var animation: StringName = sprite.animation
	if not sprite.sprite_frames.has_animation(animation):
		var names: PackedStringArray = sprite.sprite_frames.get_animation_names()
		if names.is_empty():
			return null
		animation = names[0]
	if not sprite.sprite_frames.has_animation(animation):
		return null
	if sprite.sprite_frames.get_frame_count(animation) <= 0:
		return null
	return sprite.sprite_frames.get_frame_texture(animation, 0)


# A sprite sheet becomes a one-frame atlas so the orb shows a face, not the whole strip.
func _sprite_texture(sprite: Sprite2D) -> Texture2D:
	if sprite.texture == null:
		return null
	if not (sprite.hframes > 1 or sprite.vframes > 1 or sprite.region_enabled):
		return sprite.texture
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = sprite.texture
	if sprite.region_enabled:
		atlas.region = sprite.region_rect
	else:
		var frame_width: float = sprite.texture.get_width() / float(maxi(1, sprite.hframes))
		var frame_height: float = sprite.texture.get_height() / float(maxi(1, sprite.vframes))
		atlas.region = Rect2(0.0, 0.0, frame_width, frame_height)
	return atlas


func _rect_texture(rect: TextureRect) -> Texture2D:
	if rect.texture == null or rect.size.x < 32.0 or rect.size.y < 32.0:
		return null
	return rect.texture


func _bind_unit_ui(uui: UnitUI) -> void:
	if not _is_live_unit_ui(uui):
		return
	_units_to_ui[uui.unit] = uui
	if uui.has_signal("card_hover_started") and not uui.card_hover_started.is_connected(_on_unit_card_hover_started):
		uui.card_hover_started.connect(_on_unit_card_hover_started)
	if uui.has_signal("card_hover_ended") and not uui.card_hover_ended.is_connected(_on_unit_card_hover_ended):
		uui.card_hover_ended.connect(_on_unit_card_hover_ended)
	if uui.has_signal("intent_hover_started") and not uui.intent_hover_started.is_connected(_on_unit_intent_hover_started):
		uui.intent_hover_started.connect(_on_unit_intent_hover_started)
	if uui.has_signal("intent_hover_ended") and not uui.intent_hover_ended.is_connected(_on_unit_intent_hover_ended):
		uui.intent_hover_ended.connect(_on_unit_intent_hover_ended)
	# The hand is the whole of what a pointer has to learn here: an ally carries no hover callout.
	if uui.unit.is_ally:
		uui.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _get_state() -> GameState:
	if game_manager != null and is_instance_valid(game_manager):
		var raw_state: Variant = game_manager.get("state")
		if raw_state is GameState:
			var gs: GameState = raw_state
			return gs
	return null


func _find_intent_for_enemy(enemy: Unit) -> EnemyIntent:
	if game_manager == null or not is_instance_valid(game_manager):
		return null
	var intents: Variant = game_manager.get("current_intents")
	if intents is Array:
		var intent_arr: Array = intents
		for it: Variant in intent_arr:
			if it is EnemyIntent:
				var ei: EnemyIntent = it
				if ei.enemy == enemy:
					return ei
	return null


func _on_unit_card_hover_started(unit: Unit, card: Card, anchor_rect: Rect2) -> void:
	var data := SkillPreviewFormatter.build_card_on_ally_data(
		unit, card, _get_state(), tooltip_icon_catalog
	)
	# Read-only: a drag holds the button down, so the pointer can never reach the panel.
	_begin_inspection(data, anchor_rect, true)

	var orb := _get_valid_orb(unit)
	if orb != null and card != null:
		orb.set_preview_gain(card.get_effective_value())


func _on_unit_card_hover_ended(unit: Unit) -> void:
	_inspection.set_anchor_hovered(false)
	var orb := _get_valid_orb(unit)
	if orb != null:
		orb.set_preview_gain(0)


# An ally's kit is only readable with a card held over it otherwise. The enemy side keeps its
# intent badge, whose hover already explains the slot a roll is about to fire.
func _open_ally_kit(uui: UnitUI) -> void:
	if not _is_live_unit_ui(uui) or not uui.unit.is_ally:
		return
	var orb: MoxieOrbUI = _get_valid_orb(uui.unit)
	var data := SkillPreviewFormatter.build_ally_skills_data(
		uui.unit, _get_state(), tooltip_icon_catalog, orb.badge_code if orb != null else ""
	)
	_begin_inspection(data, uui.get_global_rect(), false)
	_pin_inspection()


# True when a click landed on an ally and its kit is now the open panel.
func _open_ally_kit_at(point: Vector2) -> bool:
	if get_viewport().gui_is_dragging() or _target_prompt_pending():
		return false
	var uui: UnitUI = AllyKitHitTest.ally_under(_units_to_ui, point)
	var hovered: Control = get_viewport().gui_get_hovered_control()
	if not AllyKitHitTest.is_aimed_at(uui, hovered):
		return false
	_open_ally_kit(uui)
	return true


func _on_unit_intent_hover_started(unit: Unit, anchor_rect: Rect2) -> void:
	var intent := _find_intent_for_enemy(unit)
	if intent == null:
		return
	var data := SkillPreviewFormatter.build_enemy_intent_data(
		intent, _get_state(), tooltip_icon_catalog
	)
	_begin_inspection(data, anchor_rect, false)


func _on_unit_intent_hover_ended(_unit: Unit) -> void:
	_inspection.set_anchor_hovered(false)


func _on_orb_hover_started(orb: MoxieOrbUI, unit: Unit) -> void:
	if get_viewport().gui_is_dragging():
		return
	var intent := _find_intent_for_enemy(unit) if not unit.is_ally else null
	var data := SkillPreviewFormatter.build_orb_ultimate_data(
		unit, orb.badge_code, _get_state(), intent, tooltip_icon_catalog
	)
	_begin_inspection(data, orb.get_global_rect(), false)

	var uui := _get_valid_unit_ui(unit)
	if uui != null and not unit.is_dead and uui.has_method("set_orb_linked_highlight"):
		uui.set_orb_linked_highlight(true)


func _on_orb_hover_ended(_orb: MoxieOrbUI, unit: Unit) -> void:
	_inspection.set_anchor_hovered(false)
	var uui := _get_valid_unit_ui(unit)
	if uui != null and uui.has_method("set_orb_linked_highlight"):
		uui.set_orb_linked_highlight(false)


func _on_orb_activated(unit: Unit) -> void:
	_dismiss_inspection()
	if _player_input_enabled and unit != null and unit.can_cast_ultimate:
		ally_ultimate_requested.emit(unit)


func _on_ultimate_cast(caster: Unit, _skill_name: String) -> void:
	var orb := _get_valid_orb(caster)
	if orb != null:
		orb.play_cast_burst()


# Nothing on the rails is actionable any more, so the open tooltip goes with them.
func _on_game_over(_victory: bool) -> void:
	_dismiss_inspection()
	set_player_turn_interactive(false)
	for u: Unit in _orbs_by_unit.keys().duplicate():
		var orb := _get_valid_orb(u)
		if orb != null:
			orb.set_preview_gain(0)
		var uui := _get_valid_unit_ui(u)
		if uui != null and uui.has_method("set_orb_linked_highlight"):
			uui.set_orb_linked_highlight(false)


func _begin_inspection(data: Dictionary, anchor_rect: Rect2, is_drag: bool) -> void:
	if _tooltip == null:
		return
	if data.is_empty():
		_dismiss_inspection()
		return
	_inspection.open_preview(is_drag)
	if _finger_down and not is_drag:
		_inspection.begin_hold()
	_chain.clear()
	_anchor_rect = anchor_rect
	_tooltip.show_callout(data, anchor_rect)
	_tooltip.set_interactive(_inspection.wants_interaction())
	_keyword_stack.hide_keywords()
	_keyword_stack.set_interactive(false)


# A deeper term replaces whatever the chain had opened past its own depth.
func _open_keyword_card(id: String, depth: int) -> void:
	var card: Dictionary = KeywordGlossary.card_for(id, tooltip_icon_catalog, depth)
	if card.is_empty():
		return
	if _tooltip == null or not _tooltip.visible:
		return
	if _chain.size() > depth:
		_chain.resize(depth)
	_chain.append(card)
	_keyword_stack.set_interactive(_inspection.wants_interaction())
	_keyword_stack.show_keywords(
		_chain, _tooltip.get_callout_rect(), _tooltip.is_arrow_on_left()
	)


func _on_keyword_hover_started(keyword_id: String, depth: int) -> void:
	_inspection.inspect_keyword(keyword_id, depth)
	_open_keyword_card(keyword_id, depth)


func _on_keyword_hover_ended(_keyword_id: String, _depth: int) -> void:
	_inspection.release_keyword()


# A click reaches the same card without a hover, and pins it: a finger and a pad have no hover.
func _on_keyword_clicked(keyword_id: String, depth: int) -> void:
	_pin_inspection()
	_inspection.pin_keyword(keyword_id, depth)
	_open_keyword_card(keyword_id, depth)


func _dismiss_inspection() -> void:
	_inspection.dismiss()
	_chain.clear()
	_anchor_rect = Rect2()
	if _tooltip != null:
		_tooltip.hide_callout()
	if _keyword_stack != null:
		_keyword_stack.set_interactive(false)
		_keyword_stack.hide_keywords()


## Hides the open callout. Tooling and the keyboard routes call this rather than reaching
## into the popup, so the inspection state can never be left behind by a panel that closed
## without it.
func dismiss_tooltip() -> void:
	_dismiss_inspection()


## The live widget drawing `unit`, or null when the unit is off the board.
func unit_ui_for(unit: Unit) -> UnitUI:
	return _get_valid_unit_ui(unit)
#endregion
