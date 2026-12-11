<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Save/RunCheckpoint.gd` — `class_name RunCheckpoint` extends `RefCounted`

`66` lines · [back to the map](../../../CODEBASE_MAP.md)

> Binds one run to the checkpoint file it is kept in: it captures the run the player is in the middle of and hands back the snapshot the next launch offers. It is…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods

Constants:
- L15 `FLAG: String = "run_save_resume"` — Staged flag this whole path is bounded by (Data/json/features.json).

State:
- L19 `store: RunSaveStore`
- L21 `balance_hash: String = ""` — The data fingerprint the snapshot was written under, so a launch can say the numbers moved.
- L23 `last_error: String = ""` — The last thing that went wrong, for the offer surface to log.

Public API:
- L34-35 `has_save() -> bool` — True when a snapshot is waiting on disk.
- L40-48 `capture(state: GameState, intents: Array[EnemyIntent], debug_tainted: bool = false) -> bool` — Writes the run as it stands. Every caller is a point the player could quit or crash from, so the snapshot never sits more than one decision behind them.
- L52-58 `load_snapshot() -> Dictionary` — The stored snapshot, or an empty dictionary when there is none or the file is unreadable.
- L62-64 `clear() -> void` — Drops the stored run: the battle ended, or the player asked for a fresh one.

Private:
- L27-29 `_init`

Uses: EnemyIntent, GameState, RunSaveSerializer, RunSaveStore
Used by: GDTest/RunSaveCheckpointTest.gd, Managers/GameManager.gd, Scenes/BattleScene/RunSaveBinding.gd
Loads: —

