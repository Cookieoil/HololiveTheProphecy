<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/StageTheme.gd` — `class_name StageTheme` extends `Resource`

`60` lines · [back to the map](../../../CODEBASE_MAP.md)

> The set of parallax planes a battle stage is built from, plus the atmosphere laid over them: the mist between the far planes and the unit row, and the vignette…

Sections: Exports · Public Methods

Exports:
- L15 `layers: Array[StageLayerDef] = []` — The planes, drawn in this order. Front planes (`in_front`) are pulled out and drawn over the unit row instead, so the list reads back to front either way.
- L18 `clear_color: Color = Color(0.11, 0.12, 0.14, 1.0)` — The colour the stage clears to before the first plane is drawn. Matches the flat backdrop the battle shipped with, so a theme that fails to load still looks del…
- L21 `mist_color: Color = Color(0.62, 0.56, 0.72, 1.0)` — Drifting haze drawn between the far planes and the unit row, which is what stops the planes reading as one flat cut-out.
- L22 `mist_strength: float = 0.16`
- L23 `vignette_color: Color = Color(0.03, 0.02, 0.05, 1.0)`
- L24 `vignette_strength: float = 0.46`
- L27 `focus_dim: float = 0.24` — How much darker the corners go while a zoom cut is holding, so the caster reads against the stage instead of drowning in it.
- L30 `letterbox_strength: float = 0.92` — How opaque the cinema bars get at full openness. Below 1.0 the picture stays faintly visible through them, which reads as a frame rather than as a curtain.
- L32 `letterbox_depth: float = 0.16` — How much of the height each bar covers at full openness.
- L35 `letterbox_feather: float = 0.13` — How softly a bar's inner edge falls away, as a share of the height. A short feather reads as a black rectangle; a long one is the gradient the frame is drawn fo…
- L37 `letterbox_blur: float = 10.0` — How far the picture behind the gradient is frosted, in screen pixels.
- L40 `letterbox_color: Color = Color(0.012, 0.012, 0.02, 1.0)` — The bars' own colour: near-black rather than a clipped black, so they still read on an OLED panel and beside the stage's own vignette.

Public API:
- L45-50 `back_layers() -> Array[StageLayerDef]` — The planes drawn behind the unit row.
- L54-59 `front_layers() -> Array[StageLayerDef]` — The planes drawn over the unit row, in list order.

Uses: StageLayerDef
Used by: GDTest/StageCameraRigTest.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

