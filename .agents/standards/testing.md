# Standard — writing a test

A test verifies **behaviour through a public interface**, not an implementation detail. Code
can change entirely; a test should not care. A good test reads like a specification — "a
merge places the result in the slot the player dropped onto" tells you a capability exists
and survives a refactor.

## Seams: where tests go

A **seam** is the public boundary you observe behaviour through. Agree the seams *before*
writing any test — you cannot test everything, so naming them is how effort lands on the
critical paths instead of every edge case.

Seams in this repo:

- **Pure logic** — `GameState`, `Unit`, `Card`, the dice roller and telemetry shapers are
  all `Core/` `RefCounted`. Test them directly through their public methods.
- **The whole loop headlessly** — `Tools/BattleSimulator.gd` drives a battle through the
  `GameUI` contract with no scene.
- **The real UI** — `Tools/UiInteractionDriver.gd` pushes real input and reads back
  `Viewport.gui_get_hovered_control()`. See `runbooks/ui-proof.md`.
- **Determinism** — a run seeded through `BattleScene.fixed_seed_override` must replay
  exactly (`GDTest/DeterminismTest.gd`).

`GDTest/BattleScenePlaytestTest.gd` is the reference for a real-input case.

## Work in vertical slices

One test → one minimal implementation → repeat. Each test is a tracer bullet that responds
to what the last cycle taught you. Writing all the tests first ("horizontal slicing") tests
the *shape* of things you have not built yet, so the tests go insensitive to real change.

## Anti-patterns

- **Implementation-coupled** — mocks a private collaborator, tests a private method, or
  verifies through a side channel. The tell: the test breaks on a refactor that changed no
  behaviour.
- **Tautological** — the assertion recomputes the expected value the way the code does
  (`assert(add(a, b)).is_equal(a + b)`, a value derived by the same helper). It passes by
  construction and can never disagree with the code. Expected values must come from an
  independent source: a known-good literal, a worked example, the spec.
- **Assertionless** — a newly added `test_*` with no assertion cannot fail. The reviewer
  flags this as `assertionless_test` under `--strict`.
- **Weakened** — a red test "fixed" by relaxing its assertion (`is_equal(3)` becoming
  `is_not_null`) instead of fixing the code. A test-only diff that drops or relaxes an
  assertion with no code under test changed is `weakened_assertion` under `--strict`.
- **Synthetic UI** — calling `pressed.emit()` or a `_gui_input` handler directly proves
  nothing about whether a player can click it. Use the driver.

## Interaction and viewport preconditions

- A new control that reuses an existing gesture handler inherits every state that handler
  assumes: list them (what is in hand, what is locked) and test the new caller, not only the
  old gesture.
- A viewport-scale test asserts the scaled viewport actually shrank (the screen is smaller
  than the panel's shipped size, and the compact layout ran) before asserting containment,
  or a no-op scale makes the load-bearing assertions pass vacuously.
  `SettingsViewportPlaytestTest` and `InventoryViewportPlaytestTest` are the templates.
- A drag test whose path crosses another surface routes through it
  (`UiInteractionDriver.begin_drag(source, target, via)`): the driver's straight line can jump
  over the header, gap or strip a real pointer hovers, and the state that hover changes - a
  pile that switches, a target that moves - then goes untested and reads as a false green.
  `InventoryGuardPlaytestTest` drags through the tray header for exactly that reason.

## Naming and shape

- Name the suite for the behaviour, not the file (`GDTest/CardMergeAnimationTest.gd`, not
  `CardAnimatorTest.gd`). A filename match for "did this change come with a test" would be
  wrong as often as it is right — that is why `untested_change` stays advisory.
- Tests may use real frames to let containers lay out; the frame-pump ban does not apply in
  `GDTest/`. Timers are still banned everywhere.
