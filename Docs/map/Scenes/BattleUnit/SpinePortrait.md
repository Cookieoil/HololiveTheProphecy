<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/SpinePortrait.gd` — `class_name SpinePortrait` extends `Control`

`775` lines · [back to the map](../../../CODEBASE_MAP.md)

> A unit's Spine portrait, plus the queue that plays its actions in beat order. Timing has two owners. `Engine.time_scale` belongs to the harness (a headless test…

Sections: Helper methods
- L111-115 `enum ActionBeat` = REACTION, transformation, buff preparation, etc. ATTACK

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
- L31 `FALLBACK_SKILL_SECONDS: float = 0.6` — Seconds a beat lasts when the skeleton cannot play the clip, either because the unit has no rig yet or because the rig does not carry that animation. The stage…
- L32 `FALLBACK_ULTIMATE_SECONDS: float = 1.08`
- L36 `FALLBACK_PUNCH_SCALE: float = 0.06` — How far a fallback beat throws the placeholder art: a wind-up squash, a strike, then rest. Skipped for reduced motion, and the whole envelope rides the beat's o…
- L37 `FALLBACK_PUNCH_LIFT: float = 7.0`

Exports:
- L39 `skeleton_data: Resource`
- L41 `anim_idle: StringName = &"idle"`
- L42 `anim_sleep: StringName = &"sleep"`
- L43 `anim_born: StringName = &"born"`
- L44 `anim_change: StringName = &"change"`
- L45 `anim_die: StringName = &"die"`
- L46 `anim_freeze: StringName = &"freeze"`
- L47 `anim_giddy: StringName = &"giddy"`
- L48 `anim_hit: StringName = &"hit"`
- L49 `anim_idle_special: StringName = &"idle_special1"`
- L50 `anim_posture: StringName = &"posture"`
- L51 `anim_skill1: StringName = &"skill1"`
- L52 `anim_skill1_1: StringName = &"skill1_1"`
- L53 `anim_skill1_2: StringName = &"skill1_2"`
- L54 `anim_skill2_1: StringName = &"skill2_1"`
- L55 `anim_unique: StringName = &"unique"`
- L56 `anim_unique_1: StringName = &"unique_1"`
- L59 `source_art_bounds: Vector2 = Vector2(220.0, 420.0)`
- L60 `viewport_fill: float = 0.96`
- L61 `bottom_padding: float = 2.0`
- L62 `horizontal_offset: float = 0.0`
- L65 `bloom_intensity: float = 1.0`
- L66 `bloom_threshold: float = 0.35`
- L67 `bloom_tint: float = 0.0`
- L69 `hdr_bloom: bool = false` — Enable only if a WorldEnvironment glow + HDR 2D is set up (see below).
- L71 `bloom_debug_view: int = 0` — 0 normal, 1 R, 2 G, 3 B, 4 mask
- L74 `hit_reaction_delay: float = 0.35`
- L75 `death_animation_delay: float = 0.35`

State:
- L77 `_canvas_group: CanvasGroup`
- L78 `_spine: Node2D`
- L79 `_animation_state: Object`
- L80 `_material: ShaderMaterial`
- L81 `_fallback: TextureRect`
- L82 `_facing_left: bool = false`
- L83 `_dead: bool = false`
- L85 `_action_queue: Array[Dictionary] = []`
- L86 `_action_running: bool = false`
- L87 `_action_pump_scheduled: bool = false`
- L88 `_active_action: StringName = &""`
- L89 `_next_action_order: int = 0`
- L90 `_action_watchdog: float = 0.0`
- L92 `_action_lead: float = 0.0`
- L96 `_action_lead_armed: bool = false`
- L98 `_fallback_running: bool = false`
- L99 `_fallback_name: StringName = &""`
- L100 `_fallback_left: float = 0.0`
- L101 `_fallback_length: float = 0.0`
- L102 `_fallback_lead: float = 0.0`
- L103 `_fallback_lead_armed: bool = false`
- L105 `_hit_cancel_token: int = 0`
- L107 `_pending_hit_delay: float = -1.0`
- L108 `_pending_death_delay: float = -1.0`
- L109 `_applied_speed: float = -1.0`

Public API:
- L154-157 `set_skeleton_data(new_data: Resource) -> void` — Dynamically update the skeleton data (e.g., if assigned at runtime)
- L168-170 `configure_from_unit(_display_name: String, is_enemy: bool) -> void`
- L172-174 `set_hit_flash(strength: float) -> void`
- L181-214 `request_action(anim_name: StringName, beat: ActionBeat = ActionBeat.ATTACK, lead_seconds: float = -1.0) -> bool` — Requests an animation without immediately interrupting another action. Lower beat values play first. Requests with the same beat remain FIFO. fires. -1 (default…
- L217-222 `play_hit(delay: float = -1.0) -> void`
- L239-240 `play_skill(skill_index: int, rank: int = 0) -> void`
- L248-260 `play_skill_and_wait(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — Plays a skill action and waits for the caller's turn to continue. waits for the whole animation plus its blend back to idle, which is what the player's own turn…
- L266-269 `static lead_wait_seconds(duration: float, lead_fraction: float) -> float` — Seconds the caller waits before the next actor may start, for an action lasting `duration` with an overlap request of `lead_fraction`. -1.0 means "wait for the…
- L346-355 `play_ultimate_and_wait() -> void`
- L362-366 `skill_animation_duration(skill_index: int, rank: int = 0) -> float` — Seconds the animation a skill cast would play lasts. The stage measures its camera move against this, so the shot is a share of the action instead of a length o…
- L371-376 `ultimate_animation_duration() -> float` — Seconds the Ultimate animation lasts, or the fallback beat's length when this skeleton has none.
- L470-480 `has_animation(anim_name: StringName) -> bool` — Check if the current skeleton actually has the animation
- L484-493 `play_animation(anim_name: StringName, loop: bool = false) -> void` — Plays a one-shot by default, then automatically returns to idle. Pass loop = true for persistent states such as sleep, freeze, or giddy.
- L546-564 `set_dead(value: bool) -> void`
- L749-754 `is_skill_animation(anim_name: StringName) -> bool` — True for animations where the character leaves its idle spot.
- L756-759 `get_intro_duration() -> float` — How long the spawn animation lasts. UnitUI fades its HUD in after this.
- L762-763 `get_canvas_group() -> CanvasGroup`

Private:
- L117-121 `_ready`
- L123-152 `_process`
- L159-166 `_reload_spine`
- L224-226 `_schedule_delayed_hit`
- L227-238 `_get_skill_anim`
- L271-281 `_request_fallback_action`
- L284-296 `_advance_fallback_action`
- L299-307 `_finish_fallback_action`
- L310-324 `_punch_fallback`
- L327-336 `_reset_fallback`
- L340-344 `_get_ultimate_anim`
- L377-382 `_schedule_action_pump`
- L385-417 `_pump_action_queue`
- L420-442 `_on_spine_animation_completed`
- L445-468 `_clear_action_queue`
- L496-530 `_play_base_animation`
- L532-543 `_play_death_animation`
- L566-567 `_schedule_delayed_death`
- L570-588 `_tick_pending_delays`
- L591-600 `_sync_animation_speed`
- L603-649 `_create_spine_sprite`
- L652-667 `_create_material`
- L670-682 `_fit_sprite`
- L685-699 `_show_fallback`
- L700-720 `_get_animation_duration`
- L723-736 `_finish_active_action`
- L741-746 `_emit_action_lead`
- L766-773 `_ensure_canvas_group`

Uses: AccessibilityProfile, BattleSpeedProfile
Used by: GDTest/EnemyTurnOverlapTest.gd, GDTest/SpinePortraitFallbackTest.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleUnit/UnitUI.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/SpinePortrait.gdshader

