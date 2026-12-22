class_name UnitInspectorPanel
extends Control
## The docked unit inspector: one panel for either row, one skill at a time.
##
## A click on any live ally or enemy opens it on the half away from that unit's row, so the
## board it describes is never covered: HP, Shield, Moxie and the status badges first, then
## three skill chips - Odd, Even, Ultimate - with exactly one skill's prose on screen. The
## merged or threshold rule sits under the base prose as its own muted block, so a beginner
## never reads two skills as one paragraph.
##
## Built in code like the pile viewer and the tester palette, so no `.tscn` is hand-edited.
## View-only: it reads the unit, the run and the rolled intents it is handed, and asks for
## nothing. The glossary cards belong to its owner, not to it: a click on a linked term is
## emitted upward with the detail rect the card has to dock beside.

#region Signals
## The panel closed itself (its close button or a click on the scrim).
signal closed()
## A linked term inside the open detail block was clicked; the rect is in canvas space.
signal keyword_clicked(keyword_id: String, detail_rect: Rect2)
#endregion

#region Constants
const SIDE_ALLIES: String = "allies"
const SIDE_ENEMIES: String = "enemies"
const SLOT_SKILL_1: String = "skill_1"
const SLOT_SKILL_2: String = "skill_2"
const SLOT_ULTIMATE: String = "ultimate"
const SLOTS: PackedStringArray = [SLOT_SKILL_1, SLOT_SKILL_2, SLOT_ULTIMATE]

const PANEL_WIDTH: float = 392.0
const PANEL_MAX_HEIGHT: float = 480.0
## Share of the screen height the panel may take at most, so the hand strip stays clear.
const PANEL_HEIGHT_RATIO: float = 0.66
const SCREEN_MARGIN: float = 12.0
const PADDING: int = 14
const ROW_SEPARATION: int = 8
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
## A light scrim: the hand behind it has to stay readable while a unit is inspected.
const SCRIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.18)
const FADE_TIME: float = 0.12
const SLOT_CHIP_MIN_HEIGHT: float = 30.0
const SLOT_CHIP_SEPARATION: int = 6
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)
const PILL_MIN_WIDTH: float = 34.0
const PILL_HEIGHT: float = 26.0
const STATUS_COLUMNS: int = 6
const DETAIL_MIN_HEIGHT: float = 120.0

## One flat chrome across the panels, lifted from the debug palette.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR
const ACCENT: Color = HudOptionsChrome.ACCENT
const BODY_COLOR: Color = Color(0.80, 0.85, 0.93)
const BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)
const CHIP_BG_ACTIVE: Color = HudOptionsChrome.SECTION_BG
const CHIP_BG_HOVER: Color = Color(0.12, 0.16, 0.22, 1.0)
const CHIP_BG_IDLE: Color = Color(0.0, 0.0, 0.0, 0.0)

const TITLE_FONT_SIZE: int = 14
const BODY_FONT_SIZE: int = 13
const MUTED_FONT_SIZE: int = 12
const CHIP_FONT_SIZE: int = 12

const KEY_TITLE: String = "ui.unit_inspector.title"
const SOURCE_TITLE: String = "UNIT"
const KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"
const SOURCE_ULTIMATE: String = "Ultimate"
const KEY_STAT_HP: String = "ui.unit_inspector.stat.hp"
const SOURCE_STAT_HP: String = "HP"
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
const KEY_SHIELD: String = "ui.keyword.shield.title"
const SOURCE_SHIELD: String = "Shield"
const KEY_MOXIE: String = "ui.keyword.moxie.title"
const SOURCE_MOXIE: String = "Moxie"
const KEY_NO_SKILL: String = "ui.skill.no_description"
const SOURCE_NO_SKILL: String = "No description."
#endregion

#region Public Variables
## The dimmed backdrop, exposed so a test can click the real thing to dismiss the panel.
var scrim: ColorRect
#endregion

#region Private Variables
var _panel: PanelContainer
var _title_label: Label
var _portrait: TextureRect
var _close_button: Button
var _tab_row: HBoxContainer
var _pill_row: HBoxContainer
var _readout_row: HBoxContainer
var _hp_label: Label
var _shield_label: Label
var _moxie_label: Label
var _status_grid: GridContainer
var _status_empty: Label
var _chip_row: HBoxContainer
var _detail_scroll: ScrollContainer
var _detail_body: RichTextLabel
var _unit_pills: Array[Button] = []
var _side_tabs_list: Array[Button] = []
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
var _detail_open: bool = true
var _docked_left: bool = true
var _fade_tween: Tween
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


## Opens on `target`, with its side, the default skill slot and a docked half.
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
	_detail_open = true
	_docked_left = target.is_ally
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
	if not visible:
		_allies = allies
		_enemies = enemies
		_portraits = portraits
		_state = state
		_intents = intents
		return
	_allies = allies
	_enemies = enemies
	_portraits = portraits
	_state = state
	_intents = intents
	var units: Array[Unit] = _units_on_side()
	if units.is_empty():
		units = _enemies if _side == SIDE_ALLIES else _allies
		if units.is_empty():
			close_panel()
			return
		_side = SIDE_ENEMIES if _side == SIDE_ALLIES else SIDE_ALLIES
	if not units.has(_selected):
		_selected = units[0]
		_docked_left = _selected.is_ally
		_slot = _default_slot(_selected)
		_detail_open = true
	_render_all()


## Hides the panel and tells its owner, so whatever opened it can catch up.
func close_panel() -> void:
	if not visible:
		return
	_kill_tween()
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
	return _detail_open and _detail_scroll != null and _detail_scroll.visible


## The open detail block in canvas space, so the owner can dock a card beside it.
func detail_rect() -> Rect2:
	if _detail_scroll != null and _detail_scroll.visible:
		return _detail_scroll.get_global_rect()
	if _panel != null:
		return _panel.get_global_rect()
	return Rect2()


## The three skill chips, in draw order.
func slot_chips() -> Array[Button]:
	return _slot_chips


## The unit pills of the row on screen, in draw order.
func unit_pills() -> Array[Button]:
	return _unit_pills


## The two side tabs, Allies first.
func side_tabs() -> Array[Button]:
	return _side_tabs_list


## Repaints the chrome and the prose from the accessibility profile.
func refresh_accessibility() -> void:
	if _panel == null:
		return
	_panel.add_theme_stylebox_override("panel", _panel_box())
	if _detail_body != null:
		_detail_body.add_theme_color_override(
			"default_color",
			BODY_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else BODY_COLOR
		)
	_style_tabs()
	_render_detail()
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
	_panel.add_theme_stylebox_override("panel", _panel_box())
	add_child(_panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	_panel.add_child(column)

	_build_header(column)
	_build_tabs(column)
	_build_pills(column)
	_build_readout(column)
	_build_status(column)
	_build_chips(column)
	_build_detail(column)


func _build_header(column: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Header"
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	column.add_child(row)

	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.custom_minimum_size = Vector2(32.0, 32.0)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait)

	_title_label = _make_label(TITLE_FONT_SIZE, TITLE_COLOR)
	_title_label.name = "Title"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_title_label)

	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "X"
	_close_button.tooltip_text = _copy(KEY_CLOSE, SOURCE_CLOSE)
	_close_button.focus_mode = Control.FOCUS_ALL
	_close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	_close_button.pressed.connect(close_panel)
	row.add_child(_close_button)


func _build_tabs(column: VBoxContainer) -> void:
	_tab_row = HBoxContainer.new()
	_tab_row.name = "SideTabs"
	_tab_row.add_theme_constant_override("separation", SLOT_CHIP_SEPARATION)
	column.add_child(_tab_row)
	_side_tabs_list = [_make_tab(SIDE_ALLIES, KEY_ALLIES, SOURCE_ALLIES), _make_tab(SIDE_ENEMIES, KEY_ENEMIES, SOURCE_ENEMIES)]
	for tab: Button in _side_tabs_list:
		_tab_row.add_child(tab)


func _make_tab(side: String, key: String, source: String) -> Button:
	var button: Button = Button.new()
	button.name = "Tab" + side.capitalize()
	button.text = _copy(key, source)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0.0, SLOT_CHIP_MIN_HEIGHT)
	button.add_theme_font_size_override("font_size", CHIP_FONT_SIZE)
	button.pressed.connect(_on_tab_pressed.bind(side))
	return button


func _build_pills(column: VBoxContainer) -> void:
	_pill_row = HBoxContainer.new()
	_pill_row.name = "UnitPills"
	_pill_row.add_theme_constant_override("separation", SLOT_CHIP_SEPARATION)
	column.add_child(_pill_row)


func _build_readout(column: VBoxContainer) -> void:
	_readout_row = HBoxContainer.new()
	_readout_row.name = "Readout"
	_readout_row.add_theme_constant_override("separation", ROW_SEPARATION * 2)
	column.add_child(_readout_row)
	_hp_label = _make_label(BODY_FONT_SIZE, READOUT_COLOR)
	_shield_label = _make_label(BODY_FONT_SIZE, READOUT_COLOR)
	_moxie_label = _make_label(BODY_FONT_SIZE, READOUT_COLOR)
	for label: Label in [_hp_label, _shield_label, _moxie_label]:
		_readout_row.add_child(label)


func _build_status(column: VBoxContainer) -> void:
	_status_grid = GridContainer.new()
	_status_grid.name = "StatusIconsGrid"
	_status_grid.columns = STATUS_COLUMNS
	_status_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(_status_grid)

	_status_empty = _make_label(MUTED_FONT_SIZE, SECTION_COLOR)
	_status_empty.name = "StatusEmpty"
	_status_empty.text = _copy(KEY_STATUS_NONE, SOURCE_STATUS_NONE)
	column.add_child(_status_empty)


func _build_chips(column: VBoxContainer) -> void:
	_chip_row = HBoxContainer.new()
	_chip_row.name = "SkillChips"
	_chip_row.add_theme_constant_override("separation", SLOT_CHIP_SEPARATION)
	column.add_child(_chip_row)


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
	_render_header()
	_render_tabs()
	_render_pills()
	_render_readout()
	_render_statuses()
	_render_chips()
	_render_detail()


func _render_header() -> void:
	if _title_label == null:
		return
	var name_line: String = _name_of(_selected)
	var title: String = _copy(KEY_TITLE, SOURCE_TITLE)
	_title_label.text = title if name_line.is_empty() else "%s • %s" % [title, name_line]
	if _portrait != null:
		_portrait.texture = _portrait_for(_selected)


func _portrait_for(unit: Unit) -> Texture2D:
	var raw: Variant = _portraits.get(unit)
	if raw is Texture2D:
		var texture: Texture2D = raw
		return texture
	if unit != null and unit.data != null and unit.data.portrait != null:
		return unit.data.portrait
	return UnitUI.PLACEHOLDER_ICON


func _render_tabs() -> void:
	for i: int in _side_tabs_list.size():
		var tab: Button = _side_tabs_list[i]
		if tab == null or not is_instance_valid(tab):
			continue
		var side: String = SIDE_ALLIES if i == 0 else SIDE_ENEMIES
		tab.disabled = _living_units(side).is_empty()
	_style_tabs()


func _style_tabs() -> void:
	for i: int in _side_tabs_list.size():
		var tab: Button = _side_tabs_list[i]
		if tab == null or not is_instance_valid(tab):
			continue
		var lit: bool = (i == 0) == (_side == SIDE_ALLIES)
		_style_chip(tab, lit)


func _render_pills() -> void:
	if _pill_row == null:
		return
	for child: Node in _pill_row.get_children():
		_pill_row.remove_child(child)
		child.queue_free()
	_unit_pills = []
	var units: Array[Unit] = _units_on_side()
	var prefix: String = "A" if _side == SIDE_ALLIES else "E"
	for index: int in units.size():
		var unit: Unit = units[index]
		var pill: Button = Button.new()
		pill.name = "Pill%d" % (index + 1)
		pill.text = "%s%d" % [prefix, index + 1]
		pill.tooltip_text = _name_of(unit)
		pill.focus_mode = Control.FOCUS_ALL
		pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pill.custom_minimum_size = Vector2(PILL_MIN_WIDTH, PILL_HEIGHT)
		pill.add_theme_font_size_override("font_size", CHIP_FONT_SIZE)
		pill.pressed.connect(_on_pill_pressed.bind(unit))
		_pill_row.add_child(pill)
		_unit_pills.append(pill)
		_style_chip(pill, unit == _selected)


func _render_readout() -> void:
	if _selected == null:
		return
	_hp_label.text = "%s %d/%d" % [
		_copy(KEY_STAT_HP, SOURCE_STAT_HP), _selected.current_hp, _selected.max_hp
	]
	_shield_label.text = "%s %d" % [_copy(KEY_SHIELD, SOURCE_SHIELD), _selected.shield]
	_moxie_label.text = "%s %d/%d" % [
		_copy(KEY_MOXIE, SOURCE_MOXIE), _selected.moxie, _selected.max_moxie
	]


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
		_style_chip(chip, _detail_open and slot == _slot)


func _render_detail() -> void:
	if _detail_body == null:
		return
	_detail_scroll.visible = _detail_open and not _kit.is_empty()
	if not _detail_open or _kit.is_empty():
		_detail_body.text = ""
		return
	if _entry_for_slot(_slot).is_empty():
		_slot = _default_slot(_selected)
	var entry: Dictionary = _entry_for_slot(_slot)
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
	if not unit.is_ally:
		var intent: EnemyIntent = _intent_for(unit)
		if intent != null:
			if intent.will_trigger_ultimate() and unit.data.ultimate != null:
				return SLOT_ULTIMATE
			if intent.skill != null and intent.skill == unit.data.skill_2:
				return SLOT_SKILL_2
	if unit.data.skill_1 != null:
		return SLOT_SKILL_1
	if unit.data.skill_2 != null:
		return SLOT_SKILL_2
	if unit.data.ultimate != null:
		return SLOT_ULTIMATE
	return SLOT_SKILL_1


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


func _chip_box(lit: bool, hovered: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CHIP_BG_IDLE
	if lit:
		box.bg_color = CHIP_BG_ACTIVE
	elif hovered:
		box.bg_color = CHIP_BG_HOVER
	box.border_color = ACCENT if lit else CHIP_BG_IDLE
	box.border_width_bottom = BORDER_WIDTH if lit else 0
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	return box


func _style_chip(button: Button, lit: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.add_theme_color_override("font_color", TITLE_COLOR if lit else SECTION_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE if lit else TITLE_COLOR)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", SECTION_COLOR)
	button.add_theme_stylebox_override("normal", _chip_box(lit, false))
	button.add_theme_stylebox_override("hover", _chip_box(lit, true))
	button.add_theme_stylebox_override("pressed", _chip_box(lit, true))
	button.add_theme_stylebox_override("focus", _chip_box(lit, true))


func _fit_to_viewport() -> void:
	if _panel == null:
		return
	var area: Vector2 = get_viewport_rect().size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	var width: float = minf(PANEL_WIDTH, maxf(0.0, area.x - SCREEN_MARGIN * 2.0))
	var height: float = minf(PANEL_MAX_HEIGHT, maxf(0.0, area.y * PANEL_HEIGHT_RATIO))
	_panel.custom_minimum_size = Vector2(width, height)
	_panel.size = Vector2(width, height)
	var x: float = SCREEN_MARGIN if _docked_left else area.x - width - SCREEN_MARGIN
	_panel.position = Vector2(x, SCREEN_MARGIN)


func _animate_in() -> void:
	_kill_tween()
	modulate.a = 1.0
	if AccessibilityProfile.reduced_motion:
		return
	modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		self, "modulate:a", 1.0, AccessibilityProfile.motion_duration(FADE_TIME)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _kill_tween() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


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


static func _make_label(font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _panel_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(PADDING)
	box.content_margin_right = float(PADDING)
	box.content_margin_top = float(PADDING)
	box.content_margin_bottom = float(PADDING)
	return box
#endregion


#region Signal Handlers
func _on_scrim_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		close_panel()


func _on_tab_pressed(side: String) -> void:
	if side == _side:
		return
	var previous: String = _side
	_side = side
	var units: Array[Unit] = _units_on_side()
	if units.is_empty():
		_side = previous
		return
	_selected = units[0]
	_docked_left = _selected.is_ally
	_slot = _default_slot(_selected)
	_detail_open = true
	_render_all()
	_fit_to_viewport()


func _on_pill_pressed(unit: Unit) -> void:
	if unit == null or unit == _selected:
		return
	_selected = unit
	_slot = _default_slot(unit)
	_detail_open = true
	_render_all()


func _on_chip_pressed(slot: String) -> void:
	if slot == _slot and _detail_open:
		_detail_open = false
	else:
		_slot = slot
		_detail_open = true
	_render_chips()
	_render_detail()
	_fit_to_viewport()


func _on_detail_meta_clicked(meta: Variant) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_clicked.emit(id, detail_rect())
#endregion

