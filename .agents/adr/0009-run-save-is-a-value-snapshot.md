# 0009. A run checkpoint is a value snapshot of `GameState`, not a scene dump

- **Status:** Accepted
- **Decision:** a saved run is a dictionary built from `GameState` by a pure serializer, written to
  one crash-safe file, and read back into a fresh `GameState` — never a serialised scene tree.

## Context

A run has to survive the window being closed, and it has to come back *as the run that was
interrupted*: the same hand, the same rolled enemy intents, and a deck whose next shuffle lands
on the cards it would have dealt. The cheap way to get there is `PackedScene`/`Node` state, which
is what most Godot projects reach for. It is also the way that quietly stops working: a scene dump
captures node paths and animation state instead of game state, it breaks the moment a node is
renamed, and it cannot be exercised without mounting the scene.

ADR-0001 had already paid for the alternative. `Core/GameState.gd`, `Unit`, `Card`,
`EnemyIntent` and `GridInventory` are `RefCounted` data with no nodes, so a run *is* a set of
values, and the whole of it can be written down as plain JSON.

## Decision

- `Core/Save/RunSaveSerializer.gd` owns the shape: `GameState` ⇄ `Dictionary`, pure, unit-tested
  headlessly. It is the only place that knows the file's fields.
- `Core/Save/RunSaveStore.gd` owns the file: `write temp → move the old file to .bak → rename into
  place`, so a resume can never read a half-written save, and a corrupt primary falls back to the
  previous checkpoint.
- `Core/Save/RunCheckpoint.gd` is the seam `GameManager` writes through, and `GameManager` holds it
  as a nullable field: with no checkpoint attached (every headless test) the turn loop writes
  nothing.
- A **64-bit value travels as a decimal string.** JSON numbers parse as IEEE-754 doubles, so an
  `RandomNumberGenerator.state` above 2^53 would arrive with its low bits rounded — the resumed run
  would claim the same seed and draw different numbers. This is the single most important rule in
  the format, and `GDTest/RunSaveSerializerTest.gd` walks a generator past that boundary to pin it.
- **The assignment is derived, not stored.** Feature flags bucket on the run seed, so re-applying
  the config on load reproduces them; storing them would let a stale snapshot mask a rollout change.
- The snapshot is taken at the *player's* decision points, so the board, the hand and the intents
  on disk always agree with each other. The one exception is the shared bag: the inventory window
  writes it through `GameState` directly rather than through the turn loop, so it checkpoints
  itself (`GameManager.checkpoint_now()`), and only while the board is parked on the player - the
  bag can be opened during an enemy turn too, and a snapshot taken there would freeze a
  half-resolved round. A player who packs their bag and closes the window keeps the bag they
  packed.
- A snapshot carries a `schema_version` and the build's `balance_hash`. A version this build does
  not read is refused outright; a different balance hash is *read and flagged*, because losing the
  run is the worse answer.

## Consequences

- A resume continues the run rather than replaying it: intents are not re-rolled, and every named
  stream (`Core/RunRng.gd`) comes back at its own position.
- The serializer is exercised without a window, including the failure cases (wrong schema, empty
  board, unreadable deck), which a scene dump could only have tested by booting the game.
- Every field added to `GameState` after this point has a second, silent contract: it must be added
  to the snapshot or it quietly resets on resume. `GDTest/RunSaveSerializerTest.gd` is what makes
  that visible, by round-tripping a run that exercises every pile, status and bag cell.
- A balance change does not invalidate a stored run; it resumes against the current numbers, with
  the player told so.

## Alternatives considered

- **Serialise the scene tree (`PackedScene` / node state).** Rejected: it captures presentation,
  breaks on a rename, and cannot be tested headlessly — the exact cost ADR-0001 already refused.
- **Replay the run from its seed instead of storing it.** Rejected: a replay needs every decision
  the player made, in order, and reproduces the run only as long as no draw site changes. A value
  snapshot is smaller and survives a draw site being added.
- **Store the resolved feature flags and re-apply them.** Rejected: bucketing on the run seed is
  already reproducible, and a stored copy would let a stale file hide a rollout change.
