<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/SpinePortrait.gd` — `class_name SpinePortrait` extends `Control`

`767` lines · [back to the map](../../../CODEBASE_MAP.md)

> A unit's Spine portrait, plus the queue that plays its actions in beat order. Timing has two owners. `Engine.time_scale` belongs to the harness (a headless test…

Sections: Helper methods
- L110-114 `enum ActionBeat` = REACTION, transformation, buff preparation, etc. ATTACK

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

Exports:
- L38 `skeleton_data: Resource`
- L40 `anim_idle: StringName = &"idle"`
- L41 `anim_sleep: StringName = &"sleep"`
- L42 `anim_born: StringName = &"born"`
- L43 `anim_change: StringName = &"change"`
- L44 `anim_die: StringName = &"die"`
- L45 `anim_freeze: StringName = &"freeze"`
- L46 `anim_giddy: StringName = &"giddy"`
- L47 `anim_hit: StringName = &"hit"`
- L48 `anim_idle_special: StringName = &"idle_special1"`
- L49 `anim_posture: StringName = &"posture"`
- L50 `anim_skill1: StringName = &"skill1"`
- L51 `anim_skill1_1: StringName = &"skill1_1"`
- L52 `anim_skill1_2: StringName = &"skill1_2"`
- L53 `anim_skill2_1: StringName = &"skill2_1"`
- L54 `anim_unique: StringName = &"unique"`
- L55 `anim_unique_1: StringName = &"unique_1"`
- L58 `source_art_bounds: Vector2 = Vector2(220.0, 420.0)`
- L59 `viewport_fill: float = 0.96`
- L60 `bottom_padding: float = 2.0`
- L61 `horizontal_offset: float = 0.0`
- L64 `bloom_intensity: float = 1.0`
- L65 `bloom_threshold: float = 0.35`
- L66 `bloom_tint: float = 0.0`
- L68 `hdr_bloom: bool = false` — Enable only if a WorldEnvironment glow + HDR 2D is set up (see below).
- L70 `bloom_debug_view: int = 0` — 0 normal, 1 R, 2 G, 3 B, 4 mask
- L73 `hit_reaction_delay: float = 0.35`
- L74 `death_animation_delay: float = 0.35`

State:
- L76 `_canvas_group: CanvasGroup`
- L77 `_spine: Node2D`
- L78 `_animation_state: Object`
- L79 `_material: ShaderMaterial`
- L80 `_fallback: TextureRect`
- L81 `_facing_left: bool = false`
- L82 `_dead: bool = false`
- L84 `_action_queue: Array[Dictionary] = []`
- L85 `_action_running: bool = false`
- L86 `_action_pump_scheduled: bool = false`
- L87 `_active_action: StringName = &""`
- L88 `_next_action_order: int = 0`
- L89 `_action_watchdog: float = 0.0`
- L91 `_action_lead: float = 0.0`
- L95 `_action_lead_armed: bool = false`
- L97 `_fallback_running: bool = false`
- L98 `_fallback_name: StringName = &""`
- L99 `_fallback_left: float = 0.0`
- L100 `_fallback_length: float = 0.0`
- L101 `_fallback_lead: float = 0.0`
- L102 `_fallback_lead_armed: bool = false`
- L104 `_hit_cancel_token: int = 0`
- L106 `_pending_hit_delay: float = -1.0`
- L107 `_pending_death_delay: float = -1.0`
- L108 `_applied_speed: float = -1.0`

Public API:
- L153-156 `set_skeleton_data(new_data: Resource) -> void` — Dynamically update the skeleton data (e.g., if assigned at runtime)
- L167-169 `configure_from_unit(_display_name: String, is_enemy: bool) -> void`
- L171-173 `set_hit_flash(strength: float) -> void`
- L180-213 `request_action(anim_name: StringName, beat: ActionBeat = ActionBeat.ATTACK, lead_seconds: float = -1.0) -> bool` — Requests an animation without immediately interrupting another action. Lower beat values play first. Requests with the same beat remain FIFO. fires. -1 (default…
- L216-221 `play_hit(delay: float = -1.0) -> void`
- L238-239 `play_skill(skill_index: int, rank: int = 0) -> void`
- L247-259 `play_skill_and_wait(skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — Plays a skill action and waits for the caller's turn to continue. waits for the whole animation plus its blend back to idle, which is what the player's own turn…
- L265-268 `static lead_wait_seconds(duration: float, lead_fraction: float) -> float` — Seconds the caller waits before the next actor may start, for an action lasting `duration` with an overlap request of `lead_fraction`. -1.0 means "wait for the…
- L322-331 `play_ultimate_and_wait() -> void`
- L340-344 `skill_animation_duration(skill_index: int, rank: int = 0) -> float` — Seconds the animation a skill cast would play lasts. The stage measures its camera move against this, so the shot is a share of the action instead of a length o…
- L351-358 `static fallback_skill_seconds(rank: int) -> float` — Seconds a rig-less skill beat lasts at `rank`, which is also the length the stage sizes the camera move to. Static so a caller can ask without a portrait in han…
- L363-368 `ultimate_animation_duration() -> float` — Seconds the Ultimate animation lasts, or the fallback beat's length when this skeleton has none.
- L462-472 `has_animation(anim_name: StringName) -> bool` — Check if the current skeleton actually has the animation
- L476-485 `play_animation(anim_name: StringName, loop: bool = false) -> void` — Plays a one-shot by default, then automatically returns to idle. Pass loop = true for persistent states such as sleep, freeze, or giddy.
- L538-556 `set_dead(value: bool) -> void`
- L741-746 `is_skill_animation(anim_name: StringName) -> bool` — True for animations where the character leaves its idle spot.
- L748-751 `get_intro_duration() -> float` — How long the spawn animation lasts. UnitUI fades its HUD in after this.
- L754-755 `get_canvas_group() -> CanvasGroup`

Private:
- L116-120 `_ready`
- L122-151 `_process`
- L158-165 `_reload_spine`
- L223-225 `_schedule_delayed_hit`
- L226-237 `_get_skill_anim`
- L270-280 `_request_fallback_action`
- L283-293 `_advance_fallback_action`
- L296-304 `_finish_fallback_action`
- L307-313 `_reset_fallback`
- L316-320 `_get_ultimate_anim`
- L369-374 `_schedule_action_pump`
- L377-409 `_pump_action_queue`
- L412-434 `_on_spine_animation_completed`
- L437-460 `_clear_action_queue`
- L488-522 `_play_base_animation`
- L524-535 `_play_death_animation`
- L558-559 `_schedule_delayed_death`
- L562-580 `_tick_pending_delays`
- L583-592 `_sync_animation_speed`
- L595-641 `_create_spine_sprite`
- L644-659 `_create_material`
- L662-674 `_fit_sprite`
- L677-691 `_show_fallback`
- L692-712 `_get_animation_duration`
- L715-728 `_finish_active_action`
- L733-738 `_emit_action_lead`
- L758-765 `_ensure_canvas_group`

Uses: BattleSpeedProfile
Used by: GDTest/EnemyTurnOverlapTest.gd, GDTest/SpinePortraitFallbackTest.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleUnit/UnitUI.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleUnit/SpinePortrait.gdshader

