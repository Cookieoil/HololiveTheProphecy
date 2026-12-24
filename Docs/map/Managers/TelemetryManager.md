<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryManager.gd` — `class_name TelemetryManager` extends `RefCounted`

`843` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L68 `_consent_path: String = TelemetryConsent.DEFAULT_PATH`
- L69 `_state: GameState = null`
- L70 `_owns_sink: bool = false`
- L71 `_connected: bool = false`
- L73 `_intents: Array[EnemyIntent] = []`
- L74 `_turn_outcome: Dictionary = {}`
- L75 `_decision_outcome: Dictionary = {}`
- L76 `_decision_ctx: Dictionary = {}`
- L77 `_decision_offered: Dictionary = {}`
- L78 `_decision_sub: Array = []`
- L79 `_decision_start_ms: int = 0`
- L80 `_action_received_ms: int = 0`
- L81 `_decision_counter: int = 0`
- L82 `_merge_result: Dictionary = {}`
- L83 `_instant_ctx: Dictionary = {}`
- L84 `_instant_offered: Dictionary = {}`
- L85 `_active_enemy: Dictionary = {}`
- L86 `_active_status: String = ""`
- L87 `_ally_deaths: Array = []`
- L88 `_last_closed_turn: int = -1`

Public API:
- L110-113 `may_collect() -> bool` — True when this recorder may collect at all: a real (non-headless) session, or a test that supplied its own sink. Consent is checked on top in `start_run`.
- L118-163 `start_run(state: GameState, version: String = "") -> void` — Opens a run: creates the spool file, a player id and the `run_started` event. A no-op (leaving every buffer empty) when collection is not allowed.
- L169-190 `end_run(victory: bool, reason: String, state: GameState, abandoned: bool = false) -> void` — Closes a run with its result. Safe to call twice. `abandoned` marks a run the player never finished (restart / quit), so it is reported separately instead of be…
- L202-206 `abandon_run(state: GameState) -> void` — Closes an unfinished run when the battle scene goes away (a restart or a quit). Idempotent: a buttoned-up run has already stopped recording, so this is a no-op.
- L210-219 `shutdown() -> void` — Disconnects the bus and closes an owned sink. Always safe to call.
- L223-224 `mark_debug_tainted() -> void` — Flags the whole run as tester-tainted so balance views can ignore it.
- L228-229 `is_recording() -> bool` — True while a live run is being recorded.
- L234-242 `record_wave_started(wave_index: int) -> void` — Records a wave spawn (subscribed to EventBus.wave_started).
- L246-264 `record_turn_started(state: GameState, intents: Array[EnemyIntent], dice_sides: int) -> void` — Records the start-of-turn state: intents rolled, hand dealt, board snapshot.
- L272-286 `record_turn_ended(state: GameState) -> void` — Records the end of a turn, including everything that happened in it. Idempotent per turn: GameManager closes the turn on every way out of the loop, including a…
- L292-303 `begin_decision(state: GameState, intents: Array[EnemyIntent]) -> void` — Opens a decision window: snapshots everything the player can see *before* they choose, and starts the thinking clock. Every `record_*` outcome lands in this dec…
- L308-311 `note_action_received() -> void` — Marks the moment the player's answer arrived (thinking time ends here, before any animation plays).
- L315-318 `note_merge_result(result: Card) -> void` — Remembers a merge result so the decision can name the card it produced.
- L322-348 `end_decision(action: Dictionary, state: GameState) -> void` — Closes the decision window and writes the event.
- L354-358 `begin_instant_merge(state: GameState, intents: Array[EnemyIntent]) -> void` — Opens the decision window for a merge the player made while another action was still playing (an ally's skill or ultimate). It keeps its own context, so the dec…
- L363-382 `end_instant_merge(action: Dictionary, result: Card) -> void` — Writes the merge decision `begin_instant_merge` opened. The effects the merge sets off stay in the outcome of the action that was playing, because they are that…
- L409-419 `note_pick_target(candidates: Array[Unit], count: int, picked: Array[Unit], thinking_ms: int) -> void` — Records a target prompt inside a skill: every candidate and what was picked.
- L423-433 `note_pick_card(candidates: Array[Card], count: int, picked: Array[Card], thinking_ms: int) -> void` — Records a card prompt inside a skill: every candidate and what was picked.
- L438-448 `begin_enemy_action(enemy: Unit, skill: SkillData, intent: EnemyIntent) -> void` — Opens the window in which one enemy resolves its skill, so the damage it deals can be attributed to that enemy and that skill (see `_on_damage_dealt`).
- L451-452 `end_enemy_action() -> void`
- L457-460 `begin_status_tick(status_id: String) -> void` — Opens the window in which one status ticks, so a death it causes is attributed to that status instead of being recorded as an unknown source.
- L463-464 `end_status_tick() -> void`
- L470-502 `record_draft_decision(category: String, offered_ids: Array[String], picked_id: String, state: GameState) -> void` — Records an explicit reward / draft choice (card reward, ally recruit, skill upgrade). Documents the offer so pick rate works for future progression, even though…

Private:
- L92-104 `_init`
- L193-197 `_killed_by`
- L385-405 `_note_turn_action`
- L506-520 `_emit`
- L524-537 `_context_snapshot`
- L540-563 `_new_outcome`
- L566-568 `_accumulate`
- L571-577 `_append_damage_event`
- L580-595 `_decision_type`
- L598-618 `_chosen`
- L621-633 `_connect_bus`
- L636-657 `_disconnect_bus`
- L660-664 `_ally_lineup`
- L667-672 `_living_enemy_ids`
- L675-689 `_load_or_create_player_id`
- L692-693 `_project_version`
- L696-712 `_load_and_bump_run_number`
- L715-716 `_run_count_path`
- L720-721 `_upload_endpoint`
- L724-726 `_current_balance_hash`
- L729-730 `_int`
- L734-759 `_on_damage_dealt`
- L762-767 `_on_shield_gained`
- L770-775 `_on_shield_reduced`
- L778-779 `_on_unit_healed`
- L782-790 `_on_unit_died`
- L793-810 `_death_cause`
- L813-814 `_on_card_drawn`
- L817-818 `_on_card_discarded`
- L821-835 `_on_card_value_changed`
- L838-839 `_on_wave_started`

Uses: Card, DataLoader, EnemyIntent, GameDatabase, GameState, HttpBatchSink, JsonlFileSink, SkillData, TelemetryConsent, TelemetryDecision, TelemetrySchema, TelemetrySink, TelemetryUploader, Unit
Used by: GDTest/HookPipelineTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd
Loads: —

