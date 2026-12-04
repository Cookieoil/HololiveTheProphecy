class_name PileViewerPopup
extends Control
## The Deck / Discard pile viewer, opened from the two top-bar stat widgets.
##
## Built in code like the options window and the tester palette, so no `.tscn` has to be
## hand-edited for it. Two pages under one heading, each with its own sort bar: the draw pile
## can be read by value, by parity or by merge depth, and the discard pile adds the one fold
## the draw pile must never offer - the order the cards arrived in. Whatever is chosen, the
## draw pile is never printed in draw order.
##
## A tile is the hand's own card face (Scenes/Cards/CardFace.gd) and answers a hover the way a
## card in hand does: it scales up about its own centre and settles back when the pointer
## leaves. The grid is centred with slack on every side, so the lift is never clipped.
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

const TITLE_FONT_SIZE: int = 14
const HINT_FONT_SIZE: int = 12
const SUMMARY_FONT_SIZE: int = 12
const EMPTY_FONT_SIZE: int = 12
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)
const TAB_FONT_SIZE: int = 12
const TAB_PADDING: float = 10.0
## Six to a row: the width of a card in hand (CardUI.CARD_SIZE) times six plus the grid's own
## separations still fits inside PANEL_WIDTH, so a 15-card pile is three rows instead of a
## wall and every tile is the same size as the card it describes.
const GRID_COLUMNS: int = 6
## The gap between two tiles. Wide enough that a hovered tile, lifted by TILE_HOVER_SCALE,
## never touches the one beside it.
const GRID_SEPARATION: int = 14
## Slack kept between the grid and the scroll container's edge, so the top, bottom and side
## tiles are not clipped while they are lifted.
const GRID_HOVER_PADDING: int = GRID_SEPARATION

## A tile answers a hover exactly like a card in hand: it scales about its own centre and draws
## over its neighbours, then settles back when the pointer leaves.
const TILE_HOVER_SCALE: float = CardAnimator.HOVER_SCALE
const TILE_HOVER_TIME: float = CardAnimator.HOVER_TWEEN_TIME
const TILE_HOVER_Z_INDEX: int = CardAnimator.HOVER_Z_INDEX

## The sort bar above each list: one small button per key, the chosen one carrying the accent
## fill and an arrow saying which end the list reads from.
const SORT_FONT_SIZE: int = 11
const SORT_MIN_HEIGHT: float = 22.0
const SORT_SEPARATION: int = 6
const SORT_PADDING_H: float = 8.0
const SORT_ARROW_UP: String = " ▲"
const SORT_ARROW_DOWN: String = " ▼"
const SORT_TEXT_ACTIVE: Color = DebugMenuPopup.TITLE_COLOR
const SORT_TEXT_IDLE: Color = DebugMenuPopup.SECTION_COLOR
const SORT_BG_ACTIVE: Color = HudOptionsChrome.SECTION_BG
const SORT_BG_HOVER: Color = Color(0.12, 0.16, 0.22, 1.0)
const SORT_BG_IDLE: Color = Color(0.0, 0.0, 0.0, 0.0)
const SORT_BORDER_ACTIVE: Color = HudOptionsChrome.ACCENT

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
const SOURCE_HINT_DECK: String = "Cards left to draw - sorted for reading, never in draw order."
const KEY_HINT_DISCARD: String = "ui.pile_viewer.hint.discard"
const SOURCE_HINT_DISCARD: String = "Cards played or discarded this cycle."
const KEY_EMPTY_DECK: String = "ui.pile_viewer.empty.deck"
const SOURCE_EMPTY_DECK: String = "The draw pile is empty."
const KEY_EMPTY_DISCARD: String = "ui.pile_viewer.empty.discard"
const SOURCE_EMPTY_DISCARD: String = "The discard pile is empty."
const KEY_SUMMARY: String = "ui.pile_viewer.summary"
const SOURCE_SUMMARY: String = "%d cards   •   %d Odd / %d Even"
const KEY_CLOSE: String = "ui.pile_viewer.close"
const SOURCE_CLOSE: String = "Close"
const KEY_SORT_VALUE: String = "ui.pile_viewer.sort.value"
const SOURCE_SORT_VALUE: String = "Value"
const KEY_SORT_PARITY: String = "ui.pile_viewer.sort.parity"
const SOURCE_SORT_PARITY: String = "Odd / Even"
const KEY_SORT_MERGE: String = "ui.pile_viewer.sort.merge"
const SOURCE_SORT_MERGE: String = "Merge"
const KEY_SORT_RECENT: String = "ui.pile_viewer.sort.recent"
const SOURCE_SORT_RECENT: String = "Recent"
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
## The scroll view a page's grid hangs in. Exposed with the grid: a list's own margins are
## read from it, and a test needs them without walking up the tree it does not own.
var deck_scroll: ScrollContainer
var discard_scroll: ScrollContainer
#endregion

#region Private Variables
var _backdrop: ColorRect
var _panel: PanelContainer
var _deck_source: Array[Card] = []
var _discard_source: Array[Card] = []
var _deck_cards: Array[Card] = []
var _discard_cards: Array[Card] = []
var _sort_keys: Dictionary = {
	PileViewerPopup.TAB_DECK: PileSummary.SortKey.VALUE,
	PileViewerPopup.TAB_DISCARD: PileSummary.SortKey.RECENT,
}
var _sort_directions: Dictionary = {
	PileViewerPopup.TAB_DECK: true,
	PileViewerPopup.TAB_DISCARD: false,
}
var _sort_rows: Dictionary = {}
var _tile_tweens: Dictionary = {}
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
	_deck_source = _cards_of(deck)
	_discard_source = _cards_of(discard)
	_render_piles()
	_sync_tab_titles()
	_sync_empty_states()
	if tab.is_empty():
		_apply_copy()
	else:
		show_tab(tab)


## The sort buttons of one page, in the order they are drawn, so tooling can click a real one
## with real pointer input rather than calling the handler.
## @param tab - TAB_DECK or TAB_DISCARD
## @return Array[Button] - that page's buttons, possibly empty
func sort_buttons_for(tab: String) -> Array[Button]:
	var buttons: Array[Button] = []
	var row: Variant = _sort_rows.get(tab)
	if row is Dictionary:
		var by_key: Dictionary = row
		for raw: Variant in by_key.values():
			var button: Button = raw
			if button != null and is_instance_valid(button):
				buttons.append(button)
	return buttons


## The key one page is read with.
## @param tab - TAB_DECK or TAB_DISCARD
## @return PileSummary.SortKey - the sort currently applied
func sort_key_of(tab: String) -> PileSummary.SortKey:
	var key: PileSummary.SortKey = _sort_keys.get(tab, PileSummary.SortKey.VALUE)
	return key


## One page's button for a given sort, so a test can press the real one instead of calling
## `_on_sort_pressed`.
## @param tab - TAB_DECK or TAB_DISCARD
## @param key - the sort that button applies
## @return Button - the button, or null when the page does not offer that sort
func sort_button(tab: String, key: PileSummary.SortKey) -> Button:
	var row: Variant = _sort_rows.get(tab)
	if not (row is Dictionary):
		return null
	var by_key: Dictionary = row
	var button: Button = by_key.get(key)
	return button


## True while one page reads its key from its low end (lowest value, odd first, unmerged
## first, or the oldest discard).
## @param tab - TAB_DECK or TAB_DISCARD
## @return bool - the direction currently applied
func sort_is_ascending(tab: String) -> bool:
	var ascending: bool = _sort_directions.get(tab, true)
	return ascending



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

	deck_grid = _build_page("DeckPage", TAB_DECK)
	discard_grid = _build_page("DiscardPage", TAB_DISCARD)


func _build_page(page_name: String, tab: String) -> GridContainer:
	var page := VBoxContainer.new()
	page.name = page_name
	page.add_theme_constant_override("separation", ROW_SEPARATION)
	tabs.add_child(page)

	_build_sort_bar(page, tab)

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)

	# Slack on all four sides, so a lifted edge tile is never cropped by the scroll container.
	var pad := MarginContainer.new()
	pad.name = "Pad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", GRID_HOVER_PADDING)
	pad.add_theme_constant_override("margin_right", GRID_HOVER_PADDING)
	pad.add_theme_constant_override("margin_top", GRID_HOVER_PADDING)
	pad.add_theme_constant_override("margin_bottom", GRID_HOVER_PADDING)
	scroll.add_child(pad)

	var centre := HBoxContainer.new()
	centre.name = "Centre"
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(centre)

	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = GRID_COLUMNS
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", GRID_SEPARATION)
	grid.add_theme_constant_override("v_separation", GRID_SEPARATION)
	centre.add_child(grid)

	var empty := _make_label(EMPTY_FONT_SIZE, SECTION_COLOR)
	empty.name = "Empty"
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	empty.visible = false
	page.add_child(empty)

	tabs.set_tab_title(tabs.get_tab_count() - 1, tab.capitalize())
	if tab == TAB_DECK:
		deck_scroll = scroll
		deck_empty = empty
	else:
		discard_scroll = scroll
		discard_empty = empty
	return grid


func _build_sort_bar(page: VBoxContainer, tab: String) -> void:
	var row := HBoxContainer.new()
	row.name = "SortBar"
	row.add_theme_constant_override("separation", SORT_SEPARATION)
	page.add_child(row)
	var buttons: Dictionary = {}
	for key: PileSummary.SortKey in _sort_keys_for(tab):
		var button := _make_sort_button(tab, key)
		row.add_child(button)
		buttons[key] = button
	_sort_rows[tab] = buttons



func _build_summary(column: VBoxContainer) -> void:
	summary_label = _make_label(SUMMARY_FONT_SIZE, READOUT_COLOR)
	column.add_child(summary_label)


func _render_piles() -> void:
	_deck_cards = PileSummary.sort_cards(
		_deck_source, sort_key_of(TAB_DECK), sort_is_ascending(TAB_DECK)
	)
	_discard_cards = PileSummary.sort_cards(
		_discard_source, sort_key_of(TAB_DISCARD), sort_is_ascending(TAB_DISCARD), true
	)
	_fill_grid(deck_grid, _deck_cards)
	_fill_grid(discard_grid, _discard_cards)
	_sync_sort_buttons()


func _fill_grid(grid: GridContainer, cards: Array[Card]) -> void:
	if grid == null:
		return
	for child: Node in grid.get_children():
		grid.remove_child(child)
		_release_tile_tween(child as Control)
		child.queue_free()
	for card: Card in cards:
		grid.add_child(_make_card_tile(card))


# One tile in a list is the hand's own card face: Scenes/Cards/CardFace.gd builds it from
# CardUI.tscn, so a pile can never draw a card the hand would draw differently - the same
# frame, the same value line, the same stars and the same parity word, at the same size.
func _make_card_tile(card: Card) -> Control:
	var tile: Control = CardFace.build_face(card)
	if tile == null:
		# A missing face is a broken scene, not a reason to drop a card: the list still has
		# to account for every card in the pile.
		var fallback := Label.new()
		fallback.text = str(card.get_effective_value())
		return fallback
	tile.name = "Card%d" % card.id
	CardFace.set_hoverable(tile)
	tile.mouse_entered.connect(_on_tile_mouse_entered.bind(tile))
	tile.mouse_exited.connect(_on_tile_mouse_exited.bind(tile))
	return tile



func _sort_keys_for(tab: String) -> Array[PileSummary.SortKey]:
	var keys: Array[PileSummary.SortKey] = [
		PileSummary.SortKey.VALUE, PileSummary.SortKey.PARITY, PileSummary.SortKey.MERGE
	]
	if tab == TAB_DISCARD:
		keys.append(PileSummary.SortKey.RECENT)
	return keys


func _make_sort_button(tab: String, key: PileSummary.SortKey) -> Button:
	var button := Button.new()
	button.name = "Sort" + _sort_id(key)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0.0, SORT_MIN_HEIGHT)
	button.add_theme_font_size_override("font_size", SORT_FONT_SIZE)
	button.pressed.connect(_on_sort_pressed.bind(tab, key))
	return button


static func _sort_id(key: PileSummary.SortKey) -> String:
	match key:
		PileSummary.SortKey.PARITY:
			return "Parity"
		PileSummary.SortKey.MERGE:
			return "Merge"
		PileSummary.SortKey.RECENT:
			return "Recent"
	return "Value"


func _sort_label(key: PileSummary.SortKey) -> String:
	match key:
		PileSummary.SortKey.PARITY:
			return _copy(KEY_SORT_PARITY, SOURCE_SORT_PARITY)
		PileSummary.SortKey.MERGE:
			return _copy(KEY_SORT_MERGE, SOURCE_SORT_MERGE)
		PileSummary.SortKey.RECENT:
			return _copy(KEY_SORT_RECENT, SOURCE_SORT_RECENT)
	return _copy(KEY_SORT_VALUE, SOURCE_SORT_VALUE)


# The chosen key wears the accent and an arrow; the rest stay quiet.
func _sync_sort_buttons() -> void:
	for tab: String in _sort_rows.keys():
		var row: Variant = _sort_rows.get(tab)
		if not (row is Dictionary):
			continue
		var buttons: Dictionary = row
		var active: PileSummary.SortKey = sort_key_of(tab)
		var ascending: bool = sort_is_ascending(tab)
		for raw_key: Variant in buttons.keys():
			var key: PileSummary.SortKey = raw_key
			var button: Button = buttons.get(key)
			if button == null or not is_instance_valid(button):
				continue
			var lit: bool = key == active
			button.text = _sort_label(key)
			if lit:
				button.text += SORT_ARROW_UP if ascending else SORT_ARROW_DOWN
			_style_sort_button(button, lit)


static func _style_sort_button(button: Button, lit: bool) -> void:
	button.add_theme_color_override("font_color", SORT_TEXT_ACTIVE if lit else SORT_TEXT_IDLE)
	button.add_theme_color_override(
		"font_hover_color", Color.WHITE if lit else SORT_TEXT_ACTIVE
	)
	button.add_theme_color_override(
		"font_pressed_color", Color.WHITE if lit else SORT_TEXT_ACTIVE
	)
	button.add_theme_color_override(
		"font_focus_color", Color.WHITE if lit else SORT_TEXT_ACTIVE
	)
	button.add_theme_stylebox_override("normal", _sort_box(lit, false))
	button.add_theme_stylebox_override("hover", _sort_box(lit, true))
	button.add_theme_stylebox_override("pressed", _sort_box(lit, true))
	button.add_theme_stylebox_override("focus", _sort_focus_box())


static func _sort_box(lit: bool, hovered: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = SORT_BG_IDLE
	if lit:
		box.bg_color = SORT_BG_ACTIVE
	elif hovered:
		box.bg_color = SORT_BG_HOVER
	box.border_color = SORT_BORDER_ACTIVE if lit else SORT_BG_IDLE
	box.border_width_bottom = BORDER_WIDTH if lit else 0
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = SORT_PADDING_H
	box.content_margin_right = SORT_PADDING_H
	return box


static func _sort_focus_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = SORT_BORDER_ACTIVE
	box.set_border_width_all(1)
	return box


static func _cards_of(cards: Array[Card]) -> Array[Card]:
	var copy: Array[Card] = []
	copy.assign(cards)
	return copy


# A tile grows about its own centre on hover, the way a card in hand does.
func _fade_tile(tile: Control, hovered: bool) -> void:
	if tile == null or not is_instance_valid(tile):
		return
	_release_tile_tween(tile)
	tile.z_index = TILE_HOVER_Z_INDEX if hovered else 0
	CardFace.centre_pivot(tile)
	var target: Vector2 = Vector2.ONE * TILE_HOVER_SCALE if hovered else Vector2.ONE
	var tween: Tween = tile.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(tile, "scale", target, AccessibilityProfile.motion_duration(TILE_HOVER_TIME))
	_tile_tweens[tile] = tween


func _release_tile_tween(tile: Control) -> void:
	if tile == null:
		return
	var tween: Tween = _tile_tweens.get(tile)
	if tween != null and tween.is_valid():
		tween.kill()
	_tile_tweens.erase(tile)


func _sync_tab_titles() -> void:
	if tabs == null:
		return
	tabs.set_tab_title(TAB_INDEX_DECK, _tab_title(KEY_TAB_DECK, SOURCE_TAB_DECK, _deck_cards.size()))
	tabs.set_tab_title(
		TAB_INDEX_DISCARD, _tab_title(KEY_TAB_DISCARD, SOURCE_TAB_DISCARD, _discard_cards.size())
	)


func _sync_empty_states() -> void:
	if deck_scroll != null:
		deck_scroll.visible = not _deck_cards.is_empty()
	if discard_scroll != null:
		discard_scroll.visible = not _discard_cards.is_empty()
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
#endregion


#region Signal Handlers
func _on_backdrop_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		close_popup()


func _on_tab_changed(_tab: int) -> void:
	_apply_copy()


func _on_tile_mouse_entered(tile: Control) -> void:
	_fade_tile(tile, true)


func _on_tile_mouse_exited(tile: Control) -> void:
	_fade_tile(tile, false)


# Choosing a sort re-reads the page; choosing it again turns the list around.
func _on_sort_pressed(tab: String, key: PileSummary.SortKey) -> void:
	if sort_key_of(tab) == key:
		_sort_directions[tab] = not sort_is_ascending(tab)
	else:
		_sort_keys[tab] = key
		_sort_directions[tab] = PileSummary.opens_ascending(key)
	_render_piles()
	_apply_copy()
#endregion

