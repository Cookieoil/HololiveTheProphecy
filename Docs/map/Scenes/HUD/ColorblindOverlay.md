<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ColorblindOverlay.gd` — `class_name ColorblindOverlay` extends `CanvasLayer`

`70` lines · [back to the map](../../../CODEBASE_MAP.md)

> Full-screen colour-blind correction, drawn above every other layer. The filter is a screen-space shader on a ColorRect that ignores the pointer, so the board un…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L13 `LAYER_INDEX: int = UiLayers.COLORBLIND_FILTER` — Above the settings window (25), the result cutscene (30) and the consent gate (35), so the correction covers every screen the player can be looking at.
- L14 `FILTER_SHADER: Shader`
- L15 `MODE_PARAMETER: StringName = &"mode"`
- L16 `INTENSITY_PARAMETER: StringName = &"intensity"`

State:
- L21 `filter: ColorRect` — The rectangle carrying the shader, exposed so a test can read its material back.
- L25 `_material: ShaderMaterial`
- L26 `_back_buffer: BackBufferCopy`

Public API:
- L40-45 `apply(mode: int, intensity: float) -> void` — Turns the correction on or off and sets how strongly it is mixed in. A mode of 0 or an intensity of 0 hides the layer entirely.
- L49-50 `is_active() -> bool` — True while the correction is being drawn.

Private:
- L30-34 `_init`
- L54-68 `_build`

Uses: UiLayers
Used by: GDTest/ColorblindOverlayTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: res://Shaders/ColorblindFilter.gdshader

