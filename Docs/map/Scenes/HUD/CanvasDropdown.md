<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/CanvasDropdown.gd` — `class_name CanvasDropdown` extends `Button`

`384` lines · [back to the map](../../../CODEBASE_MAP.md)

> A drop-down that draws its list on the board's own canvas instead of inside an embedded popup. `OptionButton` opens a `PopupMenu` - an embedded Window with a re…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L18 `item_selected(index: int)` — A list entry was chosen. `index` is its position in the list, as `OptionButton` reports it.

Constants:
- L23 `ANCHOR_GAP: float = 2.0` — Space between the trigger and the list, in canvas pixels.
- L25 `SCREEN_MARGIN: float = 8.0` — Space the list keeps clear of the window's edge, so it is never half off the screen.
- L27 `ITEM_HEIGHT: float = 22.0` — One entry's height: the same 22 px the steppers and switches use for their arrows.
- L28 `ITEM_SEPARATION: int = 1`
- L29 `LIST_PADDING: int = 4`
- L30 `CORNER_RADIUS: int = 0`
- L31 `BORDER_WIDTH: int = 1`
- L33 `CHEVRON_WIDTH: float = 18.0` — The arrow drawn on the trigger, so the control still reads as a list without the theme's icon.
- L34 `CHEVRON_HALF: float = 3.5`
- L35 `CHEVRON_COLOR: Color = Color(0.58, 0.66, 0.78)`
- L36 `LIST_BG: Color = DebugMenuPopup.PANEL_BG`
- L37 `LIST_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L38 `ROW_BG: Color = SettingsRowChrome.CONTROL_BG`
- L39 `ROW_HOVER_BG: Color = SettingsRowChrome.CONTROL_HOVER_BG`
- L40 `ROW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER`
- L41 `ROW_ACTIVE_BORDER: Color = SettingsRowChrome.CONTROL_ACTIVE_BORDER`
- L42 `ROW_TEXT: Color = DebugMenuPopup.READOUT_COLOR`
- L43 `ROW_STATES: Array[String] = ["normal", "hover", "pressed"]`

State:
- L48 `item_count: int = 0` — How many entries the list holds, read the way `OptionButton.item_count` is.
- L50 `selected: int = -1` — The entry the trigger reads out, or -1 while the list is empty.
- L54 `_texts: PackedStringArray = PackedStringArray()`
- L55 `_metadata: Array = []`
- L57 `_host: Control`
- L58 `_catcher: Control`
- L59 `_panel: PanelContainer`
- L60 `_column: VBoxContainer`
- L61 `_rows: Array[Button] = []`
- L63 `_highlight: int = -1`
- L64 `_open: bool = false`

Public API:
- L117-121 `attach_host(host: Control) -> void` — Hands the dropdown the surface its list is drawn on, so it can be opened above the pages instead of inside the scrolling one it sits in. A dropdown with no host…
- L125-131 `add_item(label: String) -> void` — Appends one entry, the way `OptionButton.add_item()` does.
- L135-141 `clear() -> void` — Empties the list. The trigger reads nothing until an entry is added again.
- L145-151 `select(index: int) -> void` — Points the trigger at `index`. An empty list reads as "nothing chosen".
- L155-158 `get_item_text(index: int) -> String` — One entry's text, or an empty string when `index` is not in the list.
- L163-166 `set_item_metadata(index: int, value: Variant) -> void` — Attaches a payload to one entry, which is how the Graphics page keeps the resolution a row names beside the label it shows.
- L170-173 `get_item_metadata(index: int) -> Variant` — The payload attached to one entry, or null when there is none.
- L177-188 `open() -> void` — Opens the list under the trigger, or above it when there is no room below.
- L192-197 `close() -> void` — Closes the list without choosing anything.
- L201-202 `is_open() -> bool` — True while the list is on screen.
- L208-209 `list_rows() -> Node` — The entries drawn on screen while the list is open, so a test or the playtest runner can click the widget a player would click instead of guessing at a node pat…
- L213-217 `toggle() -> void` — Opens the list, or closes it when it is already open - what pressing the trigger does.

Private:
- L69-74 `_init`
- L77-83 `_notification`
- L86-99 `_input`
- L103-109 `_draw`
- L222-243 `_build_list`
- L248-257 `_release_list`
- L260-280 `_rebuild_rows`
- L283-290 `_paint_rows`
- L293-297 `_move_highlight`
- L302-319 `_place`
- L322-331 `_choose`
- L334-335 `_refresh_text`
- L338-348 `_list_box`
- L351-363 `_row_box`
- L368-369 `_on_pressed`
- L372-373 `_on_row_pressed`
- L377-381 `_on_catcher_gui_input`

Uses: DebugMenuPopup, SettingsRowChrome
Used by: GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd
Loads: —

