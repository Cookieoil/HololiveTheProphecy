<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/SpinePortrait.gd` — `class_name SpinePortrait` extends `Control`

`663` lines · [back to the map](../../../CODEBASE_MAP.md)

> A unit's Spine portrait, plus the queue that plays its actions in beat order. Timing has two owners. `Engine.time_scale` belongs to the harness (a headless test…

Sections: Helper methods
- L93-97 `enum ActionBeat` = REACTION, transformation, buff preparation, etc. ATTACK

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

Exports:
- L28 `skeleton_data: Resource`
- L30 `anim_idle: StringName = &"idle"`
- L31 `anim_sleep: StringName = &"sleep"`
- L32 `anim_born: StringName = &"born"`
- L33 `anim_change: StringName = &"change"`
- L34 `anim_die: StringName = &"die"`
- L35 `anim_freeze: StringName = &"freeze"`
- L36 `anim_giddy: StringName = &"giddy"`
- L37 `anim_hit: StringName = &"hit"`
- L38 `anim_idle_special: StringName = &"idle_special1"`
- L39 `anim_posture: StringName = &"posture"`
- L40 `anim_skill1: StringName = &"skill1"`
- L41 `anim_skill1_1: StringName = &"skill1_1"`
- L42 `anim_skill1_2: StringName = &"skill1_2"`
- L43 `anim_skill2_1: StringName = &"skill2_1"`
- L44 `anim_unique: StringName = &"unique"`
- L45 `anim_unique_1: StringName = &"unique_1"`
- L48 `source_art_bounds: Vector2 = Vector2(220.0, 420.0)`
- L49 `viewport_fill: float = 0.96`
- L50 `bottom_padding: float = 2.0`
- L51 `horizontal_offset: float = 0.0`
- L54 `bloom_intensity: float = 1.0`
- L55 `bloom_threshold: float = 0.35`
- L56 `bloom_tint: float = 0.0`
- L58 `hdr_bloom: bool = false` — Enable only if a WorldEnvironment glow + HDR 2D is set up (see below).
- L60 `bloom_debug_view: int = 0` — 0 normal, 1 R, 2 G, 3 B, 4 mask
- L63 `hit_reaction_delay: float = 0.35`
- L64 `death_animation_delay: float = 0.35`

State:
- L66 `_canvas_group: CanvasGroup`
- L67 `_spine: Node2D`
- L68 `_animation_state: Object`
- L69 `_material: ShaderMaterial`
- L70 `_fallback: TextureRect`
- L71 `_facing_left: bool = false`
- L72 `_dead: bool = false`
- L74 `_action_queue: Array[Dictionary] = []`
- L75 `_action_running: bool = false`
- L76 `_action_pump_scheduled: bool = false`
- L77 `_active_action: StringName = &""`
- L78 `_next_action_order: int = 0`
- L79 `_action_watchdog: float = 0.0`
- L81 `_action_lead: float = 0.0`
- L85 `_action_lead_armed: bool = false`
- L87 `_hit_cancel_token: int = 0`
- L89 `_pending_hit_delay: float = -1.0`
- L90 `_pending_death_delay: float = -1.0`
- L91 `_applied_speed: float = -1.0`

Public API:
- L135-138 `set_skeleton_data(new_data: Resource) -> void` — Dynamically update the skeleton data (e.g., if assigned at runtime)
- L149-151 `configure_from_unit(_display_name: String, is_enemy: bool) -> void`
- L153-155 `set_hit_flash(strength: float) -> void`
- L162-195 `request_action(anim_name: StringName, beat: ActionBeat = ActionBeat.ATTACK, lead_seconds: float = -1.0) -> bool` — Requests an animation without immediately interrupting another action. Lower beat values play first. Requests with the same beat remain FIFO. fires. -1 (default…
- L198-203 `play_hit(delay: float = -1.0) -> void`
- L220-221 `play_skill(skill_index: int, rank: int = 0) -> void`
- L229-239 `play_skill_and_wait(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — Plays a skill action and waits for the caller's turn to continue. waits for the whole animation plus its blend back to idle, which is what the player's own turn…
- L250-253 `static lead_wait_seconds(duration: float, lead_fraction: float) -> float` — Seconds the caller waits before the next actor may start, for an action that lasts `duration` and an overlap request of `lead_fraction`. -1.0 means "wait for th…
- L261-267 `play_ultimate_and_wait() -> void`
- L358-368 `has_animation(anim_name: StringName) -> bool` — Check if the current skeleton actually has the animation
- L372-381 `play_animation(anim_name: StringName, loop: bool = false) -> void` — Plays a one-shot by default, then automatically returns to idle. Pass loop = true for persistent states such as sleep, freeze, or giddy.
- L434-452 `set_dead(value: bool) -> void`
- L637-642 `is_skill_animation(anim_name: StringName) -> bool` — True for animations where the character leaves its idle spot.
- L644-647 `get_intro_duration() -> float` — How long the spawn animation lasts. UnitUI fades its HUD in after this.
- L650-651 `get_canvas_group() -> CanvasGroup`

Private:
- L99-103 `_ready`
- L105-133 `_process`
- L140-147 `_reload_spine`
- L205-207 `_schedule_delayed_hit`
- L208-219 `_get_skill_anim`
- L255-259 `_get_ultimate_anim`
- L268-273 `_schedule_action_pump`
- L276-308 `_pump_action_queue`
- L311-333 `_on_spine_animation_completed`
- L336-356 `_clear_action_queue`
- L384-418 `_play_base_animation`
- L420-431 `_play_death_animation`
- L454-455 `_schedule_delayed_death`
- L458-476 `_tick_pending_delays`
- L479-488 `_sync_animation_speed`
- L491-537 `_create_spine_sprite`
- L540-555 `_create_material`
- L558-570 `_fit_sprite`
- L573-587 `_show_fallback`
- L588-608 `_get_animation_duration`
- L611-624 `_finish_active_action`
- L629-634 `_emit_action_lead`
- L654-661 `_ensure_canvas_group`

Uses: BattleSpeedProfile
Used by: GDTest/EnemyTurnOverlapTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/SpinePortrait.gdshader

