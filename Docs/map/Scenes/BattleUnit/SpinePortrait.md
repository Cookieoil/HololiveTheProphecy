<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/SpinePortrait.gd` — `class_name SpinePortrait` extends `Control`

`799` lines · [back to the map](../../../CODEBASE_MAP.md)

> A unit's Spine portrait, plus the queue that plays its actions in beat order. Timing has two owners. `Engine.time_scale` belongs to the harness (a headless test…

Sections: Helper methods
- L117-121 `enum ActionBeat` = REACTION, transformation, buff preparation, etc. ATTACK

Signals:
- L14 `action_finished(anim_name: StringName)`
- L15 `action_started(anim_name: StringName)`
- L20 `action_lead_reached(anim_name: StringName)` — Emitted once per lead-armed action when the caller may hand control to the next actor, i.e. the action played far enough to overlap with it. It also fires when…

Constants:
- L22 `FALLBACK_ICON: Texture2D`
- L23 `PORTRAIT_SHADER: Shader`
- L24 `BASE_TRACK: int = 0`
- L25 `ACTION_COMPLETION_GRACE: float = 0.25`
- L26 `FALLBACK_ACTION_DURATION: float = 2.0`
- L33 `FALLBACK_SKILL_SECONDS: float = 0.5` — Seconds a beat lasts when the skeleton cannot play the clip, either because the unit has no rig yet or because the rig does not carry that animation - one per i…
- L34 `FALLBACK_MERGED_SECONDS: float = 0.95`
- L35 `FALLBACK_SIGNATURE_SECONDS: float = 1.4`
- L36 `FALLBACK_ULTIMATE_SECONDS: float = 1.85`
- L41 `FALLBACK_PUNCH_SCALE: float = 0.06` — How far a fallback beat throws the placeholder art: a wind-up squash, a strike, then rest. Skipped for reduced motion, and the whole envelope rides the beat's o…
- L42 `FALLBACK_PUNCH_LIFT: float = 7.0`
- L43 `FALLBACK_PUNCH_EMPHASIS_MAX: float = 2.4`

Exports:
- L45 `skeleton_data: Resource`
- L47 `anim_idle: StringName = &"idle"`
- L48 `anim_sleep: StringName = &"sleep"`
- L49 `anim_born: StringName = &"born"`
- L50 `anim_change: StringName = &"change"`
- L51 `anim_die: StringName = &"die"`
- L52 `anim_freeze: StringName = &"freeze"`
- L53 `anim_giddy: StringName = &"giddy"`
- L54 `anim_hit: StringName = &"hit"`
- L55 `anim_idle_special: StringName = &"idle_special1"`
- L56 `anim_posture: StringName = &"posture"`
- L57 `anim_skill1: StringName = &"skill1"`
- L58 `anim_skill1_1: StringName = &"skill1_1"`
- L59 `anim_skill1_2: StringName = &"skill1_2"`
- L60 `anim_skill2_1: StringName = &"skill2_1"`
- L61 `anim_unique: StringName = &"unique"`
- L62 `anim_unique_1: StringName = &"unique_1"`
- L65 `source_art_bounds: Vector2 = Vector2(220.0, 420.0)`
- L66 `viewport_fill: float = 0.96`
- L67 `bottom_padding: float = 2.0`
- L68 `horizontal_offset: float = 0.0`
- L71 `bloom_intensity: float = 1.0`
- L72 `bloom_threshold: float = 0.35`
- L73 `bloom_tint: float = 0.0`
- L75 `hdr_bloom: bool = false` — Enable only if a WorldEnvironment glow + HDR 2D is set up (see below).
- L77 `bloom_debug_view: int = 0` — 0 normal, 1 R, 2 G, 3 B, 4 mask
- L80 `hit_reaction_delay: float = 0.35`
- L81 `death_animation_delay: float = 0.35`

State:
- L83 `_canvas_group: CanvasGroup`
- L84 `_spine: Node2D`
- L85 `_animation_state: Object`
- L86 `_material: ShaderMaterial`
- L87 `_fallback: TextureRect`
- L88 `_facing_left: bool = false`
- L89 `_dead: bool = false`
- L91 `_action_queue: Array[Dictionary] = []`
- L92 `_action_running: bool = false`
- L93 `_action_pump_scheduled: bool = false`
- L94 `_active_action: StringName = &""`
- L95 `_next_action_order: int = 0`
- L96 `_action_watchdog: float = 0.0`
- L98 `_action_lead: float = 0.0`
- L102 `_action_lead_armed: bool = false`
- L104 `_fallback_running: bool = false`
- L105 `_fallback_name: StringName = &""`
- L106 `_fallback_left: float = 0.0`
- L107 `_fallback_length: float = 0.0`
- L108 `_fallback_lead: float = 0.0`
- L109 `_fallback_lead_armed: bool = false`
- L111 `_hit_cancel_token: int = 0`
- L113 `_pending_hit_delay: float = -1.0`
- L114 `_pending_death_delay: float = -1.0`
- L115 `_applied_speed: float = -1.0`

Public API:
- L160-163 `set_skeleton_data(new_data: Resource) -> void` — Dynamically update the skeleton data (e.g., if assigned at runtime)
- L174-176 `configure_from_unit(_display_name: String, is_enemy: bool) -> void`
- L178-180 `set_hit_flash(strength: float) -> void`
- L187-220 `request_action(anim_name: StringName, beat: ActionBeat = ActionBeat.ATTACK, lead_seconds: float = -1.0) -> bool` — Requests an animation without immediately interrupting another action. Lower beat values play first. Requests with the same beat remain FIFO. fires. -1 (default…
- L223-228 `play_hit(delay: float = -1.0) -> void`
- L245-246 `play_skill(skill_index: int, rank: int = 0) -> void`
- L254-266 `play_skill_and_wait(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — Plays a skill action and waits for the caller's turn to continue. waits for the whole animation plus its blend back to idle, which is what the player's own turn…
- L272-275 `static lead_wait_seconds(duration: float, lead_fraction: float) -> float` — Seconds the caller waits before the next actor may start, for an action lasting `duration` with an overlap request of `lead_fraction`. -1.0 means "wait for the…
- L354-363 `play_ultimate_and_wait() -> void`
- L372-376 `skill_animation_duration(skill_index: int, rank: int = 0) -> float` — Seconds the animation a skill cast would play lasts. The stage measures its camera move against this, so the shot is a share of the action instead of a length o…
- L383-390 `static fallback_skill_seconds(rank: int) -> float` — Seconds a rig-less skill beat lasts at `rank`, which is also the length the stage sizes the camera move to. Static so a caller can ask without a portrait in han…
- L395-400 `ultimate_animation_duration() -> float` — Seconds the Ultimate animation lasts, or the fallback beat's length when this skeleton has none.
- L494-504 `has_animation(anim_name: StringName) -> bool` — Check if the current skeleton actually has the animation
- L508-517 `play_animation(anim_name: StringName, loop: bool = false) -> void` — Plays a one-shot by default, then automatically returns to idle. Pass loop = true for persistent states such as sleep, freeze, or giddy.
- L570-588 `set_dead(value: bool) -> void`
- L773-778 `is_skill_animation(anim_name: StringName) -> bool` — True for animations where the character leaves its idle spot.
- L780-783 `get_intro_duration() -> float` — How long the spawn animation lasts. UnitUI fades its HUD in after this.
- L786-787 `get_canvas_group() -> CanvasGroup`

Private:
- L123-127 `_ready`
- L129-158 `_process`
- L165-172 `_reload_spine`
- L230-232 `_schedule_delayed_hit`
- L233-244 `_get_skill_anim`
- L277-287 `_request_fallback_action`
- L290-302 `_advance_fallback_action`
- L305-313 `_finish_fallback_action`
- L316-332 `_punch_fallback`
- L335-344 `_reset_fallback`
- L348-352 `_get_ultimate_anim`
- L401-406 `_schedule_action_pump`
- L409-441 `_pump_action_queue`
- L444-466 `_on_spine_animation_completed`
- L469-492 `_clear_action_queue`
- L520-554 `_play_base_animation`
- L556-567 `_play_death_animation`
- L590-591 `_schedule_delayed_death`
- L594-612 `_tick_pending_delays`
- L615-624 `_sync_animation_speed`
- L627-673 `_create_spine_sprite`
- L676-691 `_create_material`
- L694-706 `_fit_sprite`
- L709-723 `_show_fallback`
- L724-744 `_get_animation_duration`
- L747-760 `_finish_active_action`
- L765-770 `_emit_action_lead`
- L790-797 `_ensure_canvas_group`

Uses: AccessibilityProfile, BattleSpeedProfile
Used by: GDTest/EnemyTurnOverlapTest.gd, GDTest/SpinePortraitFallbackTest.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleUnit/UnitUI.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/SpinePortrait.gdshader

