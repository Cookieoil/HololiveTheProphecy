<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/StageCameraRigTest.gd` — `class_name StageCameraRigTest` extends `GdUnitTestSuite`

`274` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the arithmetic behind the multi-plane battle backdrop (Core/Stage/BattleCameraRig.gd): that distance is what separates the planes, that a zoom cut arrives…

Sections: Constants · Helpers · Depth · Resting state · Zoom cuts · Shake and lean

Constants:
- L15 `VIEWPORT: Vector2 = Vector2(1280.0, 720.0)` — The viewport the shipped game renders into (`project.godot`), so every expected number below is the number the stage really uploads.
- L17 `FRAME: float = 1.0 / 60.0` — One frame at the project's 60 fps cap.
- L20 `SETTLED: float = 10.0` — Comfortably beyond any cut this rig can be asked for, so a case that steps this long is asserting the resting state rather than a coincidence of timing.
- L21 `EPSILON: float = 0.0001`

Public API:
- L55-68 `test_a_far_plane_takes_less_of_the_camera_than_a_near_one() -> void` — The whole illusion: one camera move, and the planes come apart. The far sky must travel least, the foreground most, and the ratio between them must be the ratio…
- L73-78 `test_the_unit_row_travels_with_the_camera() -> void` — The unit row is the plane at depth 1.0, so it must take the camera move whole - a unit that lags the cut it is the subject of would read as pasted on.
- L86-91 `test_the_unit_row_is_untouched_while_the_board_rests() -> void` — The property the board depends on: however long the background has been breathing, however far the pointer has leaned it, a board nobody is cutting to is drawn…
- L96-104 `test_a_zoom_cut_returns_to_neutral() -> void` — A cut that has run its whole curve leaves nothing behind: no residual zoom, no residual offset, and `is_cutting()` false, so the next call cannot be refused as…
- L109-118 `test_settle_now_lands_the_picture_immediately() -> void` — `settle_now()` is what the battle calls the moment the board becomes aimable, so it has to land a cut in flight on the frame it is called rather than on the nex…
- L126-142 `test_a_zoom_cut_rises_holds_and_falls() -> void` — A cut is a rise, a hold and a fall. The middle of the move must be the deepest point, the corners of the curve must be at rest, and the vignette must deepen wit…
- L148-158 `test_a_cut_brings_the_point_it_was_asked_for_to_the_middle() -> void` — Aim is the whole contract of a cut: the point it is asked for has to land on the middle of the screen at the deepest part of the move, or the stage is zooming a…
- L164-175 `test_a_plane_zooms_more_the_nearer_it_is() -> void` — A cut is a dolly, not a flat scale-up: the foreground must gain more of the zoom than the sky, or every plane magnifies together and the depth the planes bought…
- L180-187 `test_a_second_cut_takes_over_from_the_first() -> void` — A cut asked for while another is still falling takes over cleanly: the rig accepts it and the new aim is the new point, which is what an Ultimate following a sk…
- L195-204 `test_shake_decays_to_rest_and_stays_bounded() -> void` — A landed hit snaps and then stops. Trauma is squared, so the shake has to be bounded by its own amplitude and be gone once the trauma has bled out - a shake tha…
- L210-225 `test_the_pointer_lean_is_clamped_and_eases_back() -> void` — The pointer lean turns the camera toward the pointer, is clamped at the screen edge (a pointer that leaves the window must not swing the stage further), and eas…
- L230-237 `test_a_still_rig_never_drifts() -> void` — Reduced motion is answered by the stage zeroing these two fields, so the rig has to rest dead still once they are zero - not merely sway more slowly.
- L243-273 `test_the_pointer_lean_begins_at_the_screen_edge() -> void` — The lean is an edge zone, not a full-screen mapping: the middle of the screen is where the units and the hand are, so a pointer resting there has to leave the p…

Private:
- L25-28 `_make_rig`
- L31-34 `_layer`
- L38-41 `_run`
- L44-47 `_is_identity`

Uses: BattleCameraRig, StageLayerDef
Used by: —
Loads: —

