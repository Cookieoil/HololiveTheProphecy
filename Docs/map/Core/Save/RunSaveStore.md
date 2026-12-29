<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Save/RunSaveStore.gd` — `class_name RunSaveStore` extends `RefCounted`

`172` lines · [back to the map](../../../CODEBASE_MAP.md)

> Crash-safe storage for the run checkpoint: one JSON file under `user://`, written through a temporary copy and read back with its previous copy as a fallback. T…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L17 `DEFAULT_PATH: String = "user://run_save.json"`
- L18 `TEMP_SUFFIX: String = ".tmp"`
- L19 `BACKUP_SUFFIX: String = ".bak"`

State:
- L25 `storage_path: String = DEFAULT_PATH` — Where this store reads and writes. A caller can point one instance at a throwaway path, so a test never touches the player's save.
- L27 `last_error: String = ""` — The last thing that went wrong, for the caller to log. Empty after a clean read or write.
- L32 `_storage_override: String = ""`

Public API:
- L46-51 `static default_path() -> String` — The path a save is kept at when the caller does not name one. Empty for a headless process: a run checkpoint is a player-facing offer, and a headless run (CI, t…
- L56-57 `static set_storage_override(path: String) -> void` — Points every store built afterwards at `path`. Pass an empty string to restore the shipped `user://` path.
- L61-65 `has_save() -> bool` — True when a snapshot is on disk, primary or fallback.
- L70-83 `save_snapshot(payload: Dictionary) -> bool` — Writes `payload` as the run's checkpoint. False (with `last_error` set) when the write could not be completed, and the previous save is left where it was.
- L87-95 `load_snapshot() -> Dictionary` — The snapshot on disk, or an empty dictionary when there is none or neither copy parses.
- L99-103 `clear_save() -> void` — Removes the primary, the fallback and any half-written temp file.
- L110-116 `static clear_path(path: String) -> String` — Removes every copy of the snapshot kept at `path` - primary, fallback and any half-written temp file - and hands the path back, so a caller about to point a sto…

Private:
- L36-37 `_init`
- L120-128 `_write_temp`
- L131-142 `_promote`
- L145-157 `_read`
- L160-166 `_remove`
- L169-170 `_absolute`

Uses: —
Used by: Core/Save/RunCheckpoint.gd, GDTest/BattleSceneSoakTest.gd, GDTest/PauseMenuPlaytestTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveStoreTest.gd, Scenes/BattleScene/RunSaveBinding.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

