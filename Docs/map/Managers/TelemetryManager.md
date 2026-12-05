<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryManager.gd` — `class_name TelemetryManager` extends `RefCounted`

`850` lines · [back to the map](../../CODEBASE_MAP.md)

> Records every decision a player makes, for game design and balancing. It is a passive observer: GameManager (or a test) calls the `begin_*` / `record_*` hooks a…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Decision Recording · Private Methods · Signal Handlers

Constants:
- L17 `SCHEMA_VERSION: int = 1`
- L19 `DEFAULT_SPOOL_DIR: String = "user://telemetry/spool"`
- L20 `PLAYER_ID_PATH: String = "user://telemetry/player_id.txt"`
- L23 `RUN_COUNT_FILE: String = "run_count.txt"` — Counts the battles this player has started, kept beside the player id, so the reports can slice "still learning" runs from veteran runs without any identity.
- L26 `DECISION_PLAY: String = "play_card"` — Decision types. Deliberately readable strings, never numeric ordinals.
- L27 `DECISION_MERGE: String = "merge_cards"`
- L28 `DECISION_CONVERT: String = "convert_action"`
- L29 `DECISION_ULTIMATE: String = "cast_ultimate"`
- L30 `DECISION_END_TURN: String = "end_turn"`
- L31 `DECISION_DEBUG: String = "debug_command"`
- L32 `DECISION_DRAFT: String = "draft_pick"`
- L33 `DECISION_UNKNOWN: String = "unknown"`
- L36 `REASON_FINAL_WAVE: String = "final_wave_cleared"` — Where a decision ended a battle (mirrors GameManager's call sites).
- L37 `REASON_ALL_ALLIES_DEAD: String = "all_allies_dead"`
- L38 `REASON_STATUS_TICK: String = "status_tick_defeat"`
- L39 `REASON_DEBUG_PREVIEW: String = "debug_preview"`
- L41 `REASON_ABANDONED: String = "abandoned"` — The battle never finished: the player restarted or quit mid-run.
- L42 `REASON_UNKNOWN: String = "unknown"`

State:
- L49 `sink_override: TelemetrySink = null` — When supplied (tests only), the recorder writes into this sink and ignores the headless rule instead of opening a spool file. Deliberately per-instance: a globa…
- L50 `consent: TelemetryConsent`
- L51 `sink: TelemetrySink = null`
- L52 `enabled: bool = false`
- L53 `run_id: String = ""`
- L54 `player_anon_id: String = ""`
- L55 `balance_hash: String = ""`
- L56 `game_version: String = ""`
- L57 `was_debug_tainted: bool = false`
- L58 `total_turns: int = 0`
- L59 `total_decisions: int = 0`
- L61 `player_run_number: int = 0` — How many battles this player has started, including this one.
- L62 `start_ms: int = 0`
- L66 `_spool_dir: String = DEFAULT_SPOOL_DIR`
- L67 `_player_id_path: String = PLAYER_ID_PATH`
- L70 `_consent_path: String = TelemetryConsent.DEFAULT_PATH`
- L71 `_state: GameState = null`
- L72 `_owns_sink: bool = false`
- L73 `_connected: bool = false`
- L75 `_intents: Array[EnemyIntent] = []`
- L76 `_turn_outcome: Dictionary = {}`
- L77 `_decision_outcome: Dictionary = {}`
- L78 `_decision_ctx: Dictionary = {}`
- L79 `_decision_offered: Dictionary = {}`
- L80 `_decision_sub: Array = []`
- L81 `_decision_start_ms: int = 0`
- L82 `_action_received_ms: int = 0`
- L83 `_decision_counter: int = 0`
- L84 `_merge_result: Dictionary = {}`
- L88 `_active_enemy: Dictionary = {}`
- L91 `_active_status: String = ""`
- L92 `_ally_deaths: Array = []`
- L95 `_last_closed_turn: int = -1`

Public API:
- L117-120 `may_collect() -> bool` — True when this recorder may collect at all: a real (non-headless) session, or a test that supplied its own sink. Consent is checked on top in `start_run`.
- L125-176 `start_run(state: GameState, version: String = "") -> void` — Opens a run: creates the spool file, a player id and the `run_started` event. A no-op (leaving every buffer empty) when collection is not allowed.
- L182-203 `end_run(victory: bool, reason: String, state: GameState, abandoned: bool = false) -> void` — Closes a run with its result. Safe to call twice. `abandoned` marks a run the player never finished (restart / quit), so it is reported separately instead of be…
- L217-223 `abandon_run(state: GameState) -> void` — Closes an unfinished run when the battle scene goes away (a restart or a quit). Idempotent: a buttoned-up run has already stopped recording, so this is a no-op.
- L227-236 `shutdown() -> void` — Disconnects the bus and closes an owned sink. Always safe to call.
- L240-241 `mark_debug_tainted() -> void` — Flags the whole run as tester-tainted so balance views can ignore it.
- L245-246 `is_recording() -> bool` — True while a live run is being recorded.
- L251-259 `record_wave_started(wave_index: int) -> void` — Records a wave spawn (subscribed to EventBus.wave_started).
- L263-283 `record_turn_started(state: GameState, intents: Array[EnemyIntent], dice_sides: int) -> void` — Records the start-of-turn state: intents rolled, hand dealt, board snapshot.
- L291-305 `record_turn_ended(state: GameState) -> void` — Records the end of a turn, including everything that happened in it. Idempotent per turn: GameManager closes the turn on every way out of the loop (including a…
- L311-334 `begin_decision(state: GameState, intents: Array[EnemyIntent]) -> void` — Opens a decision window: snapshots everything the player can see *before* they choose, and starts the thinking clock. Every `record_*` outcome lands in this dec…
- L339-342 `note_action_received() -> void` — Marks the moment the player's answer arrived (thinking time ends here, before any animation plays).
- L346-349 `note_merge_result(result: Card) -> void` — Remembers a merge result so the decision can name the card it produced.
- L353-380 `end_decision(action: Dictionary, state: GameState) -> void` — Closes the decision window and writes the event.
- L410-420 `note_pick_target(candidates: Array[Unit], count: int, picked: Array[Unit], thinking_ms: int) -> void` — Records a target prompt inside a skill: every candidate and what was picked.
- L424-434 `note_pick_card(candidates: Array[Card], count: int, picked: Array[Card], thinking_ms: int) -> void` — Records a card prompt inside a skill: every candidate and what was picked.
- L439-449 `begin_enemy_action(enemy: Unit, skill: SkillData, intent: EnemyIntent) -> void` — Opens the window in which one enemy resolves its skill, so the damage it deals can be attributed to that enemy and that skill (see `_on_damage_dealt`).
- L452-453 `end_enemy_action() -> void`
- L458-461 `begin_status_tick(status_id: String) -> void` — Opens the window in which one status ticks, so a death it causes is attributed to that status instead of being recorded as an unknown source.
- L464-465 `end_status_tick() -> void`
- L471-503 `record_draft_decision(category: String, offered_ids: Array[String], picked_id: String, state: GameState) -> void` — Records an explicit reward / draft choice (card reward, ally recruit, skill upgrade). Documents the offer so pick rate works for future progression, even though…

Private:
- L99-111 `_init`
- L208-212 `_killed_by`
- L386-406 `_note_turn_action`
- L507-521 `_emit`
- L524-553 `_new_outcome`
- L556-558 `_accumulate`
- L561-567 `_append_damage_event`
- L570-585 `_decision_type`
- L588-608 `_chosen`
- L612-624 `_connect_bus`
- L627-648 `_disconnect_bus`
- L651-655 `_ally_lineup`
- L658-663 `_living_enemy_ids`
- L666-680 `_load_or_create_player_id`
- L683-684 `_project_version`
- L690-706 `_load_and_bump_run_number`
- L711-712 `_run_count_path`
- L717-718 `_upload_endpoint`
- L723-725 `_current_balance_hash`
- L728-729 `_int`
- L733-763 `_on_damage_dealt`
- L766-771 `_on_shield_gained`
- L774-779 `_on_shield_reduced`
- L782-783 `_on_unit_healed`
- L786-794 `_on_unit_died`
- L800-817 `_death_cause`
- L820-821 `_on_card_drawn`
- L824-825 `_on_card_discarded`
- L828-842 `_on_card_value_changed`
- L845-846 `_on_wave_started`

Uses: Card, DataLoader, EnemyIntent, GameDatabase, GameState, HttpBatchSink, JsonlFileSink, SkillData, TelemetryConsent, TelemetryDecision, TelemetrySchema, TelemetrySink, TelemetryUploader, Unit
Used by: GDTest/HookPipelineTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd
Loads: —

