<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/CanvasDropdown.gd` — `class_name CanvasDropdown` extends `Button`

`394` lines · [back to the map](../../../CODEBASE_MAP.md)

> A drop-down that draws its list on the board's own canvas instead of inside an embedded popup. `OptionButton` opens a `PopupMenu`: a `Window` with a render targ…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L28 `item_selected(index: int)` — A list entry was chosen. `index` is its position in the list, as `OptionButton` reports it.

Constants:
- L33 `ANCHOR_GAP: float = 2.0` — Space between the trigger and the list, in canvas pixels.
- L35 `SCREEN_MARGIN: float = 8.0` — Space the list keeps clear of the window's edge, so it is never half off the screen.
- L37 `ITEM_HEIGHT: float = 22.0` — One entry's height: the same 22 px the steppers and switches use for their arrows.
- L38 `ITEM_SEPARATION: int = 1`
- L39 `LIST_PADDING: int = 4`
- L40 `CORNER_RADIUS: int = 0`
- L41 `BORDER_WIDTH: int = 1`
- L43 `CHEVRON_WIDTH: float = 18.0` — The arrow drawn on the trigger, so the control still reads as a list without the theme's icon.
- L44 `CHEVRON_HALF: float = 3.5`
- L45 `CHEVRON_COLOR: Color = Color(0.58, 0.66, 0.78)`
- L46 `LIST_BG: Color = DebugMenuPopup.PANEL_BG`
- L47 `LIST_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L48 `ROW_BG: Color = SettingsRowChrome.CONTROL_BG`
- L49 `ROW_HOVER_BG: Color = SettingsRowChrome.CONTROL_HOVER_BG`
- L50 `ROW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER`
- L51 `ROW_ACTIVE_BORDER: Color = SettingsRowChrome.CONTROL_ACTIVE_BORDER`
- L52 `ROW_TEXT: Color = DebugMenuPopup.READOUT_COLOR`
- L53 `ROW_STATES: Array[String] = ["normal", "hover", "pressed"]`

State:
- L58 `item_count: int = 0` — How many entries the list holds, read the way `OptionButton.item_count` is.
- L60 `selected: int = -1` — The entry the trigger reads out, or -1 while the list is empty.
- L64 `_texts: PackedStringArray = PackedStringArray()`
- L65 `_metadata: Array = []`
- L67 `_host: Control`
- L68 `_catcher: Control`
- L69 `_panel: PanelContainer`
- L70 `_column: VBoxContainer`
- L71 `_rows: Array[Button] = []`
- L73 `_highlight: int = -1`
- L74 `_open: bool = false`

Public API:
- L127-131 `attach_host(host: Control) -> void` — Hands the dropdown the surface its list is drawn on, so it can be opened above the pages instead of inside the scrolling one it sits in. A dropdown with no host…
- L135-141 `add_item(label: String) -> void` — Appends one entry, the way `OptionButton.add_item()` does.
- L145-151 `clear() -> void` — Empties the list. The trigger reads nothing until an entry is added again.
- L155-161 `select(index: int) -> void` — Points the trigger at `index`. An empty list reads as "nothing chosen".
- L165-168 `get_item_text(index: int) -> String` — One entry's text, or an empty string when `index` is not in the list.
- L173-176 `set_item_metadata(index: int, value: Variant) -> void` — Attaches a payload to one entry, which is how the Graphics page keeps the resolution a row names beside the label it shows.
- L180-183 `get_item_metadata(index: int) -> Variant` — The payload attached to one entry, or null when there is none.
- L187-198 `open() -> void` — Opens the list under the trigger, or above it when there is no room below.
- L202-207 `close() -> void` — Closes the list without choosing anything.
- L211-212 `is_open() -> bool` — True while the list is on screen.
- L218-219 `list_rows() -> Node` — The entries drawn on screen while the list is open, so a test or the playtest runner can click the widget a player would click instead of guessing at a node pat…
- L223-227 `toggle() -> void` — Opens the list, or closes it when it is already open - what pressing the trigger does.

Private:
- L79-84 `_init`
- L87-93 `_notification`
- L96-109 `_input`
- L113-119 `_draw`
- L232-253 `_build_list`
- L258-267 `_release_list`
- L270-290 `_rebuild_rows`
- L293-300 `_paint_rows`
- L303-307 `_move_highlight`
- L312-329 `_place`
- L332-341 `_choose`
- L344-345 `_refresh_text`
- L348-358 `_list_box`
- L361-373 `_row_box`
- L378-379 `_on_pressed`
- L382-383 `_on_row_pressed`
- L387-391 `_on_catcher_gui_input`

Uses: DebugMenuPopup, SettingsRowChrome
Used by: GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd
Loads: —

