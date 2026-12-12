<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Save/RunSaveSerializer.gd` — `class_name RunSaveSerializer` extends `RefCounted`

`686` lines · [back to the map](../../../CODEBASE_MAP.md)

> Turns one run into a plain dictionary and a plain dictionary back into a run. ADR-0001 is why this is a value serializer: `GameState`, `Unit`, `Card` and `GridI…

Sections: Constants · Public Methods · Private Methods
- L20 `class RestoredRun extends RefCounted` (members are not indexed)

Constants:
- L38 `SCHEMA_VERSION: int = 1` — Bumped when the shape above changes in a way an older file cannot satisfy. A snapshot from another version is refused rather than half-read.
- L39 `KEY_SCHEMA_VERSION: String = "schema_version"`
- L40 `KEY_SAVED_AT: String = "saved_at_unix"`
- L41 `KEY_BALANCE_HASH: String = "balance_hash"`
- L42 `KEY_CHECKPOINT: String = "checkpoint"`
- L43 `KEY_DEBUG_TAINTED: String = "debug_tainted"`
- L44 `KEY_RUN: String = "run"`
- L45 `KEY_RNG: String = "rng"`
- L46 `KEY_UNITS: String = "units"`
- L47 `KEY_CARD_SETS: String = "card_sets"`
- L48 `KEY_INTENTS: String = "intents"`
- L49 `KEY_INVENTORY: String = "inventory"`
- L52 `CHECKPOINT_PLAYER_PHASE: String = "player_phase"` — The only moment this build takes a checkpoint at: the player is deciding, so the board, the hand and the intents agree with each other.
- L55 `DETAIL_KEY: String = "ui.resume_run.detail"` — The locale key and the English source of the line the offer draws. A key with no translation draws the source, so an untranslated build reads exactly as it ship…
- L56 `DETAIL_SOURCE: String = "Wave %d, turn %d, %d card(s) in hand."`

Public API:
- L62-90 `static serialize(state: GameState, intents: Array[EnemyIntent], balance_hash: String, debug_tainted: bool = false) -> Dictionary` — The snapshot for one run, as a dictionary `JSON.stringify()` can write.
- L99-136 `static deserialize(data: Dictionary, db: GameDatabase, config: Dictionary = {}) -> RestoredRun` — Rebuilds the run a snapshot describes against the *current* balance numbers and data. `config` is the same dictionary `setup_game()` applies, so a resumed run r…
- L140-149 `static describe(snapshot: Dictionary) -> String` — One line naming the run a snapshot holds, for the offer surface. Empty when it holds none.
- L155-159 `static is_stale(snapshot: Dictionary, balance_hash: String) -> bool` — True when a snapshot was written under different balance numbers than `balance_hash`. The caller decides what to say about it; resuming is still allowed, becaus…

Private:
- L164-169 `_settings_for`
- L172-187 `_serialize_run`
- L190-210 `_restore_run`
- L213-219 `_wave_mode_name`
- L222-227 `_wave_mode_from_name`
- L230-244 `_serialize_rng`
- L247-258 `_restore_rng`
- L261-262 `_serialize_generator`
- L267-271 `_restore_generator`
- L274-280 `_serialize_units`
- L283-310 `_serialize_unit`
- L313-315 `_restore_units_into`
- L318-328 `_restore_units`
- L331-346 `_unit_data_for`
- L349-360 `_clone_unit`
- L363-382 `_restore_unit_fields`
- L385-391 `_serialize_cards`
- L394-415 `_serialize_card`
- L418-429 `_restore_card_sets`
- L432-441 `_restore_cards`
- L444-463 `_restore_card`
- L466-481 `_highest_card_id`
- L484-493 `_highest_source_id`
- L496-508 `_serialize_intents`
- L511-525 `_restore_intents`
- L528-537 `_serialize_inventory`
- L540-553 `_serialize_instances`
- L556-564 `_serialize_sockets`
- L567-578 `_restore_inventory`
- L581-607 `_restore_instances`
- L610-625 `_restore_sockets`
- L628-631 `_is_balance_mismatch`
- L634-650 `_int_of`
- L653-663 `_bool_of`
- L666-670 `_string_of`
- L673-677 `_dict_of`
- L680-684 `_array_of`

Uses: Card, EnemyIntent, GameDatabase, GameState, GridInventory, ItemDefinition, PlacedItem, TranslationLoader, Unit, UnitData
Used by: Core/Save/RunCheckpoint.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, Managers/GameManager.gd, Scenes/BattleScene/RunSaveBinding.gd
Loads: —

