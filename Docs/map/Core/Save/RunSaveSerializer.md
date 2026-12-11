<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Save/RunSaveSerializer.gd` — `class_name RunSaveSerializer` extends `RefCounted`

`704` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L99-139 `static deserialize(data: Dictionary, db: GameDatabase, config: Dictionary = {}) -> RestoredRun` — Rebuilds the run a snapshot describes against the *current* balance numbers and data. `config` is the same dictionary `setup_game()` applies, so a resumed run r…
- L143-152 `static describe(snapshot: Dictionary) -> String` — One line naming the run a snapshot holds, for the offer surface. Empty when it holds none.
- L158-162 `static is_stale(snapshot: Dictionary, balance_hash: String) -> bool` — True when a snapshot was written under different balance numbers than `balance_hash`. The caller decides what to say about it; resuming is still allowed, becaus…

Private:
- L167-172 `_settings_for`
- L175-190 `_serialize_run`
- L193-213 `_restore_run`
- L216-222 `_wave_mode_name`
- L225-230 `_wave_mode_from_name`
- L233-247 `_serialize_rng`
- L250-261 `_restore_rng`
- L264-265 `_serialize_generator`
- L270-274 `_restore_generator`
- L277-283 `_serialize_units`
- L286-313 `_serialize_unit`
- L316-318 `_restore_units_into`
- L321-331 `_restore_units`
- L336-351 `_unit_data_for`
- L354-365 `_clone_unit`
- L368-387 `_restore_unit_fields`
- L390-396 `_serialize_cards`
- L401-422 `_serialize_card`
- L425-439 `_restore_card_sets`
- L442-451 `_restore_cards`
- L454-473 `_restore_card`
- L476-491 `_highest_card_id`
- L497-506 `_highest_source_id`
- L512-524 `_serialize_intents`
- L527-541 `_restore_intents`
- L544-553 `_serialize_inventory`
- L556-569 `_serialize_instances`
- L572-580 `_serialize_sockets`
- L585-596 `_restore_inventory`
- L599-625 `_restore_instances`
- L628-643 `_restore_sockets`
- L646-649 `_is_balance_mismatch`
- L652-668 `_int_of`
- L671-681 `_bool_of`
- L684-688 `_string_of`
- L691-695 `_dict_of`
- L698-702 `_array_of`

Uses: Card, EnemyIntent, GameDatabase, GameState, GridInventory, ItemDefinition, PlacedItem, TranslationLoader, Unit, UnitData
Used by: Core/Save/RunCheckpoint.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, Managers/GameManager.gd, Scenes/BattleScene/RunSaveBinding.gd
Loads: —

