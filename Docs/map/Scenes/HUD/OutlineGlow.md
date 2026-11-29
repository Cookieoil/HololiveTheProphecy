<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/OutlineGlow.gd` — `class_name OutlineGlow` extends `ColorRect`

`235` lines · [back to the map](../../../CODEBASE_MAP.md)

> outer light border with scrolling sub-surface energy texture.
- L5-9 `enum Preset` = RUNETERRA_BLUE

Constants:
- L11 `GLOW_SHADER: Shader = preload(`
- L14 `GROUP_GLOW_SHADER: Shader = preload(`

State:
- L18 `_shared_flow_tex: NoiseTexture2D`
- L19 `_silhouette_mipmap_cache: Dictionary[Variant, Texture2D] = {}`
- L21 `glow_bleed: float = 15.0`
- L22 `frame_corner_radius: float = 8.0`
- L24 `_mat: ShaderMaterial`
- L25 `_canvas_group: CanvasGroup`
- L26 `_fade_tween: Tween`
- L27 `_active: bool = false`

Public API:
- L33-45 `static attach_to(target_control: Control, p_corner_radius: float = 8.0, p_bleed: float = 15.0) -> OutlineGlow` — A glow framed around `target_control`. Attaching is what knows the control, so the attach call also owns the resize link: the glow follows the frame it was hung…
- L62-74 `bind_canvas_group(group: CanvasGroup) -> void`
- L123-145 `set_active(enabled: bool, preset: Preset = Preset.RUNETERRA_BLUE) -> void`
- L148-161 `apply_preset(preset: Preset) -> void`
- L164-166 `set_custom_flow_texture(tex: Texture2D) -> void`
- L223-234 `set_silhouette(tex: Texture2D) -> void`

Private:
- L48-59 `_init`
- L77-91 `_ready`
- L94-97 `_exit_tree`
- L100-105 `_apply_group_active_margins`
- L108-115 `_on_fade_out_finished`
- L118-120 `_sync_size`
- L169-171 `_set_intensity`
- L174-179 `_get_intensity`
- L182-198 `_ensure_shared_resources`
- L201-220 `_ensure_mipmapped_silhouette`

Uses: —
Used by: GDTest/CardUITest.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/CardAnimator.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/MoxieOrbUI.gd
Loads: res://Scenes/HUD/OutlineGlow.gdshader, res://Scenes/HUD/OutlineGlowGroup.gdshader

