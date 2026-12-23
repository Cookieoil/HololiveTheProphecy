class_name UnitInspectorPanel
extends Control
## The docked unit frame: one panel, one fixed anchor, every skill of the kit on screen.
##
## A frame rather than a page. The portrait, the HP bar, the shield pill and the Moxie pips
## share one header block, and the skills are inset cards read in a single pass - the one a
## rolled intent names this turn carries the amber rule. Nothing hides behind a tab, so a unit
## costs one click and the frame never opens onto empty space.
##
## The anchor never moves: the frame always docks on the right edge, between the top bar and
## the hand strip, so the eye finds the same pixels whatever it inspects. Ally and enemy are
## told apart by ink - emerald and green health against coral and red - never by position.
##
## Built in code like the pile viewer, so no `.tscn` is hand-edited, and view-only: it reads a
## unit, the run and the rolled intents it is handed, and asks for nothing.

#region Signals
## The frame closed itself (its close button).
signal closed()
## A linked term inside a skill card was clicked; the rect is in canvas space.
signal keyword_clicked(keyword_id: String, detail_rect: Rect2)
## The inspected unit changed, so a card docked beside the frame is stale.
signal selection_changed()
#endregion

#region Constants
const SLOT_SKILL_1: String = "skill_1"
const SLOT_SKILL_2: String = "skill_2"
const SLOT_ULTIMATE: String = "ultimate"

const PANEL_WIDTH: float = 392.0
const PANEL_MAX_HEIGHT: float = 480.0
const PANEL_MIN_HEIGHT: float = 240.0
## The top bar is 64 px tall (BattleScene.tscn), plus the same 12 px the frame keeps off an edge.
const TOP_BAR_CLEARANCE: float = 76.0
## The hand strip is 195 px tall, plus the 12 px screen margin under it.
const HAND_BAR_CLEARANCE: float = 207.0
const SCREEN_MARGIN: float = 12.0
## The panel's own border and padding, added on top of the blocks it carries.
const FRAME_INSET: float = float(UnitInspectorChrome.PADDING) * 2.0 \
	+ float(UnitInspectorChrome.BORDER_WIDTH) * 2.0
## The Moxie orb rail sits on the screen edge and its ally orbs are clickable (the free
## Ultimate), so the frame stops short of it: inspecting a unit never disables casting one.
const RAIL_CLEARANCE: float = 88.0
const ROW_SEPARATION: int = 8
const SECTION_SEPARATION: int = 10
const FADE_TIME: float = 0.12

const PORTRAIT_SIZE: float = 44.0
const FACTION_RULE_WIDTH: float = 4.0
const STATUS_ICON_SIZE: float = 16.0
const TITLE_FONT_SIZE: int = 15
const BODY_FONT_SIZE: int = 13
const MUTED_FONT_SIZE: int = 12

const BODY_COLOR: Color = Color(0.80, 0.85, 0.93)
const BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)

const KEY_TITLE: String = "ui.unit_inspector.title"
const SOURCE_TITLE: String = "UNIT"
const KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"
const SOURCE_ULTIMATE: String = "Ultimate"
const KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"
const SOURCE_BONUS_THRESHOLD: String = "Roll %d+"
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


#region Private Variables
var _panel: PanelContainer
var _column: VBoxContainer
var _faction_rule: ColorRect
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _name_label: Label
var _side_label: Label
var _close_button: Button
var _vitals: UnitInspectorVitals
var _statuses_row: HFlowContainer
var _skills_box: VBoxContainer

var _card_catalog: CardIconCatalog
var _status_catalog: StatusIconCatalog
var _tooltip_catalog: TooltipIconCatalog

var _allies: Array[Unit] = []
var _enemies: Array[Unit] = []
var _portraits: Dictionary[Unit, Texture2D] = {}
var _state: GameState
var _intents: Array[EnemyIntent] = []
var _kit: Array[Dictionary] = []
var _slot_bodies: Dictionary[String, String] = {}
var _slot_bonuses: Dictionary[String, String] = {}
var _card_texts: Array[RichTextLabel] = []

var _selected: Unit
var _fade_tween: Tween
var _fitting: bool = false
#endregion


#region Lifecycle Methods
func _init() -> void:
	name = "UnitInspectorPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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


## Opens on `target` at the one anchor the frame ever uses.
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
	var switching: bool = visible and _selected != null and _selected != target
	_allies = allies
	_enemies = enemies
	_portraits = portraits
	_state = state
	_intents = intents
	_selected = target
	_render_all()
	_fit_to_viewport()
	if not visible:
		visible = true
		_animate_in()
	if switching:
		selection_changed.emit()


## Redraws every block from the latest board. A unit that died closes the frame rather than
## switching itself to a neighbour, so the board's own highlight is never left on a corpse.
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
	if _selected == null or _selected.is_dead:
		close_panel()
		return
	_render_all()
	_fit_to_viewport()


## Hides the frame and tells its owner, so whatever opened it can catch up.
func close_panel() -> void:
	if not visible:
		return
	_kill_fade_tween()
	visible = false
	closed.emit()


## True while the frame is on screen.
func is_open() -> bool:
	return visible


## The frame is anchored right and never moves, so a docked card always opens on its left.
func docked_right() -> bool:
	return true


## The unit whose readouts and kit are on screen.
func selected_unit() -> Unit:
	return _selected


## The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
func intent_slot() -> String:
	return _intent_slot(_selected)


## The frame's own rect in canvas space: the one region a click belongs to the frame.
func frame_rect() -> Rect2:
	return Rect2() if _panel == null else _panel.get_global_rect()


## The frame widened to its own edge, so a card docked beside it clears the border.
func panel_edge_rect() -> Rect2:
	if _panel == null:
		return Rect2()
	var frame: Rect2 = _panel.get_global_rect()
	var detail: Rect2 = _skills_box.get_global_rect()
	return Rect2(frame.position.x, detail.position.y, frame.size.x, detail.size.y)


## The skill slots the frame is showing, in the shipped kit order.
func rendered_slots() -> PackedStringArray:
	return PackedStringArray(_slot_bodies.keys())


## The prose one rendered card carries, so a proof can read what a player reads.
func skill_body(slot: String) -> String:
	return str(_slot_bodies.get(slot, ""))


## The bonus line one rendered card carries, already stripped of its own label.
func skill_bonus(slot: String) -> String:
	return str(_slot_bonuses.get(slot, ""))


## True while the shield pill is on screen, which is only worth a pill above zero.
func shield_visible() -> bool:
	return _vitals != null and _vitals.shield_chip.visible


## True while the frame is listing at least one status.
func statuses_visible() -> bool:
	return _statuses_row != null and _statuses_row.visible


## Repaints the chrome and the prose from the accessibility profile.
func refresh_accessibility() -> void:
	if _panel == null:
		return
	_render_header()
	for body: RichTextLabel in _detail_labels():
		body.add_theme_color_override(
			"default_color",
			BODY_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else BODY_COLOR
		)
#endregion


#region Private Methods
func _build_layout() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UnitInspectorChrome.panel_box(true))
	add_child(_panel)

	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.add_theme_constant_override("separation", SECTION_SEPARATION)
	_panel.add_child(_column)

	_build_header()
	_build_statuses()
	_build_skills()


func _build_header() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Header"
	row.add_theme_constant_override("separation", 10)
	_column.add_child(row)

	_faction_rule = ColorRect.new()
	_faction_rule.name = "FactionRule"
	_faction_rule.color = UnitInspectorChrome.ALLY_INK
	_faction_rule.custom_minimum_size = Vector2(FACTION_RULE_WIDTH, 0.0)
	_faction_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_faction_rule)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.name = "PortraitFrame"
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_portrait_frame.add_theme_stylebox_override("panel", UnitInspectorChrome.portrait_box(true))
	row.add_child(_portrait_frame)

	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)

	var titles: VBoxContainer = VBoxContainer.new()
	titles.name = "Titles"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_theme_constant_override("separation", 4)
	row.add_child(titles)

	_name_label = UnitInspectorChrome.label(TITLE_FONT_SIZE, UnitInspectorChrome.TITLE_COLOR)
	_name_label.name = "UnitName"
	titles.add_child(_name_label)

	_side_label = UnitInspectorChrome.label(MUTED_FONT_SIZE, UnitInspectorChrome.ALLY_INK)
	_side_label.name = "UnitSide"
	titles.add_child(_side_label)

	_vitals = UnitInspectorVitals.new()
	titles.add_child(_vitals)

	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "X"
	_close_button.tooltip_text = "%s\n%s" % [
		_copy(KEY_CLOSE, SOURCE_CLOSE),
		_copy("ui.unit_inspector.close_body", "Close this unit's frame."),
	]
	_close_button.focus_mode = Control.FOCUS_ALL
	_close_button.pressed.connect(close_panel)
	UnitInspectorChrome.style_close_button(_close_button)
	row.add_child(_close_button)


func _build_statuses() -> void:
	_statuses_row = HFlowContainer.new()
	_statuses_row.name = "StatusChips"
	_statuses_row.add_theme_constant_override("h_separation", 6)
	_statuses_row.add_theme_constant_override("v_separation", 4)
	_statuses_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_statuses_row.visible = false
	_column.add_child(_statuses_row)


func _build_skills() -> void:
	_skills_box = VBoxContainer.new()
	_skills_box.name = "Skills"
	_skills_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_skills_box.add_theme_constant_override("separation", 5)
	_skills_box.minimum_size_changed.connect(_fit_to_viewport)
	_column.add_child(_skills_box)


func _render_all() -> void:
	_kit = SkillPreviewFormatter.build_unit_kit(_selected, _state, _tooltip_catalog)
	_render_header()
	_vitals.show_unit(_selected)
	_render_statuses()
	_render_skills()


func _render_header() -> void:
	var ally: bool = _selected == null or _selected.is_ally
	var ink: Color = UnitInspectorChrome.faction_ink(ally)
	_panel.add_theme_stylebox_override("panel", UnitInspectorChrome.panel_box(ally))
	_portrait_frame.add_theme_stylebox_override("panel", UnitInspectorChrome.portrait_box(ally))
	_faction_rule.color = ink
	_side_label.add_theme_color_override("font_color", ink)
	_side_label.text = _copy(KEY_ALLIES, SOURCE_ALLIES) if ally else _copy(KEY_ENEMIES, SOURCE_ENEMIES)
	var name_line: String = _name_of(_selected)
	_name_label.text = name_line if not name_line.is_empty() else _copy(KEY_TITLE, SOURCE_TITLE)
	_portrait.texture = UnitInspectorChrome.portrait_of(_selected, _portraits)


func _render_statuses() -> void:
	for child: Node in _statuses_row.get_children():
		_statuses_row.remove_child(child)
		child.queue_free()
	if _selected == null or _status_catalog == null:
		_statuses_row.visible = false
		return
	var statuses: Array[Dictionary] = _status_catalog.extract_unit_statuses(_selected)
	_statuses_row.visible = not statuses.is_empty()
	for entry: Dictionary in statuses:
		_statuses_row.add_child(_make_status_chip(entry))


func _make_status_chip(entry: Dictionary) -> Control:
	var id: String = str(entry.get("id", ""))
	var count: int = _to_int(entry.get("count", 1))
	var raw_debuff: Variant = entry.get("is_debuff", false)
	var debuff: bool = raw_debuff == true
	var ink: Color = UnitInspectorChrome.ENEMY_INK if debuff else UnitInspectorChrome.SHIELD_INK
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "Status" + id.capitalize()
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	chip.tooltip_text = UnitStatusStrip.tooltip_for(id, count)
	chip.add_theme_stylebox_override("panel", UnitInspectorChrome.chip_box(ink))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	chip.add_child(row)

	var icon: TextureRect = TextureRect.new()
	var raw_icon: Variant = entry.get("icon")
	icon.texture = raw_icon if raw_icon is Texture2D else UnitUI.PLACEHOLDER_ICON
	icon.custom_minimum_size = Vector2(STATUS_ICON_SIZE, STATUS_ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var caption: String = _status_title(id)
	if count > 1:
		caption = "%s %s" % [caption, UnitStatusStrip.count_text(id, count)]
	var text: Label = UnitInspectorChrome.label(MUTED_FONT_SIZE, ink)
	text.text = caption
	row.add_child(text)
	return chip


func _render_skills() -> void:
	for child: Node in _skills_box.get_children():
		_skills_box.remove_child(child)
		child.queue_free()
	_slot_bodies = {}
	_slot_bonuses = {}
	_card_texts = []
	var ally: bool = _selected != null and _selected.is_ally
	var intended: String = _intent_slot(_selected)
	for entry: Dictionary in _kit:
		var slot: String = str(entry.get("slot", ""))
		if slot.is_empty():
			continue
		_skills_box.add_child(_make_skill_card(entry, slot, ally, slot == intended))



func _make_skill_card(
	entry: Dictionary, slot: String, ally: bool, intended: bool
) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "Card" + slot.capitalize()
	card.add_theme_stylebox_override("panel", UnitInspectorChrome.card_box(ally, intended))
	var outer: HBoxContainer = HBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	card.add_child(outer)
	outer.add_child(UnitInspectorChrome.card_rule(ally, intended))
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(column)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	column.add_child(title_row)

	var title: Label = UnitInspectorChrome.label(
		MUTED_FONT_SIZE, UnitInspectorChrome.faction_ink(ally)
	)
	title.name = "Title"
	title.text = _skill_header(slot)
	title_row.add_child(title)

	if intended:
		var tag: Label = UnitInspectorChrome.label(
			MUTED_FONT_SIZE, UnitInspectorChrome.THIS_TURN_INK
		)
		tag.name = "ThisTurn"
		tag.text = _copy(KEY_THIS_TURN, SOURCE_THIS_TURN)
		title_row.add_child(tag)

	var subtitle: String = _card_subtitle(intended)
	if not subtitle.is_empty():
		var sub_row: HBoxContainer = HBoxContainer.new()
		column.add_child(sub_row)
		var sub: Label = UnitInspectorChrome.label(
			MUTED_FONT_SIZE, UnitInspectorChrome.THIS_TURN_INK
		)
		sub.name = "Subtitle"
		sub.text = subtitle
		sub_row.add_child(sub)

	var text_width: float = maxf(120.0, _panel.size.x if _panel.size.x > 0.0 else PANEL_WIDTH) \
		- float(UnitInspectorChrome.PADDING) * 2.0 - 19.0
	var body: RichTextLabel = _make_body(BODY_FONT_SIZE)
	body.name = "Body"
	body.custom_minimum_size = Vector2(text_width, 0.0)
	body.text = _card_body(entry, intended)
	column.add_child(body)

	var bonus: String = _card_bonus(entry, intended)
	if not bonus.is_empty():
		var bonus_text: RichTextLabel = _make_body(MUTED_FONT_SIZE)
		bonus_text.name = "Bonus"
		bonus_text.custom_minimum_size = Vector2(text_width, 0.0)
		bonus_text.text = bonus
		bonus_text.add_theme_color_override("default_color", UnitInspectorChrome.MUTED_COLOR)
		column.add_child(bonus_text)
		_card_texts.append(bonus_text)
		_slot_bonuses[slot] = _plain(bonus_text.text)

	_card_texts.append(body)
	_slot_bodies[slot] = _plain(body.text)
	return card


func _make_body(font_size: int) -> RichTextLabel:
	var body: RichTextLabel = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	body.add_theme_font_size_override("normal_font_size", font_size)
	body.add_theme_font_size_override("bold_font_size", font_size)
	body.add_theme_color_override("default_color", _body_color())
	body.meta_clicked.connect(_on_detail_meta_clicked)
	return body


func _card_body(entry: Dictionary, intended: bool) -> String:
	if intended:
		var resolved: String = _intended_body().get_slice("\n\n", 0)
		if not resolved.is_empty():
			return _linked(resolved)
	var base_body: String = str(entry.get("base_body", "")).strip_edges()
	if base_body.is_empty():
		return _linked(_copy(KEY_NO_SKILL, SOURCE_NO_SKILL))
	return _linked(base_body)


func _intended_body() -> String:
	var data: Dictionary = SkillPreviewFormatter.build_enemy_intent_data(
		_intent_for(_selected), _state, _tooltip_catalog
	)
	return str(data.get("body", ""))


func _card_subtitle(intended: bool) -> String:
	if not intended:
		return ""
	var data: Dictionary = SkillPreviewFormatter.build_enemy_intent_data(
		_intent_for(_selected), _state, _tooltip_catalog
	)
	return str(data.get("subtitle", "")).strip_edges()


func _card_bonus(entry: Dictionary, intended: bool) -> String:
	if intended:
		var parts: PackedStringArray = _intended_body().split("\n\n", false)
		if parts.size() < 2:
			return ""
		return _bonus_line(entry, _plain(parts[1]))
	var bonus_body: String = str(entry.get("bonus_body", "")).strip_edges()
	if bonus_body.is_empty():
		return ""
	return _bonus_line(entry, _plain(bonus_body))


func _bonus_line(entry: Dictionary, bonus: String) -> String:
	if bonus.is_empty():
		return ""
	var stripped: String = _strip_prefix(bonus)
	if stripped == bonus:
		return "[b]%s[/b]" % _linked(bonus)
	return "[b][color=%s]%s[/color][/b]  ·  %s" % [
		_ink(UnitInspectorChrome.THIS_TURN_INK), _bonus_label(entry), _linked(stripped)
	]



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


func _skill_header(slot: String) -> String:
	if slot == SLOT_ULTIMATE:
		return _copy(KEY_ULTIMATE, SOURCE_ULTIMATE)
	if slot == SLOT_SKILL_2:
		return _copy(KEY_SKILL_HEADER, SOURCE_SKILL_HEADER) % [2, _copy(KEY_EVEN, SOURCE_EVEN)]
	return _copy(KEY_SKILL_HEADER, SOURCE_SKILL_HEADER) % [1, _copy(KEY_ODD, SOURCE_ODD)]


func _bonus_label(entry: Dictionary) -> String:
	if str(entry.get("bonus_kind", "")) == "threshold":
		var template: String = _copy(KEY_BONUS_THRESHOLD, SOURCE_BONUS_THRESHOLD)
		var threshold: int = _to_int(entry.get("bonus_threshold", 0))
		if template.contains("%d"):
			return template % threshold
		return "%s %d+" % [template, threshold]
	return _copy(KEY_MERGED, SOURCE_MERGED)


func _strip_prefix(text: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("^\\s*[^:\\n]{1,40}:\\s+")
	var hit: RegExMatch = rx.search(text)
	if hit == null:
		return text.strip_edges()
	return text.substr(hit.get_end()).strip_edges()


static func _status_title(id: String) -> String:
	var card: Dictionary = KeywordGlossary.card_for(id)
	var title: String = str(card.get("title", "")).strip_edges()
	return title if not title.is_empty() else id.capitalize()


func _name_of(unit: Unit) -> String:
	if unit == null or unit.data == null:
		return ""
	return unit.data.display_name.strip_edges()


# KIT PROSE: unwrap a bracketed computed phrase into number ink; a real bbcode tag or url stays.
static func _unbracketed(text: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("\\[([^\\[\\]=\\n]{2,60})\\]")
	var out: String = text
	for hit: RegExMatch in rx.search_all(text):
		var inner: String = hit.get_string(1).strip_edges()
		if inner.begins_with("/") or inner.contains("="):
			continue
		if inner in ["b", "i", "u", "color", "font_size", "url", "img"]:
			continue
		out = out.replace(
			hit.get_string(0), "[color=%s]%s[/color]" % [SkillPreviewFormatter.COL_NUM, inner]
		)
	return out


func _linked(text: String) -> String:
	if not _keywords_active():
		return _unbracketed(text)
	return KeywordGlossary.linkify(_unbracketed(text))


func _keywords_active() -> bool:
	return _state != null \
		and FeatureFlags.is_active(_state.flags, SkillPreviewFormatter.KEYWORD_FLAG)


func _body_color() -> Color:
	return BODY_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else BODY_COLOR


func _detail_labels() -> Array[RichTextLabel]:
	return _card_texts


static func _plain(bbcode: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("\\[/?(?:b|i|color|font_size)(?:=[^\\]]*)?\\]")
	return rx.sub(bbcode, "", true).strip_edges()


func _ink(color: Color) -> String:
	return color.to_html(false)


func _fit_to_viewport() -> void:
	if _fitting or _panel == null or _column == null:
		return
	var area: Vector2 = get_viewport_rect().size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	_fitting = true
	var width: float = minf(PANEL_WIDTH, maxf(0.0, area.x - SCREEN_MARGIN * 2.0))
	var available: float = maxf(0.0, area.y - TOP_BAR_CLEARANCE - HAND_BAR_CLEARANCE)
	var height: float = _desired_height(available)
	if absf(_panel.size.y - height) > 0.5 or absf(_panel.size.x - width) > 0.5:
		_panel.custom_minimum_size = Vector2(width, height)
		_panel.size = Vector2(width, height)
	var right_edge: float = area.x - SCREEN_MARGIN - RAIL_CLEARANCE
	_panel.position = Vector2(roundf(maxf(SCREEN_MARGIN, right_edge - width)), TOP_BAR_CLEARANCE)
	_fitting = false


# HEIGHT: measure laid-out card heights; a pre-width fit_content minimum reports one-char columns.
func _desired_height(available: float) -> float:
	var chrome: float = float(SECTION_SEPARATION) * float(maxi(0, _column.get_child_count() - 1))
	for child: Node in _column.get_children():
		var block: Control = child as Control
		if block == null or block == _skills_box or not block.is_visible_in_tree():
			continue
		chrome += block.size.y if block.size.y > 0.0 else block.get_combined_minimum_size().y
	var content: float = 0.0
	var cards: int = 0
	for child: Node in _skills_box.get_children():
		var card: Control = child as Control
		if card == null or not card.is_visible_in_tree():
			continue
		content += card.size.y if card.size.y > 0.0 else card.get_combined_minimum_size().y
		cards += 1
	if cards > 1:
		content += float(_skills_box.get_theme_constant("separation")) * float(cards - 1)
	return clampf(FRAME_INSET + chrome + content, PANEL_MIN_HEIGHT, minf(PANEL_MAX_HEIGHT, available))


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
func _on_detail_meta_clicked(meta: Variant) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_clicked.emit(id, panel_edge_rect())
#endregion

