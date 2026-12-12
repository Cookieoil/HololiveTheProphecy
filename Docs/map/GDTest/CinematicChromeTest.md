<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CinematicChromeTest.gd` — `class_name CinematicChromeTest` extends `GdUnitTestSuite`

`103` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the chrome that steps back while the cinema frame is closed (Scenes/BattleScene/CinematicChrome.gd): that it arrives and leaves with the bars instead of o…

Sections: Constants · Helpers · The curve · Handing the chrome back

Constants:
- L12 `EPSILON: float = 0.00001`

Public API:
- L27-36 `test_the_chrome_is_opaque_at_rest_and_gone_at_a_full_frame() -> void` — At rest the board is exactly opaque - that is the frame a player aims at - and at a full frame the chrome is gone, so an Ultimate is watched with nothing of the…
- L41-51 `test_a_part_closed_frame_only_ghosts_the_chrome() -> void` — A frame that is only part closed ghosts the chrome rather than hiding it, so a long shot still reads as the same board the player was looking at.
- L57-69 `test_every_move_closes_far_enough_to_step_the_chrome_back() -> void` — Every move the choreography can ask for has to close far enough that the chrome is a ghost or gone by its deepest beat: a skill the HUD sits on top of reads as…
- L76-89 `test_handing_the_chrome_back_stops_the_writes() -> void` — The result cutscene fades the rails on its own tween. Once the chrome is handed back the stage must not write to it again, or the two fades fight and the rails…
- L93-101 `test_binding_skips_duplicates_and_freed_nodes() -> void` — Binding the same node twice may not double-write, and a freed node may not be written at all.

Private:
- L16-20 `_controls`

Uses: CameraChoreography, CameraCue, CinematicChrome
Used by: —
Loads: —

