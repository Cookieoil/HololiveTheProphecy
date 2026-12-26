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

#region Constants
## Status badge strip above the portrait (buff/debuff icons + counter).
const SHOW_STATUS_ICONS: bool = true
## Reserved height above the roll description for one 24px badge row.
const ZONE_ENEMY_HEIGHT: float = 30.0
## Square size of one status badge. The grid has 4 columns, so four badges fit inside the
## 114px strip without resizing the UnitUI.
const BADGE_SIZE: float = 24.0
## Square, like every other HUD surface: the badge strip was the last rounded edge on the board.
const BADGE_RADIUS: int = 0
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
var _last_signature: String = ""
var _manual_statuses: Array[Dictionary] = []
var _dirty: bool = true
var _pending_timer: float = -1.0
#endregion

#region Public Methods
## Hands the strip the grid it fills, the icon to fall back on and the catalog it asks for
## a unit's statuses. Called from `UnitUI.setup()`, once the catalogs are resolved.
func bind(grid: GridContainer, placeholder: Texture2D, catalog: StatusIconCatalog) -> void:
	_grid = grid
	_placeholder = placeholder
	_catalog = catalog


## Places the status slot above the roll description: enemies keep the intent slot visible
## between the badges and the health bar, allies hide it and grow the badge slot by the
## intent height plus `gap` so ally and enemy rows share one baseline.
static func apply_slot(intent: Label, section: Control, is_ally: bool, gap: float) -> void:
	if intent != null:
		intent.visible = not is_ally
	if section == null:
		return
	var slot_height: float = ZONE_ENEMY_HEIGHT
	if is_ally:
		slot_height += gap
		if intent != null:
			slot_height += intent.custom_minimum_size.y
	section.custom_minimum_size.y = slot_height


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

	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()

	for st: Dictionary in statuses:
		var st_icon: Texture2D = st.get("icon", _placeholder)
		var st_count: int = st.get("count", 1)
		var st_debuff: bool = st.get("is_debuff", false)
		_grid.add_child(_create_badge(st_icon, st_count, st_debuff, str(st.get("id", ""))))


## The `HudTooltip` payload one badge carries: the glossary title, the live count when one is
## passed, and the definition on the second line, or the humanised id alone when the glossary
## has no entry yet.
static func tooltip_for(status_id: String, count: int = 0) -> String:
	var id: String = status_id.strip_edges().to_lower()
	if id.is_empty():
		return ""
	var card: Dictionary = KeywordGlossary.card_for(id)
	var title: String = str(card.get("title", ""))
	if title.is_empty():
		title = id.capitalize()
	if count > 0:
		title = "%s %s" % [title, count_text(id, count)]
	var body: String = str(card.get("body", "")).strip_edges()
	if body.is_empty():
		return title
	return "%s\n%s" % [title, body]


## The count suffix one tooltip title carries: stacks read as a multiplier and rounds as the
## remaining duration, so a badge capped at "99+" still reveals its real total on hover.
static func count_text(status_id: String, count: int) -> String:
	if count <= 0:
		return ""
	if count_mode_of(status_id) == Unit.COUNT_MODE_DURATION:
		return TranslationLoader.translate_key("ui.status.count_rounds", "(%d round(s))") % count
	return TranslationLoader.translate_key("ui.status.count_stacks", "×%d") % count


## The count a chip prints beside the status name: the round count with no parenthetical, so
## `Regeneration · 3` stays a badge instead of a sentence. The full phrasing lives in the
## chip's own tooltip, which is where a player goes to ask what the 3 means.
static func chip_count_text(status_id: String, count: int) -> String:
	if count <= 0:
		return ""
	if count_mode_of(status_id) == Unit.COUNT_MODE_DURATION:
		return TranslationLoader.translate_key("ui.status.count_short", "· %d") % count
	return TranslationLoader.translate_key("ui.status.count_stacks", "×%d") % count


## The count mode `Unit.STATUS_DEFS` declares for `status_id`, defaulting to stacks for an id
## the table does not know yet.
static func count_mode_of(status_id: String) -> String:
	if not Unit.STATUS_DEFS.has(status_id):
		return Unit.DEFAULT_COUNT_MODE
	var raw: Variant = Unit.STATUS_DEFS[status_id]
	if not (raw is Dictionary):
		return Unit.DEFAULT_COUNT_MODE
	var def: Dictionary = raw
	return str(def.get("count_mode", Unit.DEFAULT_COUNT_MODE))
#endregion

#region Private Methods
func _signature(statuses: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for st: Dictionary in statuses:
		var st_count: int = st.get("count", 0)
		var st_debuff: bool = st.get("is_debuff", false)
		parts.append("%s:%d:%s" % [
			str(st.get("id", "?")), st_count, "1" if st_debuff else "0"
		])
	return "|".join(parts)


func _create_badge(tex: Texture2D, count: int, is_debuff: bool, status_id: String = "") -> Control:
	var box := Panel.new()
	box.custom_minimum_size = Vector2(BADGE_SIZE, BADGE_SIZE)
	box.clip_contents = false
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.tooltip_text = tooltip_for(status_id, count)
	box.set_meta(HudTooltipOverlay.TOOLTIP_ESSENTIAL_META, true)

	var bg := StyleBoxFlat.new()
	bg.bg_color = DEBUFF_TILE_COLOR if is_debuff else BUFF_TILE_COLOR
	bg.border_width_left = 1
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.border_color = DEBUFF_FRAME_COLOR if is_debuff else BUFF_FRAME_COLOR
	bg.set_corner_radius_all(BADGE_RADIUS)
	box.add_theme_stylebox_override("panel", bg)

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
