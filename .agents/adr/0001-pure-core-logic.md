# 0001. `Core/` is pure logic; presentation lives in `Scenes/`

- **Status:** Accepted
- **Decision:** everything under `res://Core/` is `RefCounted`/`Resource` with no nodes and
  no rendering, and no presentation code lives there.

## Context

The game loop, the board and the HUD all need the same rules, and the rules have to be
testable and replayable without a window. Godot makes it easy to fold logic into a `Node`
that already has access to the tree, but a rule that runs inside a `Node` can only be
exercised by mounting the scene.

## Decision

`Core/` holds pure logic — `GameState`, `Unit`, `Card`, the dice roller, the telemetry
shapers — as plain data plus methods that return results. The presentation layer
(`Scenes/`) reads state and draws it. The single documented exception is `Core/GameUI.gd`,
the abstract contract `BattleScene` implements and `BattleSimulator` fakes.

The linter enforces the boundary: `Tools/line_godot_slop.py` fails a `Core/` script that
`extends` a `Node`/`Control` type, with `Core/GameUI.gd` allow-listed.

## Consequences

- The whole battle runs headlessly (`Tools/BattleSimulator.gd`), so unit tests and the
  seed replay never open a scene.
- Determinism is testable: the same seed produces the same run with no renderer involved.
- Logic that genuinely needs a frame or a node belongs in `Scenes/`; pushing it into
  `Core/` fails the gate rather than shipping.

## Alternatives considered

- **Logic inside the scene nodes.** Rejected: only testable by mounting the scene, which is
  slow, non-deterministic and impossible to replay headlessly.
- **A separate engine-free module outside `Core/`.** Rejected as ceremony — `Core/` already
  is that module, and the linter already guards it.
