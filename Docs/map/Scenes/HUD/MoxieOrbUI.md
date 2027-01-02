<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/MoxieOrbUI.gd` — `class_name MoxieOrbUI` extends `Control`

`677` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends Control, 3 signal(s), 1 export(s), 34 function(s)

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
- L26 `ENEMY_GLOW_CORE = Color(0.976, 0.408, 0.0, 1.0)`
- L27 `ENEMY_GLOW_MID = Color(0.96, 0.26, 0.18, 1.0)`
- L28 `ENEMY_GLOW_DEEP = Color(0.52, 0.05, 0.08, 1.0)`
- L30 `SOCKET_GROOVE_COLOR = Color(0.025, 0.032, 0.045)`
- L31 `ALLY_SOCKET_FLOOR_COLOR = Color(0.075, 0.105, 0.155)`
- L32 `ENEMY_SOCKET_FLOOR_COLOR = Color(0.115, 0.068, 0.082)`
- L34 `ALLY_CRYSTAL_CHARGING_DEEP = Color("#0A2463")`
- L35 `ALLY_CRYSTAL_CHARGING_MID = Color("#1D70E8")`
- L36 `ALLY_CRYSTAL_CHARGING_CORE = Color("#8AF0FF")`
- L38 `ALLY_CRYSTAL_READY_DEEP = Color("#1248A8")`
- L39 `ALLY_CRYSTAL_READY_MID = Color("#2ED4FF")`
- L40 `ALLY_CRYSTAL_READY_CORE = Color("#F0FFFF")`
- L42 `ENEMY_CRYSTAL_NORMAL_DEEP = Color("#420711")`
- L43 `ENEMY_CRYSTAL_NORMAL_MID = Color("#BD1928")`
- L44 `ENEMY_CRYSTAL_NORMAL_CORE = Color("#FF7A6B")`
- L46 `ENEMY_CRYSTAL_WARN_DEEP = Color("#6E0F14")`
- L47 `ENEMY_CRYSTAL_WARN_MID = Color("#FA3D22")`
- L48 `ENEMY_CRYSTAL_WARN_CORE = Color("#FFE6B8")`
- L50 `ALLY_PREVIEW_DEEP = Color("#1F4B85")`
- L51 `ALLY_PREVIEW_COLOR = Color("#8EC5F5")`
- L52 `ALLY_PREVIEW_CORE = Color("#EEFAFF")`
- L54 `ENEMY_PREVIEW_DEEP = Color("#6B222C")`
- L55 `ENEMY_PREVIEW_COLOR = Color("#E89BA0")`
- L56 `ENEMY_PREVIEW_CORE = Color("#FFF0F2")`
- L58 `ALLY_BEZEL_DEFAULT = Color(0.36, 0.44, 0.52)`
- L59 `ALLY_BEZEL_HOVER = Color(0.58, 0.70, 0.82)`
- L60 `ALLY_BEZEL_READY = Color(0.84, 0.96, 1.00)`
- L61 `ENEMY_BEZEL_DEFAULT = Color(0.42, 0.23, 0.25)`
- L62 `ENEMY_BEZEL_HOVER = Color(0.68, 0.34, 0.35)`
- L63 `ENEMY_BEZEL_WARNING = Color(1.00, 0.74, 0.58)`
- L65 `BEZEL_DEFAULT_ALPHA = 0.94`
- L67 `RING_FLOW_SPEED: float = 0.42` — The plasma's own rotation speed, matching the ring shader's shipped default.
- L70 `HOVER_READY_SCALE: float = 1.10` — Hover pops the medallion's visuals to a larger scale around their centre; the orb's own rect and scale never move, so the pointer hit box stays put under the cu…
- L71 `HOVER_SCALE: float = 1.07`
- L72 `PRESS_SCALE: float = 0.94`
- L75 `HOVER_SNAP_DURATION: float = 0.045` — Phase 1 snaps HOVER_SNAP_SHARE of the growth in HOVER_SNAP_DURATION seconds, phase 2 glides the rest over HOVER_SETTLE_DURATION, so the pop lands almost full th…
- L76 `HOVER_SNAP_SHARE: float = 0.75`
- L77 `HOVER_SETTLE_DURATION: float = 0.22`
- L78 `HOVER_PRESS_DURATION: float = 0.06`
- L79 `HOVER_EXIT_DURATION: float = 0.14`
- L81 `HOVER_BLEND_RATE: float = 26.0` — How fast the ring's hover glow ramps, in blend units per second.

Exports:
- L83 `ready_glow_preset: OutlineGlow.Preset = OutlineGlow.Preset.RUNETERRA_BLUE`

State:
- L85 `unit: Unit`
- L86 `badge_code: String = "A1"`
- L87 `interactable: bool = true`
- L89 `_visual_root: Control`
- L90 `_visual_scale: float = 1.0`
- L91 `_hover_anim: float = 0.0`
- L92 `_hover_time: float = 0.0`
- L93 `_press_anim: float = 0.0`
- L95 `_orb_bounds: Control`
- L96 `_glow: OutlineGlow`
- L97 `_glow_active: bool = false`
- L98 `_glow_is_ally: bool = true`
- L99 `_has_cached_ally_colors: bool = false`
- L100 `_enemy_colors_applied: bool = false`
- L101 `_ally_glow_core: Color`
- L102 `_ally_glow_mid: Color`
- L103 `_ally_glow_deep: Color`
- L105 `_portrait_rect: ColorRect`
- L106 `_portrait_mat: ShaderMaterial`
- L107 `_has_portrait: bool = false`
- L109 `_ring_rect: ColorRect`
- L110 `_ring_mat: ShaderMaterial`
- L112 `_display_moxie: float = 0.0`
- L113 `_ready_blend: float = 0.0`
- L114 `_hover_blend: float = 0.0`
- L115 `_preview_gain: int = 0`
- L116 `_was_dead: bool = false`
- L117 `_is_hovered: bool = false`
- L118 `_is_pressed: bool = false`
- L119 `_burst_timer: float = 0.0`
- L120 `_anim_time: float = 0.0`

Public API:
- L225-248 `bind_unit(p_unit: Unit, p_badge_code: String, p_portrait: Texture2D = null) -> void`
- L251-278 `set_portrait(tex: Texture2D = null) -> void`
- L281-287 `set_preview_gain(amount: int) -> void`
- L290-294 `set_interactable(enabled: bool) -> void`
- L297-301 `play_cast_burst() -> void`
- L307-319 `refresh_accessibility() -> void` — Repaints the motion this orb owns from the accessibility profile: a reduced-motion player gets a still ring and no cast ripple, so a gauge that fills on screen…

Private:
- L123-132 `_init`
- L135-139 `_ready`
- L142-148 `_build_visual_root`
- L151-156 `_build_glow_node`
- L159-170 `_build_portrait_node`
- L173-186 `_build_ring_node`
- L189-203 `_notification`
- L206-222 `_layout_subrects`
- L322-329 `_on_unit_moxie_changed`
- L332-333 `_can_click_cast`
- L336-342 `_should_show_glow`
- L345-400 `_sync_ring_shader`
- L403-437 `_sync_glow`
- L440-441 `_update_cursor`
- L444-459 `_gui_input`
- L462-496 `_process`
- L499-519 `_step_motion`
- L522-558 `_step_hover_scale`
- L561-571 `_hover_pop`
- L574-578 `_apply_visual_transform`
- L581-584 `_visual_transform`
- L587-611 `_draw`
- L614-626 `_draw_cast_ripple`
- L628-639 `_draw_monogram_fallback`
- L641-650 `_draw_bezels`
- L653-664 `_bezel_color`
- L667-670 `_bezel_alpha`
- L674-675 `_tint`

Uses: AccessibilityProfile, OutlineGlow, Unit
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleOverlayControllerTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/MoxieOrbHoverTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/UiInteractionDriver.gd
Loads: res://Scenes/HUD/MoxieOrbPortrait.gdshader, res://Scenes/HUD/MoxieOrbRing.gdshader, res://Scenes/BattleScene/Assets/icon.svg

