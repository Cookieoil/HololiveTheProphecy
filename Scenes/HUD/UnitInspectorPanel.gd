class_name UnitInspectorPanel
extends Control
## The docked unit frame: one panel for either row, one skill at a time.
##
## A frame rather than a page. The portrait, the HP bar and the Moxie pips share one header
## block, the rest of the row is a strip of portrait tiles, and the three skill chips are tabs
## over a single block of prose - so the player reads a unit at a glance instead of working
## through a document.
##
## The panel docks on the side of the row it describes - allies right, enemies left - and stays
## put while the player moves inside that row, so the surface never jumps under the hand.
## Crossing rows slides it to the other edge; it never teleports. It is seated between the top
## bar and the hand strip, so neither is ever covered.
##
## Built in code like the pile viewer and the tester palette, so no `.tscn` is hand-edited.
## View-only: it reads the unit, the run and the rolled intents it is handed, and asks for
## nothing. The glossary cards belong to its owner, not to it: a click on a linked term is
## emitted upward with the rect the card has to dock beside.

#region Signals
## The panel closed itself (its close button or a click on the scrim).
signal closed()
## A linked term inside the open detail block was clicked; the rect is in canvas space.
signal keyword_clicked(keyword_id: String, detail_rect: Rect2)
## The inspected unit, its row or its open skill changed, so a docked card is stale.
signal selection_changed()
#endregion

#region Constants
const SIDE_ALLIES: String = "allies"
const SIDE_ENEMIES: String = "enemies"
const SLOT_SKILL_1: String = "skill_1"
const SLOT_SKILL_2: String = "skill_2"
const SLOT_ULTIMATE: String = "ultimate"

const PANEL_WIDTH: float = 392.0
const PANEL_MAX_HEIGHT: float = 480.0
const PANEL_MIN_HEIGHT: float = 300.0
## The top bar is 64 px tall (BattleScene.tscn), plus the same 12 px the frame keeps off an edge.
const TOP_BAR_CLEARANCE: float = 76.0
## The hand strip is 195 px tall, plus the 12 px screen margin under it.
const HAND_BAR_CLEARANCE: float = 207.0
const SCREEN_MARGIN: float = 12.0
const ROW_SEPARATION: int = 6
## A light scrim: the hand behind it has to stay readable while a unit is inspected.
const SCRIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.18)
const FADE_TIME: float = 0.12
const SLIDE_TIME: float = 0.16
const SLOT_CHIP_MIN_HEIGHT: float = 30.0
const SLOT_CHIP_SEPARATION: int = 6
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)
const PORTRAIT_SIZE: float = 44.0
const STATUS_COLUMNS: int = 6
const DETAIL_MIN_HEIGHT: float = 96.0

const TITLE_COLOR: Color = UnitInspectorChrome.TITLE_COLOR
const SECTION_COLOR: Color = UnitInspectorChrome.SECTION_COLOR
const ALLY_INK: Color = UnitInspectorChrome.ALLY_INK
const ENEMY_INK: Color = UnitInspectorChrome.ENEMY_INK
const THIS_TURN_INK: Color = UnitInspectorChrome.THIS_TURN_INK
const BODY_COLOR: Color = Color(0.80, 0.85, 0.93)
const BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)

const TITLE_FONT_SIZE: int = 14
const BODY_FONT_SIZE: int = 13
const MUTED_FONT_SIZE: int = 12
const CHIP_FONT_SIZE: int = 12

const KEY_TITLE: String = "ui.unit_inspector.title"
const SOURCE_TITLE: String = "UNIT"
const KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"
const SOURCE_ULTIMATE: String = "Ultimate"
const KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"
const SOURCE_BONUS_THRESHOLD: String = "Roll %d+"
const KEY_STATUS_NONE: String = "ui.unit_inspector.status.none"
const SOURCE_STATUS_NONE: String = "No statuses"
const KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"
const SOURCE_THIS_TURN: String = "This turn"
const KEY_ALLIES: String = "ui.inventory.scope.allies"
const SOURCE_ALLIES: String = "Allies"
const KEY_ENEMIES: String = "ui.inventory.scope.enemies"
const SOURCE_ENEMIES: String = "Enemies"
const KEY_CLOSE: String = "ui.inventory.close"
const SOURCE_CLOSE: String = "Close"
const KEY_SKILL_HEADER: String = "ui.skill.header"
const SOURCE_SKILL_HEADER: String = "Skill %d (%s)"
const KEY_ODD: String = "ui.skill.parity.odd"
const SOURCE_ODD: String = "Odd"
const KEY_EVEN: String = "ui.skill.parity.even"
const SOURCE_EVEN: String = "Even"
const KEY_MERGED: String = "ui.skill.merge.merged"
const SOURCE_MERGED: String = "Merged"
const KEY_NO_SKILL: String = "ui.skill.no_description"
const SOURCE_NO_SKILL: String = "No description."
#endregion


#region Public Variables
## The dimmed backdrop, exposed so a test can click the real thing to dismiss the panel.
var scrim: ColorRect
#endregion

#region Private Variables
var _panel: PanelContainer
var _portrait: TextureRect
var _name_label: Label
var _side_label: Label
var _close_button: Button
var _roster: UnitInspectorRoster
var _vitals: UnitInspectorVitals
var _status_grid: GridContainer
var _status_empty: Label
var _chip_row: HBoxContainer
var _intent_label: Label
var _detail_scroll: ScrollContainer
var _detail_body: RichTextLabel
var _slot_chips: Array[Button] = []

var _card_catalog: CardIconCatalog
var _status_catalog: StatusIconCatalog
var _tooltip_catalog: TooltipIconCatalog
var _status_strip: UnitStatusStrip = UnitStatusStrip.new()

var _allies: Array[Unit] = []
var _enemies: Array[Unit] = []
var _portraits: Dictionary[Unit, Texture2D] = {}
var _state: GameState
var _intents: Array[EnemyIntent] = []
var _kit: Array[Dictionary] = []

var _side: String = SIDE_ALLIES
var _selected: Unit
var _slot: String = SLOT_SKILL_1
var _dock_right: bool = true
var _fade_tween: Tween
var _slide_tween: Tween
#endregion


#region Lifecycle Methods
func _init() -> void:
	name = "UnitInspectorPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_layout()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_fit_to_viewport):
		viewport.size_changed.connect(_fit_to_viewport)
	_fit_to_viewport()
#endregion


#region Public Methods
## Hands the panel the three catalogs its badges and inline icons resolve through.
func set_catalogs(
	card_catalog: CardIconCatalog,
	status_catalog: StatusIconCatalog,
	tooltip_catalog: TooltipIconCatalog
) -> void:
	_card_catalog = card_catalog
	_status_catalog = status_catalog
	_tooltip_catalog = tooltip_catalog
	_status_strip.bind(_status_grid, UnitUI.PLACEHOLDER_ICON, status_catalog)


## Opens on `target`, on the side of `target`'s own row and at its default skill.
func open_for(
	target: Unit,
	allies: Array[Unit],
	enemies: Array[Unit],
	portraits: Dictionary[Unit, Texture2D],
	state: GameState,
	intents: Array[EnemyIntent]
) -> void:
	if target == null:
		return
	_allies = allies
	_enemies = enemies
	_portraits = portraits
	_state = state
	_intents = intents
	_side = SIDE_ALLIES if target.is_ally else SIDE_ENEMIES
	_selected = target
	_slot = _default_slot(target)
	_dock_right = target.is_ally
	_render_all()
	_fit_to_viewport()
	visible = true
	_animate_in()


## Redraws every row from the latest board without changing the side or the open skill.
func refresh(
	allies: Array[Unit],
	enemies: Array[Unit],
	portraits: Dictionary[Unit, Texture2D],
	state: GameState,
	intents: Array[EnemyIntent]
) -> void:
	_allies = allies
	_enemies = enemies
	_portraits = portraits
	_state = state
	_intents = intents
	if not visible:
		return
	var before: Unit = _selected
	var units: Array[Unit] = _units_on_side()
	if units.is_empty():
		units = _enemies if _side == SIDE_ALLIES else _allies
		if units.is_empty():
			close_panel()
			return
		_side = SIDE_ENEMIES if _side == SIDE_ALLIES else SIDE_ALLIES
	if not units.has(_selected):
		_selected = units[0]
		_slot = _default_slot(_selected)
		_dock_right = _selected.is_ally
	_render_all()
	_fit_to_viewport()
	if before != _selected:
		selection_changed.emit()


## Hides the panel and tells its owner, so whatever opened it can catch up.
func close_panel() -> void:
	if not visible:
		return
	_kill_tweens()
	visible = false
	_detail_body.text = ""
	closed.emit()


## True while the panel is on screen.
func is_open() -> bool:
	return visible


## The row the panel is reading: SIDE_ALLIES or SIDE_ENEMIES.
func current_side() -> String:
	return _side


## The unit whose readouts and kit are on screen.
func selected_unit() -> Unit:
	return _selected


## The skill slot on screen: SLOT_SKILL_1, SLOT_SKILL_2 or SLOT_ULTIMATE.
func selected_slot() -> String:
	return _slot


## True while the detail block under the chips is showing a skill's prose.
func detail_is_open() -> bool:
	return visible and _detail_scroll != null and _detail_scroll.visible


## True while the frame is docked against the right edge, which is the ally row's side.
func docked_right() -> bool:
	return _dock_right


## The open detail block in canvas space, so the owner can dock a card beside it.
func detail_rect() -> Rect2:
	if _detail_scroll != null and _detail_scroll.visible:
		return _detail_scroll.get_global_rect()
	if _panel != null:
		return _panel.get_global_rect()
	return Rect2()


## The open detail block widened to the frame's own edge, so a docked card clears the border.
func panel_edge_rect() -> Rect2:
	if _panel == null:
		return Rect2()
	var frame: Rect2 = _panel.get_global_rect()
	var detail: Rect2 = detail_rect()
	return Rect2(frame.position.x, detail.position.y, frame.size.x, detail.size.y)


## The slot the inspected enemy's rolled intent names this turn, or "" for an ally.
func intent_slot() -> String:
	return _intent_slot(_selected)


## The three skill chips, in draw order.
func slot_chips() -> Array[Button]:
	return _slot_chips


## The portrait tiles of the row on screen, in draw order.
func unit_pills() -> Array[Button]:
	return _roster.unit_tiles()


## The two side tabs, Allies first.
func side_tabs() -> Array[Button]:
	return _roster.side_tabs()


## Repaints the chrome and the prose from the accessibility profile.
func refresh_accessibility() -> void:
	if _panel == null:
		return
	_panel.add_theme_stylebox_override("panel", UnitInspectorChrome.panel_box())
	if _detail_body != null:
		_detail_body.add_theme_color_override(
			"default_color",
			BODY_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else BODY_COLOR
		)
	if visible:
		_render_all()
#endregion


#region Private Methods
func _build_layout() -> void:
	scrim = ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = SCRIM_COLOR
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.gui_input.connect(_on_scrim_gui_input)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UnitInspectorChrome.panel_box())
	add_child(_panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	_panel.add_child(column)

	_build_header(column)
	column.add_child(UnitInspectorChrome.divider())
	_build_roster(column)
	_build_vitals(column)
	_build_status(column)
	_build_chips(column)
	_build_detail(column)


func _build_header(column: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Header"
	row.add_theme_constant_override("separation", ROW_SEPARATION + 2)
	column.add_child(row)

	var frame: PanelContainer = PanelContainer.new()
	frame.name = "PortraitFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UnitInspectorChrome.portrait_box())
	row.add_child(frame)

	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_portrait)

	var titles: VBoxContainer = VBoxContainer.new()
	titles.name = "Titles"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	row.add_child(titles)

	_name_label = UnitInspectorChrome.label(TITLE_FONT_SIZE, TITLE_COLOR)
	_name_label.name = "UnitName"
	titles.add_child(_name_label)

	_side_label = UnitInspectorChrome.label(MUTED_FONT_SIZE, SECTION_COLOR)
	_side_label.name = "UnitSide"
	titles.add_child(_side_label)

	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "X"
	_close_button.tooltip_text = _copy(KEY_CLOSE, SOURCE_CLOSE)
	_close_button.focus_mode = Control.FOCUS_ALL
	_close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	_close_button.pressed.connect(close_panel)
	row.add_child(_close_button)


func _build_roster(column: VBoxContainer) -> void:
	_roster = UnitInspectorRoster.new()
	_roster.side_chosen.connect(_on_side_chosen)
	_roster.unit_chosen.connect(_on_unit_chosen)
	column.add_child(_roster)


func _build_vitals(column: VBoxContainer) -> void:
	_vitals = UnitInspectorVitals.new()
	column.add_child(_vitals)


func _build_status(column: VBoxContainer) -> void:
	_status_grid = GridContainer.new()
	_status_grid.name = "StatusIconsGrid"
	_status_grid.columns = STATUS_COLUMNS
	_status_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(_status_grid)

	_status_empty = UnitInspectorChrome.label(MUTED_FONT_SIZE, SECTION_COLOR)
	_status_empty.name = "StatusEmpty"
	_status_empty.text = _copy(KEY_STATUS_NONE, SOURCE_STATUS_NONE)
	column.add_child(_status_empty)


func _build_chips(column: VBoxContainer) -> void:
	_chip_row = HBoxContainer.new()
	_chip_row.name = "SkillChips"
	_chip_row.add_theme_constant_override("separation", SLOT_CHIP_SEPARATION)
	column.add_child(_chip_row)

	_intent_label = UnitInspectorChrome.label(MUTED_FONT_SIZE, THIS_TURN_INK)
	_intent_label.name = "IntentLabel"
	_intent_label.visible = false
	column.add_child(_intent_label)


func _build_detail(column: VBoxContainer) -> void:
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.name = "DetailScroll"
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.custom_minimum_size = Vector2(0.0, DETAIL_MIN_HEIGHT)
	column.add_child(_detail_scroll)

	_detail_body = RichTextLabel.new()
	_detail_body.name = "DetailBody"
	_detail_body.bbcode_enabled = true
	_detail_body.fit_content = true
	_detail_body.scroll_active = false
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_body.add_theme_font_size_override("normal_font_size", BODY_FONT_SIZE)
	_detail_body.add_theme_font_size_override("bold_font_size", BODY_FONT_SIZE)
	_detail_body.add_theme_color_override(
		"default_color",
		BODY_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else BODY_COLOR
	)
	_detail_body.meta_clicked.connect(_on_detail_meta_clicked)
	_detail_scroll.add_child(_detail_body)


func _render_all() -> void:
	_kit = SkillPreviewFormatter.build_unit_kit(_selected, _state, _tooltip_catalog)
	if _entry_for_slot(_slot).is_empty():
		_slot = _default_slot(_selected)
	_render_header()
	_roster.show_roster(_side, _allies, _enemies, _selected, _portraits)
	_vitals.show_unit(_selected)
	_render_statuses()
	_render_chips()
	_render_detail()


func _render_header() -> void:
	if _name_label == null:
		return
	var name_line: String = _name_of(_selected)
	_name_label.text = name_line if not name_line.is_empty() else _copy(KEY_TITLE, SOURCE_TITLE)
	_side_label.text = _copy(KEY_ALLIES, SOURCE_ALLIES) if _side == SIDE_ALLIES \
		else _copy(KEY_ENEMIES, SOURCE_ENEMIES)
	_side_label.add_theme_color_override(
		"font_color", ALLY_INK if _side == SIDE_ALLIES else ENEMY_INK
	)
	if _portrait != null:
		_portrait.texture = UnitInspectorChrome.portrait_of(_selected, _portraits)


func _render_statuses() -> void:
	if _status_strip == null or _status_grid == null:
		return
	_status_strip.reset()
	_status_strip.refresh(_selected)
	_status_empty.visible = _selected == null or _selected.statuses.is_empty()


func _render_chips() -> void:
	if _chip_row == null:
		return
	for child: Node in _chip_row.get_children():
		_chip_row.remove_child(child)
		child.queue_free()
	_slot_chips = []
	var intended: String = _intent_slot(_selected)
	for entry: Dictionary in _kit:
		var slot: String = str(entry.get("slot", ""))
		if slot.is_empty():
			continue
		var chip: Button = Button.new()
		chip.name = "Chip" + slot.capitalize()
		chip.text = _chip_label(slot)
		chip.focus_mode = Control.FOCUS_ALL
		chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		chip.custom_minimum_size = Vector2(0.0, SLOT_CHIP_MIN_HEIGHT)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_font_size_override("font_size", CHIP_FONT_SIZE)
		chip.pressed.connect(_on_chip_pressed.bind(slot))
		_chip_row.add_child(chip)
		_slot_chips.append(chip)
		UnitInspectorChrome.style_chip(chip, slot == _slot)
		if slot == intended:
			chip.add_theme_color_override("font_color", THIS_TURN_INK)
			chip.add_theme_color_override("font_hover_color", THIS_TURN_INK)
	_render_intent()


func _render_intent() -> void:
	if _intent_label == null:
		return
	var intended: String = _intent_slot(_selected)
	_intent_label.visible = not intended.is_empty()
	if intended.is_empty():
		return
	_intent_label.text = "%s: %s" % [_copy(KEY_THIS_TURN, SOURCE_THIS_TURN), _skill_header(intended)]


func _render_detail() -> void:
	if _detail_body == null:
		return
	var has_kit: bool = not _kit.is_empty()
	_detail_scroll.visible = has_kit
	if not has_kit:
		_detail_body.text = ""
		return
	var entry: Dictionary = _entry_for_slot(_slot)
	if entry.is_empty():
		_slot = _default_slot(_selected)
		entry = _entry_for_slot(_slot)
	if entry.is_empty():
		_detail_body.text = ""
		return
	var lines: PackedStringArray = PackedStringArray()
	lines.append("[b][color=%s]%s[/color][/b]" % [_ink(TITLE_COLOR), _skill_header(_slot)])
	var base_body: String = str(entry.get("base_body", "")).strip_edges()
	if base_body.is_empty():
		base_body = _copy(KEY_NO_SKILL, SOURCE_NO_SKILL)
	lines.append(base_body)
	var bonus_body: String = str(entry.get("bonus_body", "")).strip_edges()
	if not bonus_body.is_empty():
		lines.append("[color=%s][font_size=%d]%s[/font_size][/color]" % [
			SkillPreviewFormatter.COL_MUTED, MUTED_FONT_SIZE, _bonus_label(entry)
		])
		lines.append("[color=%s][font_size=%d]%s[/font_size][/color]" % [
			SkillPreviewFormatter.COL_MUTED, MUTED_FONT_SIZE, bonus_body
		])
	_detail_body.text = _linked("\n".join(lines))


func _units_on_side() -> Array[Unit]:
	return _living_units(_side)


func _living_units(side: String) -> Array[Unit]:
	var pool: Array[Unit] = _allies if side == SIDE_ALLIES else _enemies
	var units: Array[Unit] = []
	for unit: Unit in pool:
		if unit != null and not unit.is_dead:
			units.append(unit)
	return units


func _default_slot(unit: Unit) -> String:
	if unit == null or unit.data == null:
		return SLOT_SKILL_1
	var intended: String = _intent_slot(unit)
	if not intended.is_empty():
		return intended
	if unit.data.skill_1 != null:
		return SLOT_SKILL_1
	if unit.data.skill_2 != null:
		return SLOT_SKILL_2
	if unit.data.ultimate != null:
		return SLOT_ULTIMATE
	return SLOT_SKILL_1


func _intent_slot(unit: Unit) -> String:
	if unit == null or unit.data == null or unit.is_ally:
		return ""
	var intent: EnemyIntent = _intent_for(unit)
	if intent == null:
		return ""
	if intent.will_trigger_ultimate() and unit.data.ultimate != null:
		return SLOT_ULTIMATE
	if intent.skill == null:
		return ""
	if intent.skill == unit.data.skill_1 and unit.data.skill_1 != null:
		return SLOT_SKILL_1
	if intent.skill == unit.data.skill_2 and unit.data.skill_2 != null:
		return SLOT_SKILL_2
	return ""


func _intent_for(unit: Unit) -> EnemyIntent:
	for intent: EnemyIntent in _intents:
		if intent != null and intent.enemy == unit:
			return intent
	return null


func _entry_for_slot(slot: String) -> Dictionary:
	for entry: Dictionary in _kit:
		if str(entry.get("slot", "")) == slot:
			return entry
	return {}


func _skill_header(slot: String) -> String:
	if slot == SLOT_ULTIMATE:
		return _copy(KEY_ULTIMATE, SOURCE_ULTIMATE)
	if slot == SLOT_SKILL_2:
		return _copy(KEY_SKILL_HEADER, SOURCE_SKILL_HEADER) % [2, _copy(KEY_EVEN, SOURCE_EVEN)]
	return _copy(KEY_SKILL_HEADER, SOURCE_SKILL_HEADER) % [1, _copy(KEY_ODD, SOURCE_ODD)]


func _chip_label(slot: String) -> String:
	if slot == SLOT_ULTIMATE:
		return _copy(KEY_ULTIMATE, SOURCE_ULTIMATE)
	return _copy(KEY_EVEN, SOURCE_EVEN) if slot == SLOT_SKILL_2 else _copy(KEY_ODD, SOURCE_ODD)


func _bonus_label(entry: Dictionary) -> String:
	if str(entry.get("bonus_kind", "")) == "threshold":
		var template: String = _copy(KEY_BONUS_THRESHOLD, SOURCE_BONUS_THRESHOLD)
		var threshold: int = _to_int(entry.get("bonus_threshold", 0))
		if template.contains("%d"):
			return template % threshold
		return "%s %d+" % [template, threshold]
	return _copy(KEY_MERGED, SOURCE_MERGED)


func _name_of(unit: Unit) -> String:
	if unit == null or unit.data == null:
		return ""
	return unit.data.display_name.strip_edges()


func _linked(text: String) -> String:
	if not _keywords_active():
		return text
	return KeywordGlossary.linkify(text)


func _keywords_active() -> bool:
	return _state != null \
		and FeatureFlags.is_active(_state.flags, SkillPreviewFormatter.KEYWORD_FLAG)


func _ink(color: Color) -> String:
	return color.to_html(false)


func _fit_to_viewport(animate: bool = false) -> void:
	if _panel == null:
		return
	var area: Vector2 = get_viewport_rect().size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	var width: float = minf(PANEL_WIDTH, maxf(0.0, area.x - SCREEN_MARGIN * 2.0))
	var available: float = maxf(0.0, area.y - TOP_BAR_CLEARANCE - HAND_BAR_CLEARANCE)
	var height: float = minf(PANEL_MAX_HEIGHT, available)
	if height < PANEL_MIN_HEIGHT:
		height = maxf(120.0, minf(PANEL_MIN_HEIGHT, area.y - TOP_BAR_CLEARANCE - SCREEN_MARGIN))
	_panel.custom_minimum_size = Vector2(width, height)
	_panel.size = Vector2(width, height)
	_seat_x(area.x - width - SCREEN_MARGIN if _dock_right else SCREEN_MARGIN, animate)


func _seat_x(x: float, animate: bool) -> void:
	_panel.position.y = TOP_BAR_CLEARANCE
	var target: float = roundf(x)
	if not animate or AccessibilityProfile.reduced_motion:
		_kill_slide_tween()
		_panel.position.x = target
		return
	if is_equal_approx(_panel.position.x, target):
		return
	_kill_slide_tween()
	_slide_tween = create_tween()
	_slide_tween.tween_property(
		_panel, "position:x", target, AccessibilityProfile.motion_duration(SLIDE_TIME)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _animate_in() -> void:
	_kill_fade_tween()
	modulate.a = 1.0
	if AccessibilityProfile.reduced_motion:
		return
	modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		self, "modulate:a", 1.0, AccessibilityProfile.motion_duration(FADE_TIME)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _kill_fade_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func _kill_slide_tween() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = null


func _kill_tweens() -> void:
	_kill_fade_tween()
	_kill_slide_tween()


static func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)


static func _to_int(raw: Variant) -> int:
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0
#endregion


#region Signal Handlers
func _on_scrim_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		close_panel()


func _on_side_chosen(side: String) -> void:
	if side == _side:
		return
	var previous: String = _side
	_side = side
	var units: Array[Unit] = _units_on_side()
	if units.is_empty():
		_side = previous
		return
	_selected = units[0]
	_slot = _default_slot(_selected)
	_dock_right = _selected.is_ally
	_render_all()
	_fit_to_viewport(true)
	selection_changed.emit()


func _on_unit_chosen(unit: Unit) -> void:
	if unit == null or unit == _selected:
		return
	_selected = unit
	_slot = _default_slot(unit)
	_dock_right = unit.is_ally
	_render_all()
	_fit_to_viewport(true)
	selection_changed.emit()


func _on_chip_pressed(slot: String) -> void:
	if slot == _slot:
		return
	_slot = slot
	_render_chips()
	_render_detail()
	selection_changed.emit()


func _on_detail_meta_clicked(meta: Variant) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_clicked.emit(id, panel_edge_rect())
#endregion
