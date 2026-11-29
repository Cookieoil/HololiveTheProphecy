<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UiInteractionTest.gd` — `class_name UiInteractionTest` extends `GdUnitTestSuite`

`238` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the real-input driver (Tools/UiInteractionDriver.gd): what a pointer can reach and what blocks it. The point of these tests is that they never call a sign…
- L42 `class DropSource extends Control` (members are not indexed)
- L49 `class DropTarget extends Control` (members are not indexed)
- L61 `class KeySink extends Node` (members are not indexed)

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
- L25 `BOX_SIZE: Vector2 = Vector2(80.0, 60.0)`
- L26 `WINDOW_SIZE: Vector2 = Vector2(1280.0, 720.0)`
- L28 `PAYLOAD: String = "card"`

State:
- L31 `_roots: Array[Control] = []`

Public API:
- L34-39 `after_test() -> void`
- L111-119 `test_a_click_reaches_an_unoccluded_button() -> void`
- L122-138 `test_a_backdrop_blocks_the_button_and_releasing_it_unblocks_it() -> void`
- L141-152 `test_a_collapsed_hit_box_is_reported_instead_of_clicked() -> void`
- L155-163 `test_a_hidden_control_is_reported_instead_of_clicked() -> void`
- L166-171 `test_a_hover_lands_on_the_control_it_aims_at() -> void`
- L174-191 `test_a_drag_runs_godots_real_drag_and_drop_lifecycle() -> void`
- L194-204 `test_a_key_press_reaches_the_unhandled_hotkey_path() -> void`
- L207-224 `test_the_audit_reports_a_control_a_backdrop_covers() -> void`
- L227-237 `test_the_trace_records_what_every_event_landed_on() -> void`

Private:
- L70-78 `_mount`
- L81-83 `_place`
- L86-92 `_button`
- L95-101 `_backdrop`
- L104-107 `_presses`

Uses: UiInteractionDriver
Used by: —
Loads: —

