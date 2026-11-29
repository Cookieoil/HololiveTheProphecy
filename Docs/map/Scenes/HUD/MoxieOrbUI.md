<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/MoxieOrbUI.gd` — `class_name MoxieOrbUI` extends `Control`

`628` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends Control, 3 signal(s), 1 export(s), 28 function(s)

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
- L69 `ALLY_SPARK_HALO = Color(0.14, 0.72, 1.00)`
- L70 `ALLY_SPARK_MID = Color(0.68, 0.95, 1.00)`
- L71 `ALLY_SPARK_CORE = Color(0.95, 0.99, 1.00)`
- L73 `ENEMY_SPARK_HALO = Color(0.98, 0.26, 0.16)`
- L74 `ENEMY_SPARK_MID = Color(1.00, 0.68, 0.44)`
- L75 `ENEMY_SPARK_CORE = Color(1.00, 0.96, 0.90)`
- L77 `PREVIEW_SPARK_HALO_DARKEN = 0.18`
- L78 `PREVIEW_SPARK_MID_LIGHTEN = 0.28`
- L79 `PREVIEW_SPARK_CORE = Color(0.97, 0.99, 1.00)`
- L81 `SPARK_HALO_ALPHA = 0.45`
- L82 `SPARK_MID_ALPHA = 0.88`
- L83 `SPARK_HALO_RADIUS = 5.6 * ORB_SCALE`
- L84 `SPARK_MID_RADIUS = 3.1 * ORB_SCALE`
- L85 `SPARK_CORE_RADIUS = 1.5 * ORB_SCALE`
- L86 `SPARK_PULSE_BASE = 0.85`
- L87 `SPARK_PULSE_AMP = 0.15`
- L88 `SPARK_PULSE_SPEED = 5.0`

Exports:
- L90 `ready_glow_preset: OutlineGlow.Preset = OutlineGlow.Preset.RUNETERRA_BLUE`

State:
- L92 `unit: Unit`
- L93 `badge_code: String = "A1"`
- L94 `interactable: bool = true`
- L96 `_orb_bounds: Control`
- L97 `_glow: OutlineGlow`
- L98 `_glow_active: bool = false`
- L99 `_glow_is_ally: bool = true`
- L100 `_has_cached_ally_colors: bool = false`
- L101 `_enemy_colors_applied: bool = false`
- L102 `_ally_glow_core: Color`
- L103 `_ally_glow_mid: Color`
- L104 `_ally_glow_deep: Color`
- L106 `_portrait_rect: ColorRect`
- L107 `_portrait_mat: ShaderMaterial`
- L108 `_has_portrait: bool = false`
- L110 `_ring_rect: ColorRect`
- L111 `_ring_mat: ShaderMaterial`
- L113 `_display_moxie: float = 0.0`
- L114 `_ready_blend: float = 0.0`
- L115 `_hover_blend: float = 0.0`
- L116 `_preview_gain: int = 0`
- L117 `_was_dead: bool = false`
- L118 `_is_hovered: bool = false`
- L119 `_is_pressed: bool = false`
- L120 `_burst_timer: float = 0.0`
- L121 `_anim_time: float = 0.0`

Public API:
- L214-237 `bind_unit(p_unit: Unit, p_badge_code: String, p_portrait: Texture2D = null) -> void`
- L240-267 `set_portrait(tex: Texture2D = null) -> void`
- L270-276 `set_preview_gain(amount: int) -> void`
- L279-283 `set_interactable(enabled: bool) -> void`
- L286-288 `play_cast_burst() -> void`

Private:
- L124-133 `_init`
- L136-140 `_ready`
- L143-148 `_build_glow_node`
- L151-162 `_build_portrait_node`
- L165-178 `_build_ring_node`
- L181-195 `_notification`
- L198-211 `_layout_subrects`
- L291-302 `_on_unit_moxie_changed`
- L305-306 `_can_click_cast`
- L309-315 `_should_show_glow`
- L318-369 `_sync_ring_shader`
- L372-406 `_sync_glow`
- L409-410 `_update_cursor`
- L413-428 `_gui_input`
- L431-486 `_process`
- L489-516 `_draw`
- L519-531 `_draw_cast_ripple`
- L536-547 `_draw_monogram_fallback`
- L549-558 `_draw_bezels`
- L563-574 `_bezel_color`
- L577-580 `_bezel_alpha`
- L587-622 `_draw_spark_flare`
- L625-626 `_tint`

Uses: OutlineGlow, Unit
Used by: GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/HUD/MoxieOrbPortrait.gdshader, res://Scenes/HUD/MoxieOrbRing.gdshader, res://Scenes/BattleScene/Assets/icon.svg

