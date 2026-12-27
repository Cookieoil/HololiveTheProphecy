class_name InventoryChrome
extends RefCounted
## The boxes the shared inventory's views draw their surfaces with: the well a grid, an inspector or
## a stash tray sits in, the sidebar rail and its drawer, the segment switch and the stash chip.
##
## Kept out of the views themselves because the palette is one set of numbers - a well in the bag
## column and a well in the detail column have to be the same well, and a second copy of these
## margins is how they stop being one.

#region Constants
## The recessed surface the grid, the inspector and the stash tray sit in: one step below the panel.
const WELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)
const WELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)
const CHIP_ALPHA: float = 0.18
## The rail a collapsible sidebar keeps on the window's left edge.
const RAIL_BG: Color = Color(0.075, 0.090, 0.115, 1.0)
const RAIL_BORDER: Color = Color(0.162, 0.204, 0.260, 1.0)
## The drawer a sidebar section opens onto the main area, one step above the rail.
const DRAWER_BG: Color = Color(0.086, 0.102, 0.128, 1.0)
## A segmented switch cell (Items / Stones); the selected one wears the accent underline.
const SEGMENT_BG: Color = Color(0.075, 0.090, 0.115, 1.0)
const SEGMENT_SELECTED_BG: Color = Color(0.130, 0.180, 0.240, 1.0)
const SEGMENT_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)
const ACCENT_BRIGHT: Color = UiPalette.KEYCAP_ACTIVE_BORDER
## The frame an item wears while it is locked in the viewer for socketing.
const LOCK_ACCENT: Color = Color(0.96, 0.78, 0.34, 0.95)
#endregion

#region Public Methods
## A recessed surface with the same padding on every edge.
static func well_box(pad: int, radius: int, border_width: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = WELL_BG
	box.border_color = WELL_BORDER
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = float(pad)
	box.content_margin_right = float(pad)
	box.content_margin_top = float(pad)
	box.content_margin_bottom = float(pad)
	return box


## A stash chip in the fill of the item it carries. The fill is decided by `InventoryItemVisuals`,
## which is what knows a component from a finished item, and the border is the one its tiles wear.
static func chip_box(
	fill: Color, border: Color, radius: int, pad_h: float, pad_v: float
) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(fill.r, fill.g, fill.b, CHIP_ALPHA)
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


## The sidebar rail: a recessed strip one step below the panel, separated from the main area.
static func rail_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = RAIL_BG
	box.border_color = RAIL_BORDER
	box.border_width_right = 1
	box.set_corner_radius_all(0)
	return box


## The drawer a sidebar section opens onto the main area: the panel tone with even padding.
static func drawer_box(pad: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = DRAWER_BG
	box.border_color = RAIL_BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(0)
	box.content_margin_left = float(pad)
	box.content_margin_right = float(pad)
	box.content_margin_top = float(pad)
	box.content_margin_bottom = float(pad)
	return box


## A segment of the Items / Stones switch: the selected one is filled and underlined; `lit` is the
## hover and press state, a step brighter than the resting segment.
static func segment_box(selected: bool, lit: bool = false) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = SEGMENT_SELECTED_BG if selected else SEGMENT_BG
	box.border_color = ACCENT_BRIGHT if selected else SEGMENT_BORDER
	if lit:
		box.bg_color = box.bg_color.lightened(0.10)
		box.border_color = box.border_color.lightened(0.25)
	box.set_border_width_all(1)
	box.border_width_bottom = 2 if selected else 1
	box.set_corner_radius_all(0)
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	return box


## The inspector's well while an item is locked: the same well, framed in the lock accent.
static func locked_well_box(pad: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = well_box(pad, 0, 2)
	box.border_color = LOCK_ACCENT
	return box
#endregion
