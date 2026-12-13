<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/OutlineGlow.gd` — `class_name OutlineGlow` extends `ColorRect`

`261` lines · [back to the map](../../../CODEBASE_MAP.md)

> outer light border with scrolling sub-surface energy texture.
- L5-9 `enum Preset` = RUNETERRA_BLUE

Constants:
- L11 `GLOW_SHADER: Shader = preload(`
- L14 `GROUP_GLOW_SHADER: Shader = preload(`
- L25 `FADE_IN_TIME: float = 0.14` — How long the glow takes to bloom in and to fade out.
- L26 `FADE_OUT_TIME: float = 0.12`
- L28 `FLOW_SPEED: float = 0.20` — The scrolling energy texture's speed, matching both glow shaders' shipped default.

State:
- L18 `_shared_flow_tex: NoiseTexture2D`
- L19 `_silhouette_mipmap_cache: Dictionary[Variant, Texture2D] = {}`
- L21 `glow_bleed: float = 15.0`
- L22 `frame_corner_radius: float = 8.0`
- L30 `_mat: ShaderMaterial`
- L31 `_canvas_group: CanvasGroup`
- L32 `_fade_tween: Tween`
- L33 `_active: bool = false`

Public API:
- L39-51 `static attach_to(target_control: Control, p_corner_radius: float = 8.0, p_bleed: float = 15.0) -> OutlineGlow` — A glow framed around `target_control`. Attaching is what knows the control, so the attach call also owns the resize link: the glow follows the frame it was hung…
- L69-82 `bind_canvas_group(group: CanvasGroup) -> void`
- L88-93 `refresh_motion() -> void` — Freezes the scrolling energy texture for a reduced-motion player and restores it for everyone else. Colour and intensity are untouched: the glow still says what…
- L141-167 `set_active(enabled: bool, preset: Preset = Preset.RUNETERRA_BLUE) -> void`
- L170-183 `apply_preset(preset: Preset) -> void`
- L186-188 `set_custom_flow_texture(tex: Texture2D) -> void`
- L249-260 `set_silhouette(tex: Texture2D) -> void`

Private:
- L54-66 `_init`
- L96-110 `_ready`
- L113-116 `_exit_tree`
- L119-123 `_apply_group_active_margins`
- L126-133 `_on_fade_out_finished`
- L136-138 `_sync_size`
- L191-193 `_set_intensity`
- L196-201 `_get_intensity`
- L204-220 `_ensure_shared_resources`
- L223-246 `_ensure_mipmapped_silhouette`

Uses: AccessibilityProfile
Used by: GDTest/CardUITest.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/CardAnimator.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/EndTurnButton.gd, Scenes/HUD/MoxieOrbUI.gd
Loads: res://Scenes/HUD/OutlineGlow.gdshader, res://Scenes/HUD/OutlineGlowGroup.gdshader

