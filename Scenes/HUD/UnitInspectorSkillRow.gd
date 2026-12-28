class_name UnitInspectorSkillRow
extends PanelContainer
## One skill of the kit as a hairline-separated row rather than a box inside a box.
##
## The parity badge opens the row in the word and ink the hand already taught, the slot title
## follows in the frame's title ink, and the badge on the right belongs to whatever the row has
## to say right now: the skill a rolled intent names, or an Ultimate a full Moxie gauge charged.
## The prose then follows in one column, so three skills read as three paragraphs.
##
## Built in code so the frame never hand-edits a `.tscn`, and its parts are named - `Parity`,
## `Title`, `ThisTurn`, `Ready`, `Subtitle`, `Body`, `Bonus` - so a proof reads a player's copy.

#region Constants
const TITLE_FONT_SIZE: int = 13
const BODY_FONT_SIZE: int = 13
const MUTED_FONT_SIZE: int = 12
## The badge type is a step under its row's title, so ODD / EVEN / ULT / Ready read as tags.
const PILL_FONT_SIZE: int = 11
#endregion

#region Public Variables
## The slot the row draws, in the shipped kit order.
var slot: String = ""
var body: RichTextLabel
var bonus: RichTextLabel
## Every prose label the row carries, so its owner repaints or links them in one pass.
var texts: Array[RichTextLabel] = []
#endregion

#region Private Variables
var _column: VBoxContainer
var _title_row: HBoxContainer
#endregion


#region Public Methods
## Lays the row down: its own chrome, the title line and the column the prose lands in.
func setup(p_slot: String, intended: bool, last: bool) -> void:
	slot = p_slot
	name = "Card" + p_slot.capitalize()
	if intended:
		theme_type_variation = &"HudInspectorIntentRowLast" if last else &"HudInspectorIntentRow"
	else:
		theme_type_variation = &"HudInspectorSkillRowLast" if last else &"HudInspectorSkillRow"
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 3)
	add_child(_column)
	_title_row = HBoxContainer.new()
	_title_row.add_theme_constant_override("separation", 8)
	_column.add_child(_title_row)


## The parity badge, drawn before the title so the rule reads first.
func add_parity(text: String, ink: Color, variation: StringName) -> void:
	_title_row.add_child(_pill(text, "ParityPill", "Parity", ink, variation))


## The slot title, in the frame's title ink; it takes whatever width the row has left.
func add_title(text: String, ink: Color) -> void:
	var title: Label = UnitInspectorPanel.styled_label(TITLE_FONT_SIZE, ink)
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = text
	_title_row.add_child(title)


## A badge on the right of the title line - this turn's skill, or a charged Ultimate.
func add_badge(
	text: String, pill_name: String, label_name: String, ink: Color, variation: StringName
) -> void:
	_title_row.add_child(_pill(text, pill_name, label_name, ink, variation))


## A quiet line under the title, for the skills whose kit names a condition to meet.
func add_subtitle(text: String) -> void:
	if text.is_empty():
		return
	var sub: Label = UnitInspectorPanel.styled_label(
		MUTED_FONT_SIZE, UnitInspectorPanel.THIS_TURN_INK
	)
	sub.name = "Subtitle"
	sub.text = text
	_column.add_child(sub)


## The skill's prose, in the column under the title and at the frame's reading width.
func add_body(bbcode: String, width: float, color: Color) -> void:
	body = _rich(BODY_FONT_SIZE, color)
	body.name = "Body"
	body.custom_minimum_size = Vector2(width, 0.0)
	body.text = bbcode
	_column.add_child(body)
	texts.append(body)


## The authored bonus line under the prose, in the muted ink so it never outranks it.
func add_bonus(bbcode: String, width: float) -> void:
	bonus = _rich(MUTED_FONT_SIZE, UnitInspectorPanel.MUTED_COLOR)
	bonus.name = "Bonus"
	bonus.custom_minimum_size = Vector2(width, 0.0)
	bonus.text = bbcode
	_column.add_child(bonus)
	texts.append(bonus)
#endregion


#region Private Methods
func _pill(
	text: String, pill_name: String, label_name: String, ink: Color, variation: StringName
) -> PanelContainer:
	var pill: PanelContainer = PanelContainer.new()
	pill.name = pill_name
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.theme_type_variation = variation
	var caption: Label = UnitInspectorPanel.styled_label(PILL_FONT_SIZE, ink)
	caption.name = label_name
	caption.text = text
	pill.add_child(caption)
	return pill


func _rich(font_size: int, color: Color) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.meta_underlined = false
	label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("bold_font_size", font_size)
	label.add_theme_constant_override("line_separation", 2)
	label.add_theme_color_override("default_color", color)
	return label
#endregion