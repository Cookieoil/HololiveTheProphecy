class_name InventorySidebar
extends Control
## The bag window's left rail: Crafting and Squad Bonus folded into drawers that open over the main
## area, so the grid and the item viewer never reflow when one opens.
##
## The rail never moves - it is the strip the two tabs sit in - and a drawer is a panel anchored to
## the rail's right edge, one section at a time. Both views inside stay alive and are refreshed from
## the same bag, so switching sections is a visibility toggle rather than a rebuild.

#region Signals
## The rail switched section, so the window can dim what the drawer covers.
signal section_changed(section: int)
#endregion

#region Enums
## The drawer the rail is showing. `NONE` is the closed rail the window opens on.
enum Section { NONE, CRAFT, BONUS }
#endregion

#region Constants
const RAIL_WIDTH: float = 56.0
const DRAWER_WIDTH: float = 300.0
const DRAWER_PAD: int = 10
const TAB_HEIGHT: float = 32.0
const RAIL_PAD: int = 3
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(24.0, 22.0)
const TAB_FONT_SIZE: int = 10
const TITLE_FONT_SIZE: int = 13

const KEY_CRAFT: String = "ui.inventory.sidebar.craft"
const SOURCE_CRAFT: String = "Craft"
const KEY_BONUS: String = "ui.inventory.sidebar.bonus"
const SOURCE_BONUS: String = "Bonus"
const KEY_BONUS_TITLE: String = "ui.inventory.section.bonus"
const SOURCE_BONUS_TITLE: String = "SQUAD BONUS"
const KEY_CLOSE: String = "ui.inventory.close"
const SOURCE_CLOSE: String = "Close"
#endregion

#region Public Variables
## The rail's two tabs and the drawer they open, exposed so tooling can press the real controls.
var craft_button: Button
var bonus_button: Button
var close_button: Button
var drawer: PanelContainer
## The two views the drawers carry, kept alive so switching sections never rebuilds a view.
var bench_view: InventoryBenchView
var bonus_view: InventoryBonusView
#endregion

#region Private Variables
var _rail: PanelContainer
var _title: Label
var _scroll: ScrollContainer
var _views: VBoxContainer
var _section: int = Section.NONE
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "Sidebar"
	custom_minimum_size = Vector2(RAIL_WIDTH, 0.0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()


func _ready() -> void:
	_place_nodes()
	resized.connect(_place_nodes)
#endregion

#region Public Methods
## Binds both views to `run` and redraws them.
func setup(run: GameState) -> void:
	bench_view.setup(run)
	bonus_view.setup(run)
	_refresh_title()


## Redraws the drawer's views from the bag as it stands.
func refresh() -> void:
	bench_view.refresh()
	bonus_view.refresh()
	_refresh_title()


## Opens the drawer for `section`, or closes it when it is the one already open.
func toggle_section(section: int) -> void:
	open_section(Section.NONE if _section == section else section)


## Opens `section`'s drawer. `Section.NONE` closes the drawer and leaves the views alive.
func open_section(section: int) -> void:
	var next: int = section
	if next != Section.CRAFT and next != Section.BONUS:
		next = Section.NONE
	if next == _section:
		return
	_section = next
	_apply()
	section_changed.emit(_section)


## Closes the drawer.
func close_drawer() -> void:
	open_section(Section.NONE)


## The section the drawer is showing, or `Section.NONE`.
func active_section() -> int:
	return _section


## True while a drawer is on screen.
func is_drawer_open() -> bool:
	return _section != Section.NONE
#endregion


#region Private Methods
func _build() -> void:
	_rail = PanelContainer.new()
	_rail.name = "SidebarRail"
	_rail.mouse_filter = Control.MOUSE_FILTER_STOP
	_rail.add_theme_stylebox_override("panel", InventoryChrome.rail_box())
	add_child(_rail)
	var rail_column: VBoxContainer = VBoxContainer.new()
	rail_column.name = "RailColumn"
	rail_column.add_theme_constant_override("separation", RAIL_PAD)
	rail_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail.add_child(rail_column)
	craft_button = _tab_button("SidebarCraft", KEY_CRAFT, SOURCE_CRAFT, Section.CRAFT)
	rail_column.add_child(craft_button)
	bonus_button = _tab_button("SidebarBonus", KEY_BONUS, SOURCE_BONUS, Section.BONUS)
	rail_column.add_child(bonus_button)

	drawer = PanelContainer.new()
	drawer.name = "SidebarDrawer"
	drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	drawer.add_theme_stylebox_override("panel", InventoryChrome.drawer_box(DRAWER_PAD))
	drawer.visible = false
	add_child(drawer)
	var drawer_column: VBoxContainer = VBoxContainer.new()
	drawer_column.name = "DrawerColumn"
	drawer_column.add_theme_constant_override("separation", 6)
	drawer_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer.add_child(drawer_column)
	drawer_column.add_child(_build_header())
	_scroll = ScrollContainer.new()
	_scroll.name = "SidebarScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	drawer_column.add_child(_scroll)
	_views = VBoxContainer.new()
	_views.name = "DrawerViews"
	_views.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_views)

	bench_view = InventoryBenchView.new()
	bench_view.name = "Bench"
	bench_view.visible = false
	_views.add_child(bench_view)
	bonus_view = InventoryBonusView.new()
	bonus_view.name = "Bonus"
	bonus_view.visible = false
	_views.add_child(bonus_view)


func _build_header() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "DrawerHeader"
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = InventoryItemVisuals.label("", TITLE_FONT_SIZE, InventoryItemVisuals.READOUT_COLOR)
	_title.name = "SidebarTitle"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_title)
	close_button = Button.new()
	close_button.name = "SidebarClose"
	close_button.text = "X"
	close_button.tooltip_text = InventoryItemVisuals.copy(KEY_CLOSE, SOURCE_CLOSE)
	close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.pressed.connect(close_drawer)
	row.add_child(close_button)
	return row


func _tab_button(node_name: String, key: String, source: String, section: int) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = InventoryItemVisuals.copy(key, source)
	button.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", TAB_FONT_SIZE)
	button.clip_text = true
	button.pressed.connect(toggle_section.bind(section))
	return button


func _place_nodes() -> void:
	if _rail != null:
		_rail.position = Vector2.ZERO
		_rail.size = Vector2(RAIL_WIDTH, size.y)
	if drawer != null:
		drawer.position = Vector2(RAIL_WIDTH, 0.0)
		drawer.size = Vector2(DRAWER_WIDTH, size.y)


func _apply() -> void:
	drawer.visible = _section != Section.NONE
	bench_view.visible = _section == Section.CRAFT
	bonus_view.visible = _section == Section.BONUS
	_style_tab(craft_button, _section == Section.CRAFT)
	_style_tab(bonus_button, _section == Section.BONUS)
	_refresh_title()


func _style_tab(button: Button, selected: bool) -> void:
	if button == null:
		return
	for state_name: String in ["normal", "hover", "pressed", "disabled"]:
		var lit: bool = state_name == "hover" or state_name == "pressed"
		button.add_theme_stylebox_override(
			state_name, InventoryChrome.segment_box(selected, lit)
		)


func _refresh_title() -> void:
	if _title == null:
		return
	if _section == Section.CRAFT:
		_title.text = bench_view.title_text()
		return
	_title.text = InventoryItemVisuals.copy(KEY_BONUS_TITLE, SOURCE_BONUS_TITLE)
#endregion
