<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/SpinePortrait.gd` — `class_name SpinePortrait` extends `Control`

`636` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends Control, 3 signal(s), 28 export(s), 37 function(s)

Sections: Helper methods
- L82-86 `enum ActionBeat` = REACTION, transformation, buff preparation, etc. ATTACK

Signals:
- L4 `action_finished(anim_name: StringName)`
- L5 `action_started(anim_name: StringName)`
- L10 `action_lead_reached(anim_name: StringName)` — Emitted once per lead-armed action when the caller may hand control to the next actor, i.e. the action played far enough to overlap with it. It also fires when…

Constants:
- L12 `FALLBACK_ICON: Texture2D`
- L13 `PORTRAIT_SHADER: Shader`
- L14 `BASE_TRACK: int = 0`
- L15 `ACTION_COMPLETION_GRACE: float = 0.25`
- L16 `FALLBACK_ACTION_DURATION: float = 2.0`

Exports:
- L18 `skeleton_data: Resource`
- L20 `anim_idle: StringName = &"idle"`
- L21 `anim_sleep: StringName = &"sleep"`
- L22 `anim_born: StringName = &"born"`
- L23 `anim_change: StringName = &"change"`
- L24 `anim_die: StringName = &"die"`
- L25 `anim_freeze: StringName = &"freeze"`
- L26 `anim_giddy: StringName = &"giddy"`
- L27 `anim_hit: StringName = &"hit"`
- L28 `anim_idle_special: StringName = &"idle_special1"`
- L29 `anim_posture: StringName = &"posture"`
- L30 `anim_skill1: StringName = &"skill1"`
- L31 `anim_skill1_1: StringName = &"skill1_1"`
- L32 `anim_skill1_2: StringName = &"skill1_2"`
- L33 `anim_skill2_1: StringName = &"skill2_1"`
- L34 `anim_unique: StringName = &"unique"`
- L35 `anim_unique_1: StringName = &"unique_1"`
- L38 `source_art_bounds: Vector2 = Vector2(220.0, 420.0)`
- L39 `viewport_fill: float = 0.96`
- L40 `bottom_padding: float = 2.0`
- L41 `horizontal_offset: float = 0.0`
- L44 `bloom_intensity: float = 1.0`
- L45 `bloom_threshold: float = 0.35`
- L46 `bloom_tint: float = 0.0`
- L48 `hdr_bloom: bool = false` — Enable only if a WorldEnvironment glow + HDR 2D is set up (see below).
- L50 `bloom_debug_view: int = 0` — 0 normal, 1 R, 2 G, 3 B, 4 mask
- L53 `hit_reaction_delay: float = 0.35`
- L54 `death_animation_delay: float = 0.35`

State:
- L56 `_canvas_group: CanvasGroup`
- L57 `_spine: Node2D`
- L58 `_animation_state: Object`
- L59 `_material: ShaderMaterial`
- L60 `_fallback: TextureRect`
- L61 `_facing_left: bool = false`
- L62 `_dead: bool = false`
- L64 `_action_queue: Array[Dictionary] = []`
- L65 `_action_running: bool = false`
- L66 `_action_pump_scheduled: bool = false`
- L67 `_active_action: StringName = &""`
- L68 `_next_action_order: int = 0`
- L69 `_action_watchdog: float = 0.0`
- L71 `_action_lead: float = 0.0`
- L75 `_action_lead_armed: bool = false`
- L77 `_hit_cancel_token: int = 0`
- L79 `_pending_hit_delay: float = -1.0`
- L80 `_pending_death_delay: float = -1.0`

Public API:
- L122-125 `set_skeleton_data(new_data: Resource) -> void` — Dynamically update the skeleton data (e.g., if assigned at runtime)
- L136-138 `configure_from_unit(_display_name: String, is_enemy: bool) -> void`
- L140-142 `set_hit_flash(strength: float) -> void`
- L149-182 `request_action(anim_name: StringName, beat: ActionBeat = ActionBeat.ATTACK, lead_seconds: float = -1.0) -> bool` — Requests an animation without immediately interrupting another action. Lower beat values play first. Requests with the same beat remain FIFO. fires. -1 (default…
- L185-190 `play_hit(delay: float = -1.0) -> void`
- L207-208 `play_skill(skill_index: int, rank: int = 0) -> void`
- L216-226 `play_skill_and_wait(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — Plays a skill action and waits for the caller's turn to continue. waits for the whole animation plus its blend back to idle, which is what the player's own turn…
- L237-240 `static lead_wait_seconds(duration: float, lead_fraction: float) -> float` — Seconds the caller waits before the next actor may start, for an action that lasts `duration` and an overlap request of `lead_fraction`. -1.0 means "wait for th…
- L248-254 `play_ultimate_and_wait() -> void`
- L345-355 `has_animation(anim_name: StringName) -> bool` — Check if the current skeleton actually has the animation
- L359-368 `play_animation(anim_name: StringName, loop: bool = false) -> void` — Plays a one-shot by default, then automatically returns to idle. Pass loop = true for persistent states such as sleep, freeze, or giddy.
- L421-439 `set_dead(value: bool) -> void`
- L610-615 `is_skill_animation(anim_name: StringName) -> bool` — True for animations where the character leaves its idle spot.
- L617-620 `get_intro_duration() -> float` — How long the spawn animation lasts. UnitUI fades its HUD in after this.
- L623-624 `get_canvas_group() -> CanvasGroup`

Private:
- L88-92 `_ready`
- L94-120 `_process`
- L127-134 `_reload_spine`
- L192-194 `_schedule_delayed_hit`
- L195-206 `_get_skill_anim`
- L242-246 `_get_ultimate_anim`
- L255-260 `_schedule_action_pump`
- L263-295 `_pump_action_queue`
- L298-320 `_on_spine_animation_completed`
- L323-343 `_clear_action_queue`
- L371-405 `_play_base_animation`
- L407-418 `_play_death_animation`
- L441-442 `_schedule_delayed_death`
- L445-463 `_tick_pending_delays`
- L465-510 `_create_spine_sprite`
- L513-528 `_create_material`
- L531-543 `_fit_sprite`
- L546-560 `_show_fallback`
- L561-581 `_get_animation_duration`
- L584-597 `_finish_active_action`
- L602-607 `_emit_action_lead`
- L627-634 `_ensure_canvas_group`

Uses: —
Used by: GDTest/EnemyTurnOverlapTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/SpinePortrait.gdshader

