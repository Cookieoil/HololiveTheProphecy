<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Save/RunSaveSerializer.gd` — `class_name RunSaveSerializer` extends `RefCounted`

`724` lines · [back to the map](../../../CODEBASE_MAP.md)

> Turns one run into a plain dictionary and a plain dictionary back into a run. ADR-0001 is what makes this a serializer rather than a scene dump: `GameState`, `U…

Sections: Constants · Public Methods · Private Methods
- L40 `class RestoredRun extends RefCounted` (members are not indexed)

Constants:
- L58 `SCHEMA_VERSION: int = 1` — Bumped when the shape above changes in a way an older file cannot satisfy. A snapshot from another version is refused rather than half-read.
- L59 `KEY_SCHEMA_VERSION: String = "schema_version"`
- L60 `KEY_SAVED_AT: String = "saved_at_unix"`
- L61 `KEY_BALANCE_HASH: String = "balance_hash"`
- L62 `KEY_CHECKPOINT: String = "checkpoint"`
- L63 `KEY_DEBUG_TAINTED: String = "debug_tainted"`
- L64 `KEY_RUN: String = "run"`
- L65 `KEY_RNG: String = "rng"`
- L66 `KEY_UNITS: String = "units"`
- L67 `KEY_CARD_SETS: String = "card_sets"`
- L68 `KEY_INTENTS: String = "intents"`
- L69 `KEY_INVENTORY: String = "inventory"`
- L72 `CHECKPOINT_PLAYER_PHASE: String = "player_phase"` — The only moment this build takes a checkpoint at: the player is deciding, so the board, the hand and the intents agree with each other.
- L75 `DETAIL_KEY: String = "ui.resume_run.detail"` — The locale key and the English source of the line the offer draws. A key with no translation draws the source, so an untranslated build reads exactly as it ship…
- L76 `DETAIL_SOURCE: String = "Wave %d, turn %d, %d card(s) in hand."`

Public API:
- L82-110 `static serialize(state: GameState, intents: Array[EnemyIntent], balance_hash: String, debug_tainted: bool = false) -> Dictionary` — The snapshot for one run, as a dictionary `JSON.stringify()` can write.
- L119-159 `static deserialize(data: Dictionary, db: GameDatabase, config: Dictionary = {}) -> RestoredRun` — Rebuilds the run a snapshot describes against the *current* balance numbers and data. `config` is the same dictionary `setup_game()` applies, so a resumed run r…
- L163-172 `static describe(snapshot: Dictionary) -> String` — One line naming the run a snapshot holds, for the offer surface. Empty when it holds none.
- L178-182 `static is_stale(snapshot: Dictionary, balance_hash: String) -> bool` — True when a snapshot was written under different balance numbers than `balance_hash`. The caller decides what to say about it; resuming is still allowed, becaus…

Private:
- L187-192 `_settings_for`
- L195-210 `_serialize_run`
- L213-233 `_restore_run`
- L236-242 `_wave_mode_name`
- L245-250 `_wave_mode_from_name`
- L253-267 `_serialize_rng`
- L270-281 `_restore_rng`
- L284-285 `_serialize_generator`
- L290-294 `_restore_generator`
- L297-303 `_serialize_units`
- L306-333 `_serialize_unit`
- L336-338 `_restore_units_into`
- L341-351 `_restore_units`
- L356-371 `_unit_data_for`
- L374-385 `_clone_unit`
- L388-407 `_restore_unit_fields`
- L410-416 `_serialize_cards`
- L421-442 `_serialize_card`
- L445-459 `_restore_card_sets`
- L462-471 `_restore_cards`
- L474-493 `_restore_card`
- L496-511 `_highest_card_id`
- L517-526 `_highest_source_id`
- L532-544 `_serialize_intents`
- L547-561 `_restore_intents`
- L564-573 `_serialize_inventory`
- L576-589 `_serialize_instances`
- L592-600 `_serialize_sockets`
- L605-616 `_restore_inventory`
- L619-645 `_restore_instances`
- L648-663 `_restore_sockets`
- L666-669 `_is_balance_mismatch`
- L672-688 `_int_of`
- L691-701 `_bool_of`
- L704-708 `_string_of`
- L711-715 `_dict_of`
- L718-722 `_array_of`

Uses: Card, EnemyIntent, GameDatabase, GameState, GridInventory, ItemDefinition, PlacedItem, TranslationLoader, Unit, UnitData
Used by: Core/Save/RunCheckpoint.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, Managers/GameManager.gd, Scenes/BattleScene/RunSaveBinding.gd
Loads: —

