<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/SpinePortrait.gd` — `class_name SpinePortrait` extends `Control`

`740` lines · [back to the map](../../../CODEBASE_MAP.md)

> A unit's Spine portrait, plus the queue that plays its actions in beat order. Timing has two owners. `Engine.time_scale` belongs to the harness (a headless test…

Sections: Helper methods
- L109-113 `enum ActionBeat` = REACTION, transformation, buff preparation, etc. ATTACK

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
- L35 `FALLBACK_SKILL_SECONDS: float = 0.5` — Seconds a beat lasts when the skeleton cannot play the clip, either because the unit has no rig yet or because the rig does not carry that animation - one per i…
- L36 `FALLBACK_MERGED_SECONDS: float = 1.35`
- L37 `FALLBACK_SIGNATURE_SECONDS: float = 1.95`
- L38 `FALLBACK_ULTIMATE_SECONDS: float = 2.55`

Exports:
- L40 `skeleton_data: Resource`
- L42 `anim_idle: StringName = &"idle"`
- L43 `anim_sleep: StringName = &"sleep"`
- L44 `anim_born: StringName = &"born"`
- L45 `anim_change: StringName = &"change"`
- L46 `anim_die: StringName = &"die"`
- L47 `anim_freeze: StringName = &"freeze"`
- L48 `anim_giddy: StringName = &"giddy"`
- L49 `anim_hit: StringName = &"hit"`
- L50 `anim_idle_special: StringName = &"idle_special1"`
- L51 `anim_posture: StringName = &"posture"`
- L52 `anim_skill1: StringName = &"skill1"`
- L53 `anim_skill1_1: StringName = &"skill1_1"`
- L54 `anim_skill1_2: StringName = &"skill1_2"`
- L55 `anim_skill2_1: StringName = &"skill2_1"`
- L56 `anim_unique: StringName = &"unique"`
- L57 `anim_unique_1: StringName = &"unique_1"`
- L60 `source_art_bounds: Vector2 = Vector2(220.0, 420.0)`
- L61 `viewport_fill: float = 0.96`
- L62 `bottom_padding: float = 2.0`
- L63 `horizontal_offset: float = 0.0`
- L66 `bloom_intensity: float = 1.0`
- L67 `bloom_threshold: float = 0.35`
- L68 `bloom_tint: float = 0.0`
- L70 `hdr_bloom: bool = false` — Enable only if a WorldEnvironment glow + HDR 2D is set up (see below).
- L72 `bloom_debug_view: int = 0` — 0 normal, 1 R, 2 G, 3 B, 4 mask
- L75 `hit_reaction_delay: float = 0.35`
- L76 `death_animation_delay: float = 0.35`

State:
- L78 `_canvas_group: CanvasGroup`
- L79 `_spine: Node2D`
- L80 `_animation_state: Object`
- L81 `_material: ShaderMaterial`
- L82 `_fallback: TextureRect`
- L83 `_facing_left: bool = false`
- L84 `_dead: bool = false`
- L86 `_action_queue: Array[Dictionary] = []`
- L87 `_action_running: bool = false`
- L88 `_action_pump_scheduled: bool = false`
- L89 `_active_action: StringName = &""`
- L90 `_next_action_order: int = 0`
- L91 `_action_watchdog: float = 0.0`
- L93 `_action_lead: float = 0.0`
- L94 `_action_lead_armed: bool = false`
- L96 `_fallback_running: bool = false`
- L97 `_fallback_name: StringName = &""`
- L98 `_fallback_left: float = 0.0`
- L99 `_fallback_length: float = 0.0`
- L100 `_fallback_lead: float = 0.0`
- L101 `_fallback_lead_armed: bool = false`
- L103 `_hit_cancel_token: int = 0`
- L105 `_pending_hit_delay: float = -1.0`
- L106 `_pending_death_delay: float = -1.0`
- L107 `_applied_speed: float = -1.0`

Public API:
- L150-153 `set_skeleton_data(new_data: Resource) -> void` — Dynamically update the skeleton data (e.g., if assigned at runtime)
- L164-166 `configure_from_unit(_display_name: String, is_enemy: bool) -> void`
- L168-170 `set_hit_flash(strength: float) -> void`
- L177-210 `request_action(anim_name: StringName, beat: ActionBeat = ActionBeat.ATTACK, lead_seconds: float = -1.0) -> bool` — Requests an animation without immediately interrupting another action. Lower beat values play first. Requests with the same beat remain FIFO. fires. -1 (default…
- L213-218 `play_hit(delay: float = -1.0) -> void`
- L235-236 `play_skill(skill_index: int, rank: int = 0) -> void`
- L244-256 `play_skill_and_wait(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — Plays a skill action and waits for the caller's turn to continue. waits for the whole animation plus its blend back to idle, which is what the player's own turn…
- L262-265 `static lead_wait_seconds(duration: float, lead_fraction: float) -> float` — Seconds the caller waits before the next actor may start, for an action lasting `duration` with an overlap request of `lead_fraction`. -1.0 means "wait for the…
- L319-328 `play_ultimate_and_wait() -> void`
- L337-341 `skill_animation_duration(skill_index: int, rank: int = 0) -> float` — Seconds the animation a skill cast would play lasts. The stage measures its camera move against this, so the shot is a share of the action instead of a length o…
- L348-355 `static fallback_skill_seconds(rank: int) -> float` — Seconds a rig-less skill beat lasts at `rank`, which is also the length the stage sizes the camera move to. Static so a caller can ask without a portrait in han…
- L360-365 `ultimate_animation_duration() -> float` — Seconds the Ultimate animation lasts, or the fallback beat's length when this skeleton has none.
- L456-465 `has_animation(anim_name: StringName) -> bool` — Check if the current skeleton actually has the animation
- L469-476 `play_animation(anim_name: StringName, loop: bool = false) -> void` — Plays a one-shot by default, then automatically returns to idle. Pass loop = true for persistent states such as sleep, freeze, or giddy.
- L521-537 `set_dead(value: bool) -> void`
- L714-719 `is_skill_animation(anim_name: StringName) -> bool` — True for animations where the character leaves its idle spot.
- L721-724 `get_intro_duration() -> float` — How long the spawn animation lasts. UnitUI fades its HUD in after this.
- L727-728 `get_canvas_group() -> CanvasGroup`

Private:
- L115-119 `_ready`
- L121-148 `_process`
- L155-162 `_reload_spine`
- L220-222 `_schedule_delayed_hit`
- L223-234 `_get_skill_anim`
- L267-277 `_request_fallback_action`
- L280-290 `_advance_fallback_action`
- L293-301 `_finish_fallback_action`
- L304-310 `_reset_fallback`
- L313-317 `_get_ultimate_anim`
- L366-371 `_schedule_action_pump`
- L374-404 `_pump_action_queue`
- L407-428 `_on_spine_animation_completed`
- L431-454 `_clear_action_queue`
- L479-507 `_play_base_animation`
- L509-518 `_play_death_animation`
- L539-540 `_schedule_delayed_death`
- L543-559 `_tick_pending_delays`
- L562-571 `_sync_animation_speed`
- L574-618 `_create_spine_sprite`
- L621-636 `_create_material`
- L639-651 `_fit_sprite`
- L654-668 `_show_fallback`
- L669-689 `_get_animation_duration`
- L692-703 `_finish_active_action`
- L706-711 `_emit_action_lead`
- L731-738 `_ensure_canvas_group`

Uses: BattleSpeedProfile
Used by: GDTest/EnemyTurnOverlapTest.gd, GDTest/SpinePortraitFallbackTest.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleUnit/UnitUI.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/SpinePortrait.gdshader

