<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/CanvasDropdown.gd` — `class_name CanvasDropdown` extends `Button`

`374` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L56 `_host: Control`
- L57 `_catcher: Control`
- L58 `_panel: PanelContainer`
- L59 `_column: VBoxContainer`
- L60 `_rows: Array[Button] = []`
- L61 `_highlight: int = -1`
- L62 `_open: bool = false`

Public API:
- L114-118 `attach_host(host: Control) -> void` — Hands the dropdown the surface its list is drawn on, so it can be opened above the pages instead of inside the scrolling one it sits in. A dropdown with no host…
- L122-128 `add_item(label: String) -> void` — Appends one entry, the way `OptionButton.add_item()` does.
- L132-138 `clear() -> void` — Empties the list. The trigger reads nothing until an entry is added again.
- L142-148 `select(index: int) -> void` — Points the trigger at `index`. An empty list reads as "nothing chosen".
- L152-155 `get_item_text(index: int) -> String` — One entry's text, or an empty string when `index` is not in the list.
- L160-163 `set_item_metadata(index: int, value: Variant) -> void` — Attaches a payload to one entry, which is how the Graphics page keeps the resolution a row names beside the label it shows.
- L167-170 `get_item_metadata(index: int) -> Variant` — The payload attached to one entry, or null when there is none.
- L174-185 `open() -> void` — Opens the list under the trigger, or above it when there is no room below.
- L189-194 `close() -> void` — Closes the list without choosing anything.
- L198-199 `is_open() -> bool` — True while the list is on screen.
- L205-206 `list_rows() -> Node` — The entries drawn on screen while the list is open, so a test or the playtest runner can click the widget a player would click instead of guessing at a node pat…
- L210-214 `toggle() -> void` — Opens the list, or closes it when it is already open - what pressing the trigger does.

Private:
- L67-72 `_init`
- L75-81 `_notification`
- L84-97 `_input`
- L100-106 `_draw`
- L219-240 `_build_list`
- L243-252 `_release_list`
- L255-275 `_rebuild_rows`
- L278-285 `_paint_rows`
- L288-292 `_move_highlight`
- L295-312 `_place`
- L315-322 `_choose`
- L325-326 `_refresh_text`
- L329-339 `_list_box`
- L342-354 `_row_box`
- L359-360 `_on_pressed`
- L363-364 `_on_row_pressed`
- L367-371 `_on_catcher_gui_input`

Uses: DebugMenuPopup, SettingsRowChrome
Used by: GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd
Loads: —

