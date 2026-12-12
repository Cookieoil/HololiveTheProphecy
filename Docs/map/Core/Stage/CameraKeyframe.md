<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/CameraKeyframe.gd` — `class_name CameraKeyframe` extends `RefCounted`

`56` lines · [back to the map](../../../CODEBASE_MAP.md)

> One resolved pose a camera shot travels to: where the picture sits, how close the camera is, how dark the corners go, and how long the move and the beat last in…

Sections: Public Variables · Public Methods

State:
- L15 `offset: Vector2 = Vector2.ZERO` — Where the picture is drawn at this pose, in viewport pixels.
- L17 `zoom: float = 1.0` — Magnification at this pose, 1.0 at rest.
- L19 `vignette: float = 0.0` — How far the corners darken, 0 at rest.
- L21 `travel: float = 0.0` — Seconds the move into this pose takes.
- L23 `hold: float = 0.0` — Seconds the pose is held before the next beat begins.
- L24 `ease: CameraCue.Ease = CameraCue.Ease.GLIDE`

Public API:
- L28-43 `static make(p_offset: Vector2, p_zoom: float, p_vignette: float, p_travel: float, p_hold: float, p_ease: CameraCue.Ease = CameraCue.Ease.GLIDE) -> CameraKeyframe`
- L47-48 `duration() -> float` — Seconds this beat takes, move and hold together.
- L52-54 `is_rest() -> bool` — Whether this pose is the resting state the board is authored at.

Uses: CameraCue
Used by: Core/Stage/BattleCameraRig.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

