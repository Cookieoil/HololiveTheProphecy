<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Save/RunSaveSerializer.gd` — `class_name RunSaveSerializer` extends `RefCounted`

`665` lines · [back to the map](../../../CODEBASE_MAP.md)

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

Public API:
- L78-106 `static serialize(state: GameState, intents: Array[EnemyIntent], balance_hash: String, debug_tainted: bool = false) -> Dictionary` — The snapshot for one run, as a dictionary `JSON.stringify()` can write.
- L115-155 `static deserialize(data: Dictionary, db: GameDatabase, config: Dictionary = {}) -> RestoredRun` — Rebuilds the run a snapshot describes against the *current* balance numbers and data. `config` is the same dictionary `setup_game()` applies, so a resumed run r…
- L159-167 `static describe(snapshot: Dictionary) -> String` — One line naming the run a snapshot holds, for the offer surface. Empty when it holds none.
- L173-177 `static is_stale(snapshot: Dictionary, balance_hash: String) -> bool` — True when a snapshot was written under different balance numbers than `balance_hash`. The caller decides what to say about it; resuming is still allowed, becaus…

Private:
- L182-187 `_settings_for`
- L190-205 `_serialize_run`
- L208-228 `_restore_run`
- L231-237 `_wave_mode_name`
- L240-245 `_wave_mode_from_name`
- L248-262 `_serialize_rng`
- L265-276 `_restore_rng`
- L279-280 `_serialize_generator`
- L285-289 `_restore_generator`
- L292-298 `_serialize_units`
- L301-328 `_serialize_unit`
- L331-333 `_restore_units_into`
- L336-346 `_restore_units`
- L351-366 `_unit_data_for`
- L369-380 `_clone_unit`
- L383-402 `_restore_unit_fields`
- L405-411 `_serialize_cards`
- L416-437 `_serialize_card`
- L440-450 `_restore_card_sets`
- L453-462 `_restore_cards`
- L465-484 `_restore_card`
- L487-501 `_highest_card_id`
- L507-519 `_serialize_intents`
- L522-536 `_restore_intents`
- L539-548 `_serialize_inventory`
- L551-562 `_serialize_instances`
- L567-578 `_restore_inventory`
- L581-604 `_restore_instances`
- L607-610 `_is_balance_mismatch`
- L613-629 `_int_of`
- L632-642 `_bool_of`
- L645-649 `_string_of`
- L652-656 `_dict_of`
- L659-663 `_array_of`

Uses: Card, EnemyIntent, GameDatabase, GameState, GridInventory, ItemDefinition, PlacedItem, Unit, UnitData
Used by: Core/Save/RunCheckpoint.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, Managers/GameManager.gd, Scenes/BattleScene/RunSaveBinding.gd
Loads: —

