<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UiInteractionTest.gd` — `class_name UiInteractionTest` extends `GdUnitTestSuite`

`361` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the real-input driver (Tools/UiInteractionDriver.gd): what a pointer can reach and what blocks it. The point of these tests is that they never call a sign…
- L46 `class DropSource extends Control` (members are not indexed)
- L53 `class DropTarget extends Control` (members are not indexed)
- L65 `class KeySink extends Node` (members are not indexed)
- L76 `class DragHandle extends Control` (members are not indexed)

Constants:
- L13 `CLICK_AT: Vector2 = Vector2(120.0, 120.0)`
- L14 `BACKDROP_AT: Vector2 = Vector2(120.0, 220.0)`
- L15 `COLLAPSED_AT: Vector2 = Vector2(120.0, 320.0)`
- L16 `HIDDEN_AT: Vector2 = Vector2(120.0, 420.0)`
- L17 `HOVER_AT: Vector2 = Vector2(120.0, 520.0)`
- L18 `DRAG_FROM: Vector2 = Vector2(120.0, 620.0)`
- L19 `DRAG_TO: Vector2 = Vector2(460.0, 620.0)`
- L20 `AUDIT_AT: Vector2 = Vector2(760.0, 120.0)`
- L21 `TRACE_AT: Vector2 = Vector2(760.0, 520.0)`
- L22 `HANDLE_AT: Vector2 = Vector2(760.0, 200.0)`
- L23 `SLIDER_AT: Vector2 = Vector2(760.0, 400.0)`
- L24 `TAB_AT: Vector2 = Vector2(940.0, 120.0)`
- L25 `BOX_SIZE: Vector2 = Vector2(80.0, 60.0)`
- L26 `WINDOW_SIZE: Vector2 = Vector2(1280.0, 720.0)`
- L28 `TRACK_SIZE: Vector2 = Vector2(200.0, 24.0)` — The space a slider, a tab container or a drag handle needs in its own row.
- L29 `HANDLE_SIZE: Vector2 = Vector2(300.0, 60.0)`
- L30 `TABS_SIZE: Vector2 = Vector2(320.0, 200.0)`
- L32 `PAYLOAD: String = "card"`

State:
- L35 `_roots: Array[Control] = []`

Public API:
- L38-43 `after_test() -> void`
- L131-139 `test_a_click_reaches_an_unoccluded_button() -> void`
- L142-158 `test_a_backdrop_blocks_the_button_and_releasing_it_unblocks_it() -> void`
- L161-172 `test_a_collapsed_hit_box_is_reported_instead_of_clicked() -> void`
- L175-183 `test_a_hidden_control_is_reported_instead_of_clicked() -> void`
- L186-191 `test_a_hover_lands_on_the_control_it_aims_at() -> void`
- L194-211 `test_a_drag_runs_godots_real_drag_and_drop_lifecycle() -> void`
- L214-224 `test_a_key_press_reaches_the_unhandled_hotkey_path() -> void`
- L230-250 `test_a_shifted_physical_key_press_keeps_both_codes() -> void` — The chord a real keyboard sends is split: `keycode` is the character the layout produces (`Shift+1` is `!`) and `physical_keycode` stays `1`. A test that merges…
- L253-268 `test_the_audit_reports_a_control_a_backdrop_covers() -> void`
- L271-280 `test_the_trace_records_what_every_event_landed_on() -> void`
- L283-295 `test_dragging_a_panel_by_its_handle_moves_it_by_the_pointer_delta() -> void`
- L298-313 `test_scrubbing_a_slider_moves_its_value_where_the_pointer_went() -> void`
- L316-337 `test_clicking_a_tab_header_switches_the_tab() -> void`
- L340-360 `test_a_drag_can_be_held_open_before_it_is_released() -> void`

Private:
- L90-98 `_mount`
- L101-103 `_place`
- L106-112 `_button`
- L115-121 `_backdrop`
- L124-127 `_presses`

Uses: UiInteractionDriver
Used by: —
Loads: —

