class_name PileViewerPopup
extends Control
## The Deck / Discard pile viewer, opened from the two top-bar stat widgets.
##
## Built in code like the options window and the tester palette, so no `.tscn` has to be
## hand-edited for it. Two pages under one heading: the draw pile, sorted by value so the
## viewer never reveals draw order, and the discard pile, most recent first.
##
## View-only: it renders the cards it is handed and *asks* for nothing. The stat widgets in
## Scenes/BattleScene/BattleScene.tscn stay plain HudTooltip Controls; the click is attached
## by Scenes/BattleScene/PileViewerBinding.gd, so turning the staged flag off leaves the
## bar exactly as it shipped.
##
## Full-screen with a dimmed backdrop on purpose. A pile list is something a player reads
## instead of the board for a moment, so the backdrop is what makes it unmistakable that the
## click that opened it belongs to the viewer now, and a click outside the panel - or Escape,
## handled by the owner - closes it again.

#region Signals
## The viewer closed itself (its close button or a click on the backdrop), so the owner can
## re-label whatever opened it.
signal closed()
#endregion

#region Constants
## The two piles the viewer shows, as the stable ids the binding and a test use.
const TAB_DECK: String = "deck"
const TAB_DISCARD: String = "discard"
const TAB_INDEX_DECK: int = 0
const TAB_INDEX_DISCARD: int = 1

const PANEL_WIDTH: float = 760.0
const PANEL_HEIGHT: float = 520.0
## Screen space the panel keeps clear on every edge when the screen is smaller than it is.
const VIEWPORT_MARGIN: float = 16.0
const PADDING: int = 14
const ROW_SEPARATION: int = 8
## Square corners (0 px): the viewer and the debug palette are one flat surface.
const CORNER_RADIUS: int = 0
## Accent border width, shared with the debug palette and the hover tooltip slab.
const BORDER_WIDTH: int = 2
## A dim over the battlefield: heavy enough that the list reads as the focus, light enough
## that the board still shows through as context.
const BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)

## Palette lifted from the debug palette, so the two panels are provably one chrome.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR
## The value a card plays with, in the card colour rather than the readout's grey.
const VALUE_COLOR: Color = Color(0.96, 0.86, 0.53, 1.0)
## The same two for a high-contrast reader: both lines are lifted to near-white.
const VALUE_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)
const SECTION_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)

const TITLE_FONT_SIZE: int = 14
const HINT_FONT_SIZE: int = 12
const SUMMARY_FONT_SIZE: int = 12
const EMPTY_FONT_SIZE: int = 12
const CARD_VALUE_FONT_SIZE: int = 26
const CARD_TAG_FONT_SIZE: int = 11
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)
const TAB_FONT_SIZE: int = 12
const TAB_PADDING: float = 10.0
## Five tiles to a row: wide enough to read a value at a glance, narrow enough that a
## 15-card pile is three rows instead of a wall.
const GRID_COLUMNS: int = 5
const CARD_SIZE: Vector2 = Vector2(112.0, 148.0)
const CARD_BORDER_WIDTH: int = 2
const CARD_BOX_RADIUS: int = 6
const CARD_PADDING: int = 6
const FADE_TIME: float = 0.12

## Interface copy, from Data/Localization/ui_strings.json. The English source is the
## fallback until a translator fills the catalog in.
const KEY_TITLE_DECK: String = "ui.pile_viewer.title.deck"
const SOURCE_TITLE_DECK: String = "DRAW PILE"
const KEY_TITLE_DISCARD: String = "ui.pile_viewer.title.discard"
const SOURCE_TITLE_DISCARD: String = "DISCARD PILE"
const KEY_TAB_DECK: String = "ui.pile_viewer.tab.deck"
const SOURCE_TAB_DECK: String = "Deck (%d)"
const KEY_TAB_DISCARD: String = "ui.pile_viewer.tab.discard"
const SOURCE_TAB_DISCARD: String = "Discard (%d)"
const KEY_HINT_DECK: String = "ui.pile_viewer.hint.deck"
const SOURCE_HINT_DECK: String = "Cards left to draw, sorted by value - this is not the draw order."
const KEY_HINT_DISCARD: String = "ui.pile_viewer.hint.discard"
const SOURCE_HINT_DISCARD: String = "Cards played or discarded this cycle, most recent first."
const KEY_EMPTY_DECK: String = "ui.pile_viewer.empty.deck"
const SOURCE_EMPTY_DECK: String = "The draw pile is empty."
const KEY_EMPTY_DISCARD: String = "ui.pile_viewer.empty.discard"
const SOURCE_EMPTY_DISCARD: String = "The discard pile is empty."
const KEY_SUMMARY: String = "ui.pile_viewer.summary"
const SOURCE_SUMMARY: String = "%d cards   •   %d Odd / %d Even"
const KEY_TAG_ODD: String = "ui.pile_viewer.tag.odd"
const SOURCE_TAG_ODD: String = "Odd"
const KEY_TAG_EVEN: String = "ui.pile_viewer.tag.even"
const SOURCE_TAG_EVEN: String = "Even"
const KEY_CLOSE: String = "ui.pile_viewer.close"
const SOURCE_CLOSE: String = "Close"
#endregion

#region Public Variables
## The window's own controls, exposed so tooling can click a real close button, switch a
## real tab and read the list back without reaching into private state.
var title_label: Label
var hint_label: Label
var summary_label: Label
var close_button: Button
var tabs: TabContainer
var deck_grid: GridContainer
var discard_grid: GridContainer
var deck_empty: Label
var discard_empty: Label
#endregion

#region Private Variables
var _backdrop: ColorRect
var _panel: PanelContainer
var _deck_scroll: ScrollContainer
var _discard_scroll: ScrollContainer
var _deck_cards: Array[Card] = []
var _discard_cards: Array[Card] = []
#endregion


#region Lifecycle Methods
func _init() -> void:
	name = "PileViewerPopup"
	visible = false
	# Opaque to clicks: the viewer must never let a click through to the hand behind it.
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_layout()


func _ready() -> void:
	# `_input` is not enabled by defining it: Escape has to be asked for, or the press falls
	# through to the board behind the viewer.
	set_process_input(true)
	# A Control added to a CanvasLayer gets the viewport's rect only once it is parented, so
	# the full-rect preset is re-applied here rather than trusted from `_init`.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_fit_to_viewport):
		viewport.size_changed.connect(_fit_to_viewport)
	_fit_to_viewport()


# Escape is spent on the viewer and never reaches the board: `_input` runs before the
# scene's `_unhandled_key_input`, so one press cannot both close this and cancel a drag.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	close_popup()
#endregion


#region Public Methods
## Shows the viewer with the two piles. The cards are copied into the lists it renders, so
## a later state change only reaches the viewer through a fresh `refresh()`.
## @param deck    - the draw pile, left untouched
## @param discard - the discard pile, left untouched
func open_with(deck: Array[Card], discard: Array[Card]) -> void:
	refresh(deck, discard)
	if not visible:
		_fit_to_viewport()
		visible = true
		_animate_in()


## Redraws both lists and their counters without changing which page is showing.
## @param deck    - the draw pile, left untouched
## @param discard - the discard pile, left untouched
## @param tab     - the tab to select, or empty to keep the current one
func refresh(deck: Array[Card], discard: Array[Card], tab: String = "") -> void:
	_deck_cards = PileSummary.ordered_deck(deck)
	_discard_cards = PileSummary.ordered_discard(discard)
	_fill_grid(deck_grid, _deck_cards)
	_fill_grid(discard_grid, _discard_cards)
	_sync_tab_titles()
	_sync_empty_states()
	if tab.is_empty():
		_apply_copy()
	else:
		show_tab(tab)


## Selects a pile by its id. Tooling seam: the binding and a test both land here.
## @param tab - TAB_DECK or TAB_DISCARD
## @return bool - true when the id named a page
func show_tab(tab: String) -> bool:
	if tabs == null:
		return false
	if tab == TAB_DECK:
		tabs.current_tab = TAB_INDEX_DECK
	elif tab == TAB_DISCARD:
		tabs.current_tab = TAB_INDEX_DISCARD
	else:
		return false
	_apply_copy()
	return true


## The id of the pile on screen, so the binding can tell a second click on the same stat
## from a click on the other one.
func current_tab_key() -> String:
	if tabs != null and tabs.current_tab == TAB_INDEX_DISCARD:
		return TAB_DISCARD
	return TAB_DECK


## True while the viewer is on screen.
func is_open() -> bool:
	return visible


## Hides the viewer and tells its owner, so the button that opened it can catch up.
func close_popup() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
#endregion


#region Private Methods
func _build_layout() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = BACKDROP_COLOR
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(_on_backdrop_gui_input)

	var center := CenterContainer.new()
	center.name = "Center"
	# Ignored, so a click beside the panel reaches the backdrop and closes the viewer.
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _panel_box())
	center.add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	_panel.add_child(column)

	_build_header(column)
	_build_hint(column)
	_build_tabs(column)
	_build_summary(column)


func _build_header(column: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	column.add_child(row)

	title_label = _make_label(TITLE_FONT_SIZE, TITLE_COLOR)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_label)

	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "X"
	close_button.tooltip_text = _copy(KEY_CLOSE, SOURCE_CLOSE)
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	close_button.pressed.connect(close_popup)
	row.add_child(close_button)


func _build_hint(column: VBoxContainer) -> void:
	hint_label = _make_label(HINT_FONT_SIZE, SECTION_COLOR)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint_label)


func _build_tabs(column: VBoxContainer) -> void:
	tabs = TabContainer.new()
	tabs.name = "PileTabs"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", TAB_FONT_SIZE)
	column.add_child(tabs)
	HudOptionsChrome.style_tabs(tabs, TAB_PADDING)
	tabs.tab_changed.connect(_on_tab_changed)

	deck_grid = _build_page("DeckPage", "Deck")
	discard_grid = _build_page("DiscardPage", "Discard")


func _build_page(page_name: String, title: String) -> GridContainer:
	var page := VBoxContainer.new()
	page.name = page_name
	page.add_theme_constant_override("separation", ROW_SEPARATION)
	tabs.add_child(page)

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)

	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = GRID_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", ROW_SEPARATION)
	grid.add_theme_constant_override("v_separation", ROW_SEPARATION)
	scroll.add_child(grid)

	var empty := _make_label(EMPTY_FONT_SIZE, SECTION_COLOR)
	empty.name = "Empty"
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	empty.visible = false
	page.add_child(empty)

	tabs.set_tab_title(tabs.get_tab_count() - 1, title)
	if title == "Deck":
		_deck_scroll = scroll
		deck_empty = empty
	else:
		_discard_scroll = scroll
		discard_empty = empty
	return grid


func _build_summary(column: VBoxContainer) -> void:
	summary_label = _make_label(SUMMARY_FONT_SIZE, READOUT_COLOR)
	column.add_child(summary_label)


func _fill_grid(grid: GridContainer, cards: Array[Card]) -> void:
	if grid == null:
		return
	for child: Node in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for card: Card in cards:
		grid.add_child(_make_card_tile(card))


func _make_card_tile(card: Card) -> Control:
	var tile := PanelContainer.new()
	tile.name = "Card%d" % card.id
	tile.custom_minimum_size = CARD_SIZE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _card_box())

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(column)

	var value := Label.new()
	value.text = str(card.get_effective_value())
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.add_theme_font_size_override("font_size", CARD_VALUE_FONT_SIZE)
	value.add_theme_color_override("font_color", _value_color())
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(value)

	var tag := Label.new()
	tag.text = "%s  %s" % [_rank_text(card), _parity_text(card)]
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", CARD_TAG_FONT_SIZE)
	tag.add_theme_color_override("font_color", _section_color())
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(tag)
	return tile


func _sync_tab_titles() -> void:
	if tabs == null:
		return
	tabs.set_tab_title(TAB_INDEX_DECK, _tab_title(KEY_TAB_DECK, SOURCE_TAB_DECK, _deck_cards.size()))
	tabs.set_tab_title(
		TAB_INDEX_DISCARD, _tab_title(KEY_TAB_DISCARD, SOURCE_TAB_DISCARD, _discard_cards.size())
	)


func _sync_empty_states() -> void:
	if _deck_scroll != null:
		_deck_scroll.visible = not _deck_cards.is_empty()
	if _discard_scroll != null:
		_discard_scroll.visible = not _discard_cards.is_empty()
	if deck_empty != null:
		deck_empty.visible = _deck_cards.is_empty()
		deck_empty.text = _copy(KEY_EMPTY_DECK, SOURCE_EMPTY_DECK)
	if discard_empty != null:
		discard_empty.visible = _discard_cards.is_empty()
		discard_empty.text = _copy(KEY_EMPTY_DISCARD, SOURCE_EMPTY_DISCARD)


func _apply_copy() -> void:
	var showing_deck: bool = current_tab_key() == TAB_DECK
	var cards: Array[Card] = _discard_cards
	if showing_deck:
		cards = _deck_cards
	if title_label != null:
		title_label.text = _copy(KEY_TITLE_DECK, SOURCE_TITLE_DECK) if showing_deck \
			else _copy(KEY_TITLE_DISCARD, SOURCE_TITLE_DISCARD)
	if hint_label != null:
		hint_label.text = _copy(KEY_HINT_DECK, SOURCE_HINT_DECK) if showing_deck \
			else _copy(KEY_HINT_DISCARD, SOURCE_HINT_DISCARD)
	if summary_label != null:
		var parity: Dictionary = PileSummary.parity_counts(cards)
		summary_label.text = _copy(KEY_SUMMARY, SOURCE_SUMMARY) % [
			_to_int(parity.get("total", 0)),
			_to_int(parity.get("odd", 0)),
			_to_int(parity.get("even", 0)),
		]


func _animate_in() -> void:
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, AccessibilityProfile.motion_duration(FADE_TIME))


func _fit_to_viewport() -> void:
	if _panel == null:
		return
	var screen: Vector2 = get_viewport_rect().size
	if screen.x <= 0.0 or screen.y <= 0.0:
		return
	_panel.custom_minimum_size = Vector2(
		minf(PANEL_WIDTH, maxf(0.0, screen.x - VIEWPORT_MARGIN * 2.0)),
		minf(PANEL_HEIGHT, maxf(0.0, screen.y - VIEWPORT_MARGIN * 2.0))
	)


static func _rank_text(card: Card) -> String:
	return card.get_suffix().strip_edges()


static func _parity_text(card: Card) -> String:
	return _copy(KEY_TAG_ODD, SOURCE_TAG_ODD) if card.is_odd() \
		else _copy(KEY_TAG_EVEN, SOURCE_TAG_EVEN)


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


static func _tab_title(key: String, source: String, count: int) -> String:
	var template: String = _copy(key, source)
	if not template.contains("%d"):
		return "%s (%d)" % [template, count]
	return template % count


static func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _value_color() -> Color:
	return VALUE_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else VALUE_COLOR


static func _section_color() -> Color:
	return SECTION_COLOR_CONTRAST if AccessibilityProfile.high_contrast_text else SECTION_COLOR


static func _panel_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(PADDING)
	box.content_margin_right = float(PADDING)
	box.content_margin_top = float(PADDING)
	box.content_margin_bottom = float(PADDING)
	return box


static func _card_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = CardUI.CARD_BG_COLOR
	box.border_color = CardUI.CARD_BORDER_COLOR
	box.set_border_width_all(CARD_BORDER_WIDTH)
	box.set_corner_radius_all(CARD_BOX_RADIUS)
	box.set_content_margin_all(float(CARD_PADDING))
	return box
#endregion


#region Signal Handlers
func _on_backdrop_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		close_popup()


func _on_tab_changed(_tab: int) -> void:
	_apply_copy()
#endregion

