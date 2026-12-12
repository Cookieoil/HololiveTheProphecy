<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/SpinePortrait.gd` — `class_name SpinePortrait` extends `Control`

`769` lines · [back to the map](../../../CODEBASE_MAP.md)

> A unit's Spine portrait, plus the queue that plays its actions in beat order. Timing has two owners. `Engine.time_scale` belongs to the harness (a headless test…

Sections: Helper methods
- L112-116 `enum ActionBeat` = REACTION, transformation, buff preparation, etc. ATTACK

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
- L97 `_action_lead_armed: bool = false`
- L99 `_fallback_running: bool = false`
- L100 `_fallback_name: StringName = &""`
- L101 `_fallback_left: float = 0.0`
- L102 `_fallback_length: float = 0.0`
- L103 `_fallback_lead: float = 0.0`
- L104 `_fallback_lead_armed: bool = false`
- L106 `_hit_cancel_token: int = 0`
- L108 `_pending_hit_delay: float = -1.0`
- L109 `_pending_death_delay: float = -1.0`
- L110 `_applied_speed: float = -1.0`

Public API:
- L155-158 `set_skeleton_data(new_data: Resource) -> void` — Dynamically update the skeleton data (e.g., if assigned at runtime)
- L169-171 `configure_from_unit(_display_name: String, is_enemy: bool) -> void`
- L173-175 `set_hit_flash(strength: float) -> void`
- L182-215 `request_action(anim_name: StringName, beat: ActionBeat = ActionBeat.ATTACK, lead_seconds: float = -1.0) -> bool` — Requests an animation without immediately interrupting another action. Lower beat values play first. Requests with the same beat remain FIFO. fires. -1 (default…
- L218-223 `play_hit(delay: float = -1.0) -> void`
- L240-241 `play_skill(skill_index: int, rank: int = 0) -> void`
- L249-261 `play_skill_and_wait(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — Plays a skill action and waits for the caller's turn to continue. waits for the whole animation plus its blend back to idle, which is what the player's own turn…
- L267-270 `static lead_wait_seconds(duration: float, lead_fraction: float) -> float` — Seconds the caller waits before the next actor may start, for an action lasting `duration` with an overlap request of `lead_fraction`. -1.0 means "wait for the…
- L324-333 `play_ultimate_and_wait() -> void`
- L342-346 `skill_animation_duration(skill_index: int, rank: int = 0) -> float` — Seconds the animation a skill cast would play lasts. The stage measures its camera move against this, so the shot is a share of the action instead of a length o…
- L353-360 `static fallback_skill_seconds(rank: int) -> float` — Seconds a rig-less skill beat lasts at `rank`, which is also the length the stage sizes the camera move to. Static so a caller can ask without a portrait in han…
- L365-370 `ultimate_animation_duration() -> float` — Seconds the Ultimate animation lasts, or the fallback beat's length when this skeleton has none.
- L464-474 `has_animation(anim_name: StringName) -> bool` — Check if the current skeleton actually has the animation
- L478-487 `play_animation(anim_name: StringName, loop: bool = false) -> void` — Plays a one-shot by default, then automatically returns to idle. Pass loop = true for persistent states such as sleep, freeze, or giddy.
- L540-558 `set_dead(value: bool) -> void`
- L743-748 `is_skill_animation(anim_name: StringName) -> bool` — True for animations where the character leaves its idle spot.
- L750-753 `get_intro_duration() -> float` — How long the spawn animation lasts. UnitUI fades its HUD in after this.
- L756-757 `get_canvas_group() -> CanvasGroup`

Private:
- L118-122 `_ready`
- L124-153 `_process`
- L160-167 `_reload_spine`
- L225-227 `_schedule_delayed_hit`
- L228-239 `_get_skill_anim`
- L272-282 `_request_fallback_action`
- L285-295 `_advance_fallback_action`
- L298-306 `_finish_fallback_action`
- L309-315 `_reset_fallback`
- L318-322 `_get_ultimate_anim`
- L371-376 `_schedule_action_pump`
- L379-411 `_pump_action_queue`
- L414-436 `_on_spine_animation_completed`
- L439-462 `_clear_action_queue`
- L490-524 `_play_base_animation`
- L526-537 `_play_death_animation`
- L560-561 `_schedule_delayed_death`
- L564-582 `_tick_pending_delays`
- L585-594 `_sync_animation_speed`
- L597-643 `_create_spine_sprite`
- L646-661 `_create_material`
- L664-676 `_fit_sprite`
- L679-693 `_show_fallback`
- L694-714 `_get_animation_duration`
- L717-730 `_finish_active_action`
- L735-740 `_emit_action_lead`
- L760-767 `_ensure_canvas_group`

Uses: BattleSpeedProfile
Used by: GDTest/EnemyTurnOverlapTest.gd, GDTest/SpinePortraitFallbackTest.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleUnit/UnitUI.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/SpinePortrait.gdshader

