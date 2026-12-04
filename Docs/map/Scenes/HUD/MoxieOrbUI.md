<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/MoxieOrbUI.gd` — `class_name MoxieOrbUI` extends `Control`

`602` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends Control, 3 signal(s), 1 export(s), 30 function(s)

Sections: Helper Methods

Signals:
- L4 `orb_activated(unit: Unit)`
- L5 `orb_hover_started(orb: MoxieOrbUI, unit: Unit)`
- L6 `orb_hover_ended(orb: MoxieOrbUI, unit: Unit)`

Constants:
- L8 `ORB_SCALE: float = 1.3`
- L10 `MEDALLION_SIZE = Vector2(64.0, 64.0) * ORB_SCALE`
- L11 `ORB_RADIUS: float = 25.5 * ORB_SCALE`
- L12 `INNER_RADIUS: float = 18.0 * ORB_SCALE`
- L13 `ORB_GLOW_BLEED: float = 13.0 * ORB_SCALE`
- L14 `SEGMENT_DIVIDERS: int`
- L16 `PORTRAIT_SHADER: Shader = preload(`
- L19 `RING_SHADER: Shader = preload(`
- L22 `PLACEHOLDER_PORTRAIT: Texture2D = preload(`
- L27 `ENEMY_GLOW_CORE = Color(0.976, 0.408, 0.0, 1.0)`
- L28 `ENEMY_GLOW_MID = Color(0.96, 0.26, 0.18, 1.0)`
- L29 `ENEMY_GLOW_DEEP = Color(0.52, 0.05, 0.08, 1.0)`
- L31 `SOCKET_GROOVE_COLOR = Color(0.025, 0.032, 0.045)`
- L32 `ALLY_SOCKET_FLOOR_COLOR = Color(0.075, 0.105, 0.155)`
- L33 `ENEMY_SOCKET_FLOOR_COLOR = Color(0.115, 0.068, 0.082)`
- L35 `ALLY_CRYSTAL_CHARGING_DEEP = Color("#0A2463")`
- L36 `ALLY_CRYSTAL_CHARGING_MID = Color("#1D70E8")`
- L37 `ALLY_CRYSTAL_CHARGING_CORE = Color("#8AF0FF")`
- L39 `ALLY_CRYSTAL_READY_DEEP = Color("#1248A8")`
- L40 `ALLY_CRYSTAL_READY_MID = Color("#2ED4FF")`
- L41 `ALLY_CRYSTAL_READY_CORE = Color("#F0FFFF")`
- L43 `ENEMY_CRYSTAL_NORMAL_DEEP = Color("#420711")`
- L44 `ENEMY_CRYSTAL_NORMAL_MID = Color("#BD1928")`
- L45 `ENEMY_CRYSTAL_NORMAL_CORE = Color("#FF7A6B")`
- L47 `ENEMY_CRYSTAL_WARN_DEEP = Color("#6E0F14")`
- L48 `ENEMY_CRYSTAL_WARN_MID = Color("#FA3D22")`
- L49 `ENEMY_CRYSTAL_WARN_CORE = Color("#FFE6B8")`
- L51 `ALLY_PREVIEW_DEEP = Color("#1F4B85")`
- L52 `ALLY_PREVIEW_COLOR = Color("#8EC5F5")`
- L53 `ALLY_PREVIEW_CORE = Color("#EEFAFF")`
- L55 `ENEMY_PREVIEW_DEEP = Color("#6B222C")`
- L56 `ENEMY_PREVIEW_COLOR = Color("#E89BA0")`
- L57 `ENEMY_PREVIEW_CORE = Color("#FFF0F2")`
- L60 `ALLY_BEZEL_DEFAULT = Color(0.36, 0.44, 0.52)`
- L61 `ALLY_BEZEL_HOVER = Color(0.58, 0.70, 0.82)`
- L62 `ALLY_BEZEL_READY = Color(0.84, 0.96, 1.00)`
- L63 `ENEMY_BEZEL_DEFAULT = Color(0.42, 0.23, 0.25)`
- L64 `ENEMY_BEZEL_HOVER = Color(0.68, 0.34, 0.35)`
- L65 `ENEMY_BEZEL_WARNING = Color(1.00, 0.74, 0.58)`
- L67 `BEZEL_DEFAULT_ALPHA = 0.94`
- L69 `RING_FLOW_SPEED: float = 0.42` — The plasma's own rotation speed, matching the ring shader's shipped default.

Exports:
- L71 `ready_glow_preset: OutlineGlow.Preset = OutlineGlow.Preset.RUNETERRA_BLUE`

State:
- L73 `unit: Unit`
- L74 `badge_code: String = "A1"`
- L75 `interactable: bool = true`
- L77 `_orb_bounds: Control`
- L78 `_glow: OutlineGlow`
- L79 `_glow_active: bool = false`
- L80 `_glow_is_ally: bool = true`
- L81 `_has_cached_ally_colors: bool = false`
- L82 `_enemy_colors_applied: bool = false`
- L83 `_ally_glow_core: Color`
- L84 `_ally_glow_mid: Color`
- L85 `_ally_glow_deep: Color`
- L87 `_portrait_rect: ColorRect`
- L88 `_portrait_mat: ShaderMaterial`
- L89 `_has_portrait: bool = false`
- L91 `_ring_rect: ColorRect`
- L92 `_ring_mat: ShaderMaterial`
- L94 `_display_moxie: float = 0.0`
- L95 `_ready_blend: float = 0.0`
- L96 `_hover_blend: float = 0.0`
- L97 `_preview_gain: int = 0`
- L98 `_was_dead: bool = false`
- L99 `_is_hovered: bool = false`
- L100 `_is_pressed: bool = false`
- L101 `_burst_timer: float = 0.0`
- L102 `_anim_time: float = 0.0`

Public API:
- L195-218 `bind_unit(p_unit: Unit, p_badge_code: String, p_portrait: Texture2D = null) -> void`
- L221-248 `set_portrait(tex: Texture2D = null) -> void`
- L251-257 `set_preview_gain(amount: int) -> void`
- L260-264 `set_interactable(enabled: bool) -> void`
- L267-271 `play_cast_burst() -> void`
- L277-283 `refresh_accessibility() -> void` — Repaints the motion this orb owns from the accessibility profile: a reduced-motion player gets a still ring and no cast ripple, so a gauge that fills on screen…

Private:
- L105-114 `_init`
- L117-121 `_ready`
- L124-129 `_build_glow_node`
- L132-143 `_build_portrait_node`
- L146-159 `_build_ring_node`
- L162-176 `_notification`
- L179-192 `_layout_subrects`
- L286-297 `_on_unit_moxie_changed`
- L300-301 `_can_click_cast`
- L304-310 `_should_show_glow`
- L313-368 `_sync_ring_shader`
- L371-405 `_sync_glow`
- L408-409 `_update_cursor`
- L412-427 `_gui_input`
- L430-468 `_process`
- L471-491 `_step_motion`
- L494-503 `_next_scale`
- L506-531 `_draw`
- L534-546 `_draw_cast_ripple`
- L551-562 `_draw_monogram_fallback`
- L564-573 `_draw_bezels`
- L578-589 `_bezel_color`
- L592-595 `_bezel_alpha`
- L599-600 `_tint`

Uses: AccessibilityProfile, OutlineGlow, Unit
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/HUD/MoxieOrbPortrait.gdshader, res://Scenes/HUD/MoxieOrbRing.gdshader, res://Scenes/BattleScene/Assets/icon.svg

