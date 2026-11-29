class_name UnitStatusStrip
extends RefCounted
## Owns the status badge strip of one `UnitUI`: which statuses are shown, the signature
## that says when the strip has to rebuild, the reaction delay before a change appears,
## and the badges themselves.
##
## Extracted from `Scenes/BattleUnit/UnitUI.gd` so the unit widget keeps the scene, the
## drop targets, the sprite and the health bar while the badge strip - its constants, its
## rebuild bookkeeping and the badge construction - lives in one place. It is handed the
## grid to fill and the catalog to ask, so it never walks up into the widget that owns it.
##
## @author TheGreatJellyfish
## @version 11/28/2026

#region Constants
## Status badge strip above the portrait (buff/debuff icons + counter).
const SHOW_STATUS_ICONS: bool = true
## Square size of one status badge. The grid has 4 columns, so four badges fit inside the
## 114px strip without resizing the UnitUI.
const BADGE_SIZE: float = 24.0
## Inset that keeps the icon art away from the badge frame.
const ICON_INSET: float = 3.0
## Counter label styling (bottom-right corner, outlined white).
const COUNT_FONT_SIZE: int = 11
const COUNT_OUTLINE_SIZE: int = 4
## How far the counter overhangs the badge corner (matches the reference art).
const COUNT_OVERHANG: float = 3.0
## Counts above this are shown as "99+".
const COUNT_DISPLAY_MAX: int = 99
## Badge tile tint: buffs are royal blue, debuffs crimson (LoR/R1999 style).
const BUFF_TILE_COLOR: Color = Color(0.10, 0.26, 0.42, 0.95)
const BUFF_FRAME_COLOR: Color = Color(0.36, 0.78, 1.0, 0.95)
const DEBUFF_TILE_COLOR: Color = Color(0.34, 0.09, 0.12, 0.95)
const DEBUFF_FRAME_COLOR: Color = Color(1.0, 0.34, 0.32, 0.95)
#endregion

#region Private Variables
var _grid: GridContainer
var _placeholder: Texture2D
var _catalog: StatusIconCatalog
## Signature of what is currently drawn, useful when debugging rebuilds.
var _last_signature: String = ""
## Statuses pushed in by a test or a tool; when set they replace the unit's own.
var _manual_statuses: Array[Dictionary] = []
## Set whenever the unit's status list changes, so the strip only rebuilds then.
var _dirty: bool = true
## Counts down to the moment a pending status change becomes visible (-1 = none).
var _pending_timer: float = -1.0
#endregion

#region Public Methods
## Hands the strip the grid it fills, the icon to fall back on and the catalog it asks for
## a unit's statuses. Called from `UnitUI.setup()`, once the catalogs are resolved.
func bind(grid: GridContainer, placeholder: Texture2D, catalog: StatusIconCatalog) -> void:
	_grid = grid
	_placeholder = placeholder
	_catalog = catalog


## Forgets the previous unit's statuses, so the strip rebuilds from the newly bound one
## and no badge from the old unit survives.
func reset() -> void:
	_manual_statuses = []
	_last_signature = ""
	_pending_timer = -1.0
	_dirty = true


## Overrides the unit's own statuses, for tests and tooling. An empty array hands the
## strip back to the unit.
func set_manual(statuses: Array[Dictionary], unit: Unit) -> void:
	_manual_statuses = statuses
	_last_signature = ""
	_pending_timer = -1.0
	_dirty = true
	refresh(unit)


## One frame of the strip: a pending delay counts down, and the badges rebuild once it has
## elapsed.
func step(delta: float, unit: Unit) -> void:
	if _pending_timer >= 0.0:
		_pending_timer -= delta
		if _pending_timer <= 0.0 or unit.is_dead:
			_pending_timer = -1.0
			_dirty = true
	refresh(unit)


## The unit applied / stacked / ticked a status. The strip rebuilds after the reaction
## delay so the badge appears together with the hit animation; a change that can never be
## hidden (no delay, or a dead unit) rebuilds at once.
func note_status_change(delay: float, unit: Unit) -> void:
	if delay <= 0.0 or unit == null or unit.is_dead:
		_dirty = true
		return
	# Keep the earliest deadline so several statuses from one skill land together.
	if _pending_timer < 0.0:
		_pending_timer = delay


## Rebuilds the badges if anything changed, and is a no-op otherwise. `unit` is the unit
## whose statuses are shown.
func refresh(unit: Unit) -> void:
	if _grid == null:
		return
	if not SHOW_STATUS_ICONS:
		_grid.visible = false
		return
	_grid.visible = true
	if unit == null or not _dirty:
		return

	var statuses: Array[Dictionary] = _manual_statuses.duplicate()
	if statuses.is_empty() and _catalog != null:
		statuses = _catalog.extract_unit_statuses(unit)

	_dirty = false
	_last_signature = _signature(statuses)

	# remove_child + queue_free keeps the grid from drawing both the old and the new
	# badges during the rebuild frame.
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()

	for st: Dictionary in statuses:
		var st_icon: Texture2D = st.get("icon", _placeholder)
		var st_count: int = st.get("count", 1)
		var st_debuff: bool = st.get("is_debuff", false)
		_grid.add_child(_create_badge(st_icon, st_count, st_debuff))
#endregion

#region Private Methods
## Compact signature of a strip, so a rebuild can be recognised from its parts.
func _signature(statuses: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for st: Dictionary in statuses:
		var st_count: int = st.get("count", 0)
		var st_debuff: bool = st.get("is_debuff", false)
		parts.append("%s:%d:%s" % [
			str(st.get("id", "?")), st_count, "1" if st_debuff else "0"
		])
	return "|".join(parts)


## One badge: a tinted tile, the status art inside it, and the stack counter overhanging
## the bottom-right corner.
func _create_badge(tex: Texture2D, count: int, is_debuff: bool) -> Control:
	var box := Panel.new()
	box.custom_minimum_size = Vector2(BADGE_SIZE, BADGE_SIZE)
	# The counter is allowed to overhang the bottom-right corner.
	box.clip_contents = false
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := StyleBoxFlat.new()
	bg.bg_color = DEBUFF_TILE_COLOR if is_debuff else BUFF_TILE_COLOR
	bg.border_width_left = 1
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.border_color = DEBUFF_FRAME_COLOR if is_debuff else BUFF_FRAME_COLOR
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4
	bg.corner_radius_bottom_right = 4
	box.add_theme_stylebox_override("panel", bg)

	# The art keeps its own colors (Color.WHITE), so a 128x128 SVG and a 1000x1000 PNG
	# both scale into the same square without tint or stretch.
	var icon_rect := TextureRect.new()
	icon_rect.texture = tex if tex != null else _placeholder
	icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_rect.offset_left = ICON_INSET
	icon_rect.offset_top = ICON_INSET
	icon_rect.offset_right = -ICON_INSET
	icon_rect.offset_bottom = -ICON_INSET
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon_rect.modulate = Color.WHITE
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon_rect)

	# Count badge: bottom-right corner, white with a heavy dark outline so the number stays
	# readable over any icon (Legends of Runeterra style).
	var count_lbl := Label.new()
	var display_count: int = maxi(1, count)
	if display_count > COUNT_DISPLAY_MAX:
		count_lbl.text = "%d+" % COUNT_DISPLAY_MAX
	else:
		count_lbl.text = str(display_count)
	count_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count_lbl.offset_right = COUNT_OVERHANG
	count_lbl.offset_bottom = COUNT_OVERHANG
	count_lbl.add_theme_font_size_override("font_size", COUNT_FONT_SIZE)
	count_lbl.add_theme_color_override("font_color", Color.WHITE)
	count_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	count_lbl.add_theme_constant_override("outline_size", COUNT_OUTLINE_SIZE)
	count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(count_lbl)

	return box
#endregion
