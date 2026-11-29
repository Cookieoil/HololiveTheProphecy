<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UiInteractionTest.gd` — `class_name UiInteractionTest` extends `GdUnitTestSuite`

`369` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the real-input driver (Tools/UiInteractionDriver.gd): what a pointer can reach and what blocks it. The point of these tests is that they never call a sign…
- L49 `class DropSource extends Control` (members are not indexed)
- L56 `class DropTarget extends Control` (members are not indexed)
- L68 `class KeySink extends Node` (members are not indexed)
- L79 `class DragHandle extends Control` (members are not indexed)

Constants:
- L16 `CLICK_AT: Vector2 = Vector2(120.0, 120.0)`
- L17 `BACKDROP_AT: Vector2 = Vector2(120.0, 220.0)`
- L18 `COLLAPSED_AT: Vector2 = Vector2(120.0, 320.0)`
- L19 `HIDDEN_AT: Vector2 = Vector2(120.0, 420.0)`
- L20 `HOVER_AT: Vector2 = Vector2(120.0, 520.0)`
- L21 `DRAG_FROM: Vector2 = Vector2(120.0, 620.0)`
- L22 `DRAG_TO: Vector2 = Vector2(460.0, 620.0)`
- L23 `AUDIT_AT: Vector2 = Vector2(760.0, 120.0)`
- L24 `TRACE_AT: Vector2 = Vector2(760.0, 520.0)`
- L25 `HANDLE_AT: Vector2 = Vector2(760.0, 200.0)`
- L26 `SLIDER_AT: Vector2 = Vector2(760.0, 400.0)`
- L27 `TAB_AT: Vector2 = Vector2(940.0, 120.0)`
- L28 `BOX_SIZE: Vector2 = Vector2(80.0, 60.0)`
- L29 `WINDOW_SIZE: Vector2 = Vector2(1280.0, 720.0)`
- L31 `TRACK_SIZE: Vector2 = Vector2(200.0, 24.0)` — The space a slider, a tab container or a drag handle needs in its own row.
- L32 `HANDLE_SIZE: Vector2 = Vector2(300.0, 60.0)`
- L33 `TABS_SIZE: Vector2 = Vector2(320.0, 200.0)`
- L35 `PAYLOAD: String = "card"`

State:
- L38 `_roots: Array[Control] = []`

Public API:
- L41-46 `after_test() -> void`
- L134-142 `test_a_click_reaches_an_unoccluded_button() -> void`
- L145-161 `test_a_backdrop_blocks_the_button_and_releasing_it_unblocks_it() -> void`
- L164-175 `test_a_collapsed_hit_box_is_reported_instead_of_clicked() -> void`
- L178-186 `test_a_hidden_control_is_reported_instead_of_clicked() -> void`
- L189-194 `test_a_hover_lands_on_the_control_it_aims_at() -> void`
- L197-214 `test_a_drag_runs_godots_real_drag_and_drop_lifecycle() -> void`
- L217-227 `test_a_key_press_reaches_the_unhandled_hotkey_path() -> void`
- L233-253 `test_a_shifted_physical_key_press_keeps_both_codes() -> void` — The chord a real keyboard sends is split: `keycode` is the character the layout produces (`Shift+1` is `!`) and `physical_keycode` stays `1`. A test that merges…
- L256-273 `test_the_audit_reports_a_control_a_backdrop_covers() -> void`
- L276-286 `test_the_trace_records_what_every_event_landed_on() -> void`
- L289-303 `test_dragging_a_panel_by_its_handle_moves_it_by_the_pointer_delta() -> void`
- L306-321 `test_scrubbing_a_slider_moves_its_value_where_the_pointer_went() -> void`
- L324-345 `test_clicking_a_tab_header_switches_the_tab() -> void`
- L348-368 `test_a_drag_can_be_held_open_before_it_is_released() -> void`

Private:
- L93-101 `_mount`
- L104-106 `_place`
- L109-115 `_button`
- L118-124 `_backdrop`
- L127-130 `_presses`

Uses: UiInteractionDriver
Used by: —
Loads: —

