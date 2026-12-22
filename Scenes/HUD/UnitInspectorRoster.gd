class_name UnitInspectorRoster
extends VBoxContainer
## The navigation half of the docked unit frame: the two side tabs with their living counts and
## the portrait tiles of the row they open.
##
## A portrait is the label, so switching units costs one click on a face instead of decoding an
## index. Selecting a side or a unit is emitted upward - the roster holds no selection of its
## own, so the frame stays the only owner of what is being inspected.

#region Signals
## A side tab was pressed; the frame decides whether it can honour it.
signal side_chosen(side: String)
## A portrait tile was pressed.
signal unit_chosen(unit: Unit)
#endregion

#region Constants
const SIDE_ALLIES: String = "allies"
const SIDE_ENEMIES: String = "enemies"
const TAB_MIN_HEIGHT: float = 30.0
const TILE_SIZE: float = 36.0
const TILE_SEPARATION: int = 4
const ROW_SEPARATION: int = 6
const FONT_SIZE: int = 12

const KEY_ALLIES: String = "ui.inventory.scope.allies"
const SOURCE_ALLIES: String = "Allies"
const KEY_ENEMIES: String = "ui.inventory.scope.enemies"
const SOURCE_ENEMIES: String = "Enemies"
const KEY_STAT_HP: String = "ui.unit_inspector.stat.hp"
const SOURCE_STAT_HP: String = "HP"
#endregion


#region Public Variables
var tab_row: HBoxContainer
var tile_row: HBoxContainer
#endregion

#region Private Variables
var _tabs: Array[Button] = []
var _tiles: Array[Button] = []
#endregion


#region Lifecycle Methods
func _init() -> void:
	name = "Roster"
	add_theme_constant_override("separation", ROW_SEPARATION)

	tab_row = HBoxContainer.new()
	tab_row.name = "SideTabs"
	tab_row.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(tab_row)
	_tabs = [_make_tab(SIDE_ALLIES), _make_tab(SIDE_ENEMIES)]
	for tab: Button in _tabs:
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_row.add_child(tab)

	tile_row = HBoxContainer.new()
	tile_row.name = "UnitPills"
	tile_row.add_theme_constant_override("separation", TILE_SEPARATION)
	add_child(tile_row)
#endregion


#region Public Methods
## Redraws both strips: the live count on each tab, the tiles of `side`, and which one is open.
func show_roster(
	side: String,
	allies: Array[Unit],
	enemies: Array[Unit],
	selected: Unit,
	portraits: Dictionary[Unit, Texture2D]
) -> void:
	_render_tabs(side, allies, enemies)
	_render_tiles(side, allies, enemies, selected, portraits)


## The two side tabs, Allies first.
func side_tabs() -> Array[Button]:
	return _tabs


## The portrait tiles of the row on screen, in draw order.
func unit_tiles() -> Array[Button]:
	return _tiles
#endregion


#region Private Methods
func _render_tabs(side: String, allies: Array[Unit], enemies: Array[Unit]) -> void:
	for index: int in _tabs.size():
		var tab: Button = _tabs[index]
		if tab == null or not is_instance_valid(tab):
			continue
		var living: Array[Unit] = _living(allies if index == 0 else enemies)
		tab.disabled = living.is_empty()
		var caption: String = _copy(KEY_ALLIES, SOURCE_ALLIES) if index == 0 \
			else _copy(KEY_ENEMIES, SOURCE_ENEMIES)
		tab.text = "%s %d" % [caption, living.size()]
		UnitInspectorChrome.style_chip(tab, (index == 0) == (side == SIDE_ALLIES))


func _render_tiles(
	side: String,
	allies: Array[Unit],
	enemies: Array[Unit],
	selected: Unit,
	portraits: Dictionary[Unit, Texture2D]
) -> void:
	if tile_row == null:
		return
	for child: Node in tile_row.get_children():
		tile_row.remove_child(child)
		child.queue_free()
	_tiles = []
	var units: Array[Unit] = _living(allies if side == SIDE_ALLIES else enemies)
	for index: int in units.size():
		var unit: Unit = units[index]
		var tile: Button = Button.new()
		tile.name = "Pill%d" % (index + 1)
		tile.icon = UnitInspectorChrome.portrait_of(unit, portraits)
		tile.expand_icon = true
		tile.tooltip_text = "%s   %s %d/%d" % [
			_name_of(unit), _copy(KEY_STAT_HP, SOURCE_STAT_HP), unit.current_hp, unit.max_hp
		]
		tile.focus_mode = Control.FOCUS_ALL
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tile.custom_minimum_size = Vector2(TILE_SIZE, TILE_SIZE)
		tile.pressed.connect(_on_tile_pressed.bind(unit))
		tile_row.add_child(tile)
		_tiles.append(tile)
		UnitInspectorChrome.style_tile(tile, unit == selected)


func _make_tab(side: String) -> Button:
	var button: Button = Button.new()
	button.name = "Tab" + side.capitalize()
	button.text = _copy(KEY_ALLIES, SOURCE_ALLIES) if side == SIDE_ALLIES \
		else _copy(KEY_ENEMIES, SOURCE_ENEMIES)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0.0, TAB_MIN_HEIGHT)
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	button.pressed.connect(_on_tab_pressed.bind(side))
	return button


static func _living(pool: Array[Unit]) -> Array[Unit]:
	var units: Array[Unit] = []
	for unit: Unit in pool:
		if unit != null and not unit.is_dead:
			units.append(unit)
	return units


static func _name_of(unit: Unit) -> String:
	if unit == null or unit.data == null:
		return ""
	return unit.data.display_name.strip_edges()


static func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)
#endregion


#region Signal Handlers
func _on_tab_pressed(side: String) -> void:
	side_chosen.emit(side)


func _on_tile_pressed(unit: Unit) -> void:
	unit_chosen.emit(unit)
#endregion
