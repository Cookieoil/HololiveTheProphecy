<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/CameraCue.gd` — `class_name CameraCue` extends `RefCounted`

`73` lines · [back to the map](../../../CODEBASE_MAP.md)

> One beat of a camera shot, written the way a director thinks about it: which part of the board is in frame, how close the camera comes, and how long the move an…

Sections: Enums · Public Variables · Public Methods
- L15-21 `enum Zone` = CASTER, averaged. SELF_ROW, unfocused. Every shot ends on this one.
- L25-28 `enum Ease` = ARRIVE, then eases for the rest. The wind-up into a pose. GLIDE, and the ease home.

State:
- L32 `zone: Zone = Zone.CASTER`
- L34 `zoom: float = 1.08` — Magnification at this beat, 1.0 at rest.
- L36 `vignette: float = 0.35` — How far the corners darken here, 0 at rest. Scaled by the theme's `focus_dim`.
- L38 `travel_share: float = 0.22` — Share of the animation the move into this beat takes.
- L40 `hold_share: float = 0.2` — Share of the animation the beat is held for.
- L41 `ease: Ease = Ease.GLIDE`
- L45 `letterbox: float = 0.0` — How far the cinema bars close over the picture here, 0 at rest and 1 for a full frame. The stage draws them as a feathered gradient with the picture behind it f…

Public API:
- L49-66 `static make(p_zone: Zone, p_zoom: float, p_vignette: float, p_travel_share: float, p_hold_share: float, p_ease: Ease = Ease.GLIDE, p_letterbox: float = 0.0) -> CameraCue`
- L70-71 `share() -> float` — Share of the animation this beat consumes, move and hold together.

Uses: —
Used by: Core/Stage/BattleCameraRig.gd, Core/Stage/CameraChoreography.gd, Core/Stage/CameraKeyframe.gd, GDTest/CameraChoreographyTest.gd, GDTest/CinematicChromeTest.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

