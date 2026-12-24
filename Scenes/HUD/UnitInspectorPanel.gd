class_name UnitInspectorPanel
extends Control
## The unit frame: one panel beside the unit it reads, every skill of the kit on screen.
##
## A frame rather than a page. The face, the HP rail, the Shield count and the Moxie rail share
## one header block, and the skills are rows read in a single pass - the one a rolled intent
## names this turn wears a warm wash. Nothing hides behind a tab, so a unit costs one click.
##
## The frame opens beside the unit it inspects and never over it: a right-hand squad row puts
## the frame on its left, a left-hand wave puts it on its right, and a beak points at the face
## it describes. It flips and clamps at the screen edges and clears the top bar, the hand strip
## and both Moxie rails, so inspecting a unit never disables casting an Ultimate.
##
## Built in code like the pile viewer, so no `.tscn` is hand-edited, and view-only: it reads a
## unit, the run, the rolled intents and the anchor rect it is handed, and asks for nothing.

#region Signals
## The frame closed itself (its close button).
signal closed()
## A linked term inside a skill card was clicked; the rect is in canvas space.
signal keyword_clicked(keyword_id: String, detail_rect: Rect2)
## The pointer landed on a linked term, so its card can be peeked without a click.
signal keyword_hover_started(keyword_id: String, detail_rect: Rect2)
## The pointer left that term.
signal keyword_hover_ended(keyword_id: String)
## The inspected unit changed, so a card docked beside the frame is stale.
signal selection_changed()
#endregion

#region Constants
const SLOT_SKILL_1: String = "skill_1"
const SLOT_SKILL_2: String = "skill_2"
const SLOT_ULTIMATE: String = "ultimate"

const PANEL_WIDTH: float = 368.0
const PANEL_MAX_HEIGHT: float = 480.0
const PANEL_MIN_HEIGHT: float = 96.0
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
## Space between the unit's face and the frame. Wider than the beak, so the beak still lands in
## the gap rather than on the unit it points at.
const ANCHOR_GAP: float = 16.0
const BEAK_WIDTH: float = 9.0
const BEAK_HALF_HEIGHT: float = 9.0
## The beak tip never reaches the frame's rounded corners.
const BEAK_CORNER_MARGIN: float = 16.0
const ROW_SEPARATION: int = 8
const SECTION_SEPARATION: int = 10
const FADE_TIME: float = 0.12

const PORTRAIT_SIZE: float = 56.0
const STATUS_ICON_SIZE: float = 16.0
const TITLE_FONT_SIZE: int = 16
const MUTED_FONT_SIZE: int = 12

const BODY_COLOR: Color = Color(0.86, 0.90, 0.97)
const BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)

const KEY_TITLE: String = "ui.unit_inspector.title"
const SOURCE_TITLE: String = "UNIT"
const KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"
const SOURCE_ULTIMATE: String = "Ultimate"
const KEY_SLOT_SKILL: String = "ui.unit_inspector.slot.skill"
const SOURCE_SLOT_SKILL: String = "Skill %d"
## The Ultimate's slot badge, the third pill in the same rhythm as the hand's ODD and EVEN.
const KEY_ULT_PILL: String = "ui.unit_inspector.pill.ult"
const SOURCE_ULT_PILL: String = "ULT"
const KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"
const SOURCE_BONUS_THRESHOLD: String = "Roll %d+"
const KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"
const SOURCE_THIS_TURN: String = "This turn"
const KEY_READY: String = "ui.unit_inspector.ready"
const SOURCE_READY: String = "Ready"
const KEY_CLOSE: String = "ui.inventory.close"
const SOURCE_CLOSE: String = "Close"
const KEY_MERGED: String = "ui.skill.merge.merged"
const SOURCE_MERGED: String = "Merged"
const KEY_NO_SKILL: String = "ui.skill.no_description"
const SOURCE_NO_SKILL: String = "No description."
#endregion


#region Private Variables
var _panel: PanelContainer
var _column: VBoxContainer
var _top_accent: Panel
var _beak: DirectionalBeak
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _name_label: Label
var _close_button: Button
var _vitals: UnitInspectorVitals
var _statuses_margin: MarginContainer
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
var _anchor_rect: Rect2 = Rect2()
var _placed_right: bool = true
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


## Opens on `target`, beside the rect the board reports for it and never over it. An empty
## anchor falls back to the docked right edge, which is what a resize or a reflow re-uses.
func open_for(
	target: Unit,
	allies: Array[Unit],
	enemies: Array[Unit],
	portraits: Dictionary[Unit, Texture2D],
	state: GameState,
	intents: Array[EnemyIntent],
	anchor_rect: Rect2 = Rect2()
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
	_anchor_rect = anchor_rect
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
	intents: Array[EnemyIntent],
	anchor_rect: Rect2 = Rect2()
) -> void:
	_allies = allies
	_enemies = enemies
	_portraits = portraits
	_state = state
	_intents = intents
	_anchor_rect = anchor_rect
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


## True while the frame sits right of the unit it reads, so a card chained off the frame knows
## which side is free. An unanchored frame reports the docked right edge it falls back to.
func docked_right() -> bool:
	return _placed_right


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
	_vitals.refresh_accessibility()
	for body: RichTextLabel in _card_texts:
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
	_panel.add_theme_stylebox_override("panel", UnitInspectorChrome.panel_box())
	add_child(_panel)

	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.add_theme_constant_override("separation", SECTION_SEPARATION)
	_panel.add_child(_column)

	_build_header()
	_build_statuses()
	_build_skills()

	_top_accent = Panel.new()
	_top_accent.name = "TopAccent"
	_top_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_accent.add_theme_stylebox_override("panel", UnitInspectorChrome.accent_bar(true))
	add_child(_top_accent)

	_beak = DirectionalBeak.new()
	_beak.name = "Beak"
	_beak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_beak)


func _build_header() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Header"
	row.add_theme_constant_override("separation", 12)
	_column.add_child(row)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.name = "PortraitFrame"
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait_frame.add_theme_stylebox_override("panel", UnitInspectorChrome.portrait_box())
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
	titles.add_theme_constant_override("separation", 5)
	row.add_child(titles)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.name = "TitleRow"
	title_row.add_theme_constant_override("separation", 8)
	titles.add_child(title_row)

	_name_label = UnitInspectorChrome.label(TITLE_FONT_SIZE, UnitInspectorChrome.TITLE_COLOR)
	_name_label.name = "UnitName"
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_row.add_child(_name_label)

	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "×"
	_close_button.tooltip_text = "%s\n%s" % [
		_copy(KEY_CLOSE, SOURCE_CLOSE),
		_copy("ui.unit_inspector.close_body", "Close this unit's frame."),
	]
	_close_button.focus_mode = Control.FOCUS_ALL
	_close_button.pressed.connect(close_panel)
	UnitInspectorChrome.style_close_button(_close_button)
	title_row.add_child(_close_button)

	_vitals = UnitInspectorVitals.new()
	_vitals.set_icon_catalog(_tooltip_catalog)
	titles.add_child(_vitals)


func _build_statuses() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "StatusMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.visible = false
	_column.add_child(margin)
	_statuses_margin = margin

	_statuses_row = HFlowContainer.new()
	_statuses_row.name = "StatusChips"
	_statuses_row.add_theme_constant_override("h_separation", 6)
	_statuses_row.add_theme_constant_override("v_separation", 4)
	_statuses_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_statuses_row.visible = false
	margin.add_child(_statuses_row)


func _build_skills() -> void:
	_skills_box = VBoxContainer.new()
	_skills_box.name = "Skills"
	_skills_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_panel.add_theme_stylebox_override("panel", UnitInspectorChrome.panel_box())
	_top_accent.add_theme_stylebox_override("panel", UnitInspectorChrome.accent_bar(ally))
	_beak.ink = UnitInspectorChrome.PANEL_BG
	_portrait_frame.add_theme_stylebox_override("panel", UnitInspectorChrome.portrait_box())
	var name_line: String = _name_of(_selected)
	_name_label.text = name_line if not name_line.is_empty() else _copy(KEY_TITLE, SOURCE_TITLE)
	_portrait.texture = UnitInspectorChrome.portrait_of(_selected, _portraits)


func _render_statuses() -> void:
	for child: Node in _statuses_row.get_children():
		_statuses_row.remove_child(child)
		child.queue_free()
	if _selected == null or _status_catalog == null:
		_statuses_row.visible = false
		_statuses_margin.visible = false
		return
	var statuses: Array[Dictionary] = _status_catalog.extract_unit_statuses(_selected)
	_statuses_row.visible = not statuses.is_empty()
	_statuses_margin.visible = _statuses_row.visible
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
		caption = "%s %s" % [caption, UnitStatusStrip.chip_count_text(id, count)]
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
	var intended: String = _intent_slot(_selected)
	var rows: Array[Dictionary] = []
	for entry: Dictionary in _kit:
		if not str(entry.get("slot", "")).is_empty():
			rows.append(entry)
	for index: int in rows.size():
		var entry: Dictionary = rows[index]
		var slot: String = str(entry.get("slot", ""))
		_skills_box.add_child(
			_make_skill_row(entry, slot, slot == intended, index == rows.size() - 1)
		)


func _make_skill_row(
	entry: Dictionary, slot: String, intended: bool, last: bool
) -> UnitInspectorSkillRow:
	var row: UnitInspectorSkillRow = UnitInspectorSkillRow.new()
	row.setup(slot, intended, last)
	var parity: String = _parity_tag(slot)
	if not parity.is_empty():
		row.add_parity(parity, _slot_ink(slot))
	row.add_title(_skill_header(slot), UnitInspectorChrome.TITLE_COLOR)
	if intended:
		row.add_badge(
			_copy(KEY_THIS_TURN, SOURCE_THIS_TURN), "ThisTurnPill", "ThisTurn",
			UnitInspectorChrome.THIS_TURN_INK
		)
	elif _ultimate_ready(slot):
		row.add_badge(
			_copy(KEY_READY, SOURCE_READY), "ReadyPill", "Ready",
			UnitInspectorChrome.ULTIMATE_INK
		)
	row.add_subtitle(_card_subtitle(intended))

	var text_width: float = maxf(
		120.0, _frame_width() - FRAME_INSET - UnitInspectorChrome.ROW_TEXT_INSET
	)
	row.add_body(_card_body(entry, intended), text_width, _body_color())
	var bonus: String = _card_bonus(entry, intended)
	if not bonus.is_empty():
		row.add_bonus(bonus, text_width)

	for label: RichTextLabel in row.texts:
		label.meta_clicked.connect(_on_detail_meta_clicked.bind(label))
		label.meta_hover_started.connect(_on_detail_meta_hover.bind(label, true))
		label.meta_hover_ended.connect(_on_detail_meta_hover.bind(label, false))
		_card_texts.append(label)
	_slot_bodies[slot] = _plain(row.body.text)
	if row.bonus != null:
		_slot_bonuses[slot] = _plain(row.bonus.text)
	return row


# HAND: the parity word and ink come from CardFace, so a skill reads as the card it rolls.
func _parity_tag(slot: String) -> String:
	if slot == SLOT_SKILL_1:
		return CardFace.TAG_ODD
	if slot == SLOT_SKILL_2:
		return CardFace.TAG_EVEN
	if slot == SLOT_ULTIMATE:
		return _copy(KEY_ULT_PILL, SOURCE_ULT_PILL)
	return ""


func _slot_ink(slot: String) -> Color:
	if slot == SLOT_ULTIMATE:
		return UnitInspectorChrome.ULTIMATE_INK
	return CardFace.TAG_ODD_COLOR if slot == SLOT_SKILL_1 else CardFace.TAG_EVEN_COLOR


func _ultimate_ready(slot: String) -> bool:
	if slot != SLOT_ULTIMATE or _selected == null:
		return false
	return _selected.max_moxie > 0 and _selected.moxie >= _selected.max_moxie


func _card_body(entry: Dictionary, intended: bool) -> String:
	if intended:
		var resolved: String = _intended_body().get_slice("\n\n", 0)
		if not resolved.is_empty():
			return _linked(resolved)
	var base_body: String = str(entry.get("base_body", "")).strip_edges()
	if base_body.is_empty():
		return _linked(_copy(KEY_NO_SKILL, SOURCE_NO_SKILL))
	return _linked(base_body)


func _intent_data() -> Dictionary:
	return SkillPreviewFormatter.build_enemy_intent_data(
		_intent_for(_selected), _state, _tooltip_catalog
	)


func _intended_body() -> String:
	return str(_intent_data().get("body", ""))


func _card_subtitle(intended: bool) -> String:
	return str(_intent_data().get("subtitle", "")).strip_edges() if intended else ""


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
		_ink(UnitInspectorChrome.SECTION_COLOR), _bonus_label(entry), _linked(stripped)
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
		return _copy(KEY_SLOT_SKILL, SOURCE_SLOT_SKILL) % 2
	return _copy(KEY_SLOT_SKILL, SOURCE_SLOT_SKILL) % 1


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


# ANCHOR: the term's own band, so its card opens level with the line it explains.
func _keyword_anchor(source: RichTextLabel) -> Rect2:
	if _panel == null or source == null or not is_instance_valid(source):
		return panel_edge_rect()
	var frame: Rect2 = _panel.get_global_rect()
	var band: Rect2 = source.get_global_rect()
	return Rect2(frame.position.x, band.position.y, frame.size.x, maxf(1.0, band.size.y))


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
	var width: float = _frame_width()
	var available: float = maxf(0.0, area.y - TOP_BAR_CLEARANCE - HAND_BAR_CLEARANCE)
	var height: float = _desired_height(available)
	if absf(_panel.size.y - height) > 0.5 or absf(_panel.size.x - width) > 0.5:
		_panel.custom_minimum_size = Vector2(width, height)
		_panel.size = Vector2(width, height)
	var spot: Vector2 = _placement(area, width, height)
	_panel.position = spot
	_place_accent(spot, width)
	_place_beak(spot, width, height)
	_fitting = false


func _frame_width() -> float:
	var area: Vector2 = get_viewport_rect().size
	if area.x <= 0.0:
		return PANEL_WIDTH
	return minf(PANEL_WIDTH, maxf(0.0, area.x - SCREEN_MARGIN * 2.0))


# PLACE: a right-half unit opens left, a left-half unit right; a side that cannot fit flips.
func _placement(area: Vector2, width: float, height: float) -> Vector2:
	var min_x: float = RAIL_CLEARANCE
	var max_x: float = maxf(min_x, area.x - RAIL_CLEARANCE - width)
	var min_y: float = TOP_BAR_CLEARANCE
	var max_y: float = maxf(min_y, area.y - HAND_BAR_CLEARANCE - height)
	if _anchor_rect.size.x <= 0.0 or _anchor_rect.size.y <= 0.0:
		_placed_right = true
		var docked: float = area.x - SCREEN_MARGIN - RAIL_CLEARANCE - width
		return Vector2(roundf(clampf(docked, min_x, max_x)), roundf(min_y))
	var center: Vector2 = _anchor_rect.get_center()
	var prefer_right: bool = center.x < area.x * 0.5
	var x: float = _side_x(prefer_right, width, min_x, max_x)
	if _covers_anchor(x, width):
		var flipped: float = _side_x(not prefer_right, width, min_x, max_x)
		if not _covers_anchor(flipped, width):
			x = flipped
	x = roundf(clampf(x, min_x, max_x))
	_placed_right = x > center.x
	var y: float = roundf(clampf(center.y - height * 0.5, min_y, max_y))
	return Vector2(x, y)


# PLACE-SIDE: the panel hugs the screen edge on its own side before it is ever flipped.
func _side_x(right_side: bool, width: float, min_x: float, max_x: float) -> float:
	var raw: float = _anchor_rect.end.x + ANCHOR_GAP if right_side \
		else _anchor_rect.position.x - ANCHOR_GAP - width
	return clampf(raw, min_x, max_x)


func _covers_anchor(x: float, width: float) -> bool:
	return x < _anchor_rect.end.x and x + width > _anchor_rect.position.x


func _place_accent(spot: Vector2, width: float) -> void:
	if _top_accent == null:
		return
	_top_accent.position = spot
	_top_accent.size = Vector2(width, UnitInspectorChrome.ACCENT_HEIGHT)


func _place_beak(spot: Vector2, width: float, height: float) -> void:
	if _beak == null:
		return
	if _anchor_rect.size.x <= 0.0 or _anchor_rect.size.y <= 0.0 or height <= BEAK_CORNER_MARGIN * 2.0:
		_beak.visible = false
		return
	var center: Vector2 = _anchor_rect.get_center()
	var tip: float = clampf(
		center.y - spot.y, BEAK_CORNER_MARGIN, maxf(BEAK_CORNER_MARGIN, height - BEAK_CORNER_MARGIN)
	)
	_beak.visible = true
	_beak.points_right = not _placed_right
	_beak.tip_y = tip
	_beak.half_height = BEAK_HALF_HEIGHT
	_beak.position = Vector2(spot.x - BEAK_WIDTH, spot.y) if _placed_right \
		else Vector2(spot.x + width, spot.y)
	_beak.size = Vector2(BEAK_WIDTH, height)
	_beak.queue_redraw()


# HEIGHT: the column's own minimum; a row measured from a stale size leaves a dead strip.
func _desired_height(available: float) -> float:
	var content: float = 0.0
	var shown: int = 0
	for child: Node in _column.get_children():
		var block: Control = child as Control
		if block == null or not block.is_visible_in_tree():
			continue
		shown += 1
		content += block.get_combined_minimum_size().y
	content += float(SECTION_SEPARATION) * float(maxi(0, shown - 1))
	return clampf(FRAME_INSET + content, PANEL_MIN_HEIGHT, minf(PANEL_MAX_HEIGHT, available))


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
func _on_detail_meta_clicked(meta: Variant, source: RichTextLabel) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	keyword_clicked.emit(id, _keyword_anchor(source))


func _on_detail_meta_hover(meta: Variant, source: RichTextLabel, started: bool) -> void:
	var id: String = KeywordGlossary.id_of_meta(meta)
	if id.is_empty():
		return
	if not started:
		keyword_hover_ended.emit(id)
		return
	keyword_hover_started.emit(id, _keyword_anchor(source))
#endregion


## The wedge on the frame's anchor-facing edge. It is drawn in the frame's own surface tone with
## the rim's hairline, so the frame and its pointer read as one shape rather than two boxes.
class DirectionalBeak:
	extends Control
	var ink: Color = UnitInspectorChrome.PANEL_BG
	var rim: Color = UnitInspectorChrome.PANEL_RIM
	## The panel sits left of its unit, so the wedge points right.
	var points_right: bool = false
	## The unit's centre, in this control's own space.
	var tip_y: float = 0.0
	var half_height: float = 9.0

	func _draw() -> void:
		var half: float = half_height
		var base_x: float = 0.0 if points_right else size.x
		var tip_x: float = size.x if points_right else 0.0
		var points: PackedVector2Array = PackedVector2Array([
			Vector2(base_x, tip_y - half),
			Vector2(tip_x, tip_y),
			Vector2(base_x, tip_y + half),
		])
		draw_colored_polygon(points, ink)
		var outline: PackedVector2Array = PackedVector2Array([
			points[0], points[1], points[2], points[0],
		])
		draw_polyline(outline, rim, 1.0, true)

