<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/StageLayerDef.gd` — `class_name StageLayerDef` extends `Resource`

`82` lines · [back to the map](../../../CODEBASE_MAP.md)

> One plane of the battle stage: a texture, how strongly it separates from the camera, and where it sits before the camera moves. `depth` is the whole idea of the…

Sections: Enums · Exports · Public Methods
- L17-21 `enum Anchor` = TOP, CENTER, BOTTOM

Exports:
- L25 `texture: Texture2D`
- L28 `depth: float = 1.0` — How much of the camera's travel this plane takes. 0 is sky-at-infinity, 1.0 is the unit row, above 1.0 is foreground framing that slides past faster than the bo…
- L30 `scale_factor: float = 1.0` — The plane's own magnification of its source texture, before the camera zooms.
- L31 `anchor: Anchor = Anchor.BOTTOM`
- L33 `offset: Vector2 = Vector2.ZERO` — Pixels the plane is nudged by after anchoring and before the camera moves it.
- L34 `tint: Color = Color.WHITE`
- L37 `copies: int = 0` — Horizontal copies laid side by side. 0 asks for exactly as many as the worst-case camera travel needs, so a plane never runs out of art at the edge of a cut.
- L41 `in_front: bool = false` — Drawn over the unit row instead of behind it. A foreground plane must never be a Control: Scenes/BattleScene/BattleStage.gd draws these as Node2D so they cannot…
- L44 `nearest: bool = true` — Keep the source texture's pixels crisp instead of smoothing them at 1x-4x. Pixel-art planes want this; a painted plane wants it off.

Public API:
- L49-52 `plane_size() -> Vector2` — The plane's size in viewport pixels once `scale_factor` is applied.
- L58-68 `anchored_position(viewport: Vector2) -> Vector2` — Where the plane sits before the camera moves it, given the viewport it is drawn on. The anchor decides which edge is pinned, so a bottom-anchored row of buildin…
- L74-81 `needed_copies(viewport: Vector2, travel: float) -> int` — How many side-by-side copies the plane needs to still cover `viewport` after the camera has travelled `travel` pixels, at this plane's depth. An explicit `copie…

Uses: —
Used by: Core/Stage/BattleCameraRig.gd, Core/Stage/StageTheme.gd, GDTest/StageCameraRigTest.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

