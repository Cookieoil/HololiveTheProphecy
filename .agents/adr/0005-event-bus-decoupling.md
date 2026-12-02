# 0005. `EventBus` decouples UI; game logic flows through the `GameUI` contract

- **Status:** Accepted
- **Decision:** cross-cutting notifications go over the `EventBus` autoload as fire-and-forget
  signals; the game loop's own decisions flow through the `GameUI` contract and returned
  action results. Nothing reaches upward with `get_parent()`.

## Context

A battle has many unrelated listeners — the audio manager, telemetry, the overlay — that
care that a card was played but must not be wired into the turn machine. Hard references
between them would couple the loop to every presentation detail, and a child reaching up to
mutate a parent hides the dependency.

## Decision

`EventBus` is a global signal bus for **UI logging and passive hooks, not game logic**. The
`GameManager` drives the `GameState` and calls down through `GameUI`; the UI returns the
player's chosen action, which the manager applies. Children emit typed signals upward and
receive references via `@export`/`@onready`. The linter bans upward walks
(`get_node("..")`, `get_parent()`).

A flag that is *staged* is checked at the loop boundary (`FeatureFlags.is_active`), so the
control path is untouched with the flag off.

## Consequences

- The audio and telemetry layers attach and detach without the loop knowing they exist.
- A signal can be emitted from a `../` file and listened to elsewhere with no import, which
  is why `unused_signal` is off at the project level.
- The dependency direction is one-way and visible in the generated map (`Uses` / `Used by`).

## Alternatives considered

- **Direct node references everywhere.** Rejected: every presentational change would ripple
  into the loop, and headless tests would need the whole tree.
- **`EventBus` for the turn machine itself.** Rejected: fire-and-forget signals have no
  ordering guarantee and no result, and the loop needs both.
