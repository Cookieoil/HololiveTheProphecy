# Template — execution plan

**Use for** the handoff from planning to implementation: the brief a *fast, literal* Act model
executes without redesigning anything. It is what `/plan` writes and the shape
`python Tools/check_plan.py` judges, so it is a contract rather than a suggestion.

It answers the five questions Google's prompt guidance names — who is acting, what is true now,
what is forbidden, what a finished answer looks like, and how the answer must be produced — plus
the two a game studio adds: the exact player-facing values, and the state transitions nobody would
think to test.

Why it is this long: `/research` answers *what is there*, `/spec` answers *what done means*, and
neither removes the freedom to invent the code. "Add an opening fade" leaves the owning script, the
tween curve, the input lock and the tests to whoever implements, and a fast model implements those
differently on every run. Each section below removes one of those freedoms, which is why a blank in
one is a defect and not a style choice.

Two tiers, selected by `--tier`:

- **`standard`** (default) — a feature, or anything touching more than two files. Carries the
  edge-case table and the emptied `Open Questions` section.
- **`micro`** — one or two files. Same persona, touch map, locked values, contracts and steps;
  no edge-case table.

## The block

Copy everything between the fences into `PLAN.md` at the repository root, then replace every blank.
Run `python Tools/check_plan.py PLAN.md` (or `--tier micro`) until it prints `OK`.

````markdown
# Plan: <one-line feature name>

## Persona & Task

- **Persona:** <the role, named for this subsystem — "senior Godot 4 UI engineer on the battle HUD">
- **Task:** <one sentence: what a player or the engine can do when this lands>
- **Blast radius:** <high | medium | low> — <why, from the fan-in `Docs/map/` records>
- **Reversibility:** <two-way door | ONE-WAY DOOR>
- **Feature flag:** <flag_name | none>

## Context & References

### Current Behaviour

- <what happens in the game now> — `<path:start-end>`
- <the reference implementation this change copies> — `<path:start-end>`

### File Touch Map

| Action | Path | Responsibility | Anchor |
| --- | --- | --- | --- |
| EDIT | `Scenes/HUD/EndTurnButton.gd` | <the one thing this file owns> | `Scenes/HUD/EndTurnButton.gd:12-40` |
| CREATE | `GDTest/<NewFeature>Test.gd` | <the gesture it locks, via `Tools/UiInteractionDriver.gd`> | — |

### Do Not Touch

- `<path, node or .tscn>` — <why it must stay exactly as it is>

## Constraints

### Locked Values

- <parameter> = <exact value> — <where it came from: the user's answer, `Data/json/`, a constant>

### Contracts

```gdscript
signal <name>(<argument>: <Type>)
func <name>(<argument>: <Type>) -> <ReturnType>
```

### Edge Cases

| State | Trigger | Guard | Next state | Side effect |
| --- | --- | --- | --- | --- |
| <state> | <trigger> | <guard, or —> | <next state> | <what changes> |

## Output Format & Chain of Thought

1. Before each step, state in two lines <what is changing> and <which edge-case row it covers>.
2. Apply the steps in the order below; do not reorder or combine them.
3. After each step, run its `Check:` and paste the output; tick the box only with that output.

## Steps

- [ ] <the behaviour as a player observes it>
      Check: `<exact command>`
- [ ] flag-off path unchanged
      Check: `<exact command with the feature flag disabled>`

## Out of Scope

- <what this deliberately does not build>

## Open Questions

<empty when the plan goes to act mode; a line here is a guess the act model would otherwise make>
````

## Rules

- **A finding with no anchor is a guess.** Every claim about the current tree carries
  `path:start-end`, and `check_plan.py` opens each one, so a stale range is refused rather than
  inherited.
- **A locked value is a literal.** `0.35 s, TRANS_CUBIC, EASE_OUT, alpha 0.0 → 1.0` is a
  constraint; "a smooth fade" is the guess this section exists to prevent. Name the source so the
  next reader can re-derive it.
- **Contracts are copy-paste-ready and 100% typed.** The Act model writes the body, never the
  signature; this repository fails a compile on an untyped declaration, so an invented signature is
  a wasted step.
- **The edge-case table is the part nobody tests.** Reload, cancel, double input, mid-animation
  interrupt, empty hand, turn end, flag off — one row each, five columns, no row merged.
- **The step order is the dependency order.** Data and `Core/` first, then the scene or binding,
  then the test and the scenario. Each step is small enough that its `Check:` settles it alone.
- **`Check:` stays indented under its own box.** That pairing is what `Tools/session_context.ps1`
  prints after a compaction, so a box with no command is work the next session cannot settle.
- **`Open Questions` is empty at handoff.** A question left there is a decision the Act model would
  make silently; resolve it with the user first, or move it to `Out of Scope`.
