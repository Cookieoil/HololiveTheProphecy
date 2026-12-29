# Architecture Decision Records

One file per decision that is **hard to reverse**, **surprising without context**, and the
result of a **real trade-off**. If any of those three is missing, skip the ADR — a decision
that is cheap to change and self-evident will only add reading cost.

Read the relevant ADR *before* re-litigating a choice, and before an
`improve-architecture` pass proposes undoing one. Where an ADR records a deliberate
constraint, a refactor that breaks it has to reopen the ADR, not silently ignore it.

## Index

| ADR | Decision |
| --- | --- |
| [0001](0001-pure-core-logic.md) | `Core/` is pure logic; presentation lives in `Scenes/` |
| [0002](0002-json-is-the-source-of-truth.md) | `Data/json/` is the runtime source of truth; the workbook is authoring-only |
| [0003](0003-runtime-po-loading.md) | Catalogs load at runtime from `.po` via `FileAccess`, generated from the JSON |
| [0004](0004-real-input-ui-verification.md) | UI changes are proven with real input and pixels, not synthetic emits |
| [0005](0005-event-bus-decoupling.md) | `EventBus` decouples UI; game logic flows through the `GameUI` contract |
| [0006](0006-no-partitioning-of-the-telemetry-tables.md) | Retention bounds the telemetry store; the tables are not partitioned by `received_at` |
| [0007](0007-session-state-is-a-tool-not-a-hook.md) | Session state is refreshed by `session_context.ps1 -Snapshot`, not an agent hook |
| [0008](0008-no-gdscript-autoformatter.md) | GDScript style is hand-maintained; `gdformat` is not wired into the loop |
| [0009](0009-run-save-is-a-value-snapshot.md) | A run checkpoint is a value snapshot of `GameState`, not a scene dump |
| [0010](0010-telemetry-rate-limit-layering.md) | The edge gateway owns per-IP telemetry rate limiting; Postgres keeps only the backstop |

## Writing one

Name it `NNNN-short-title.md`, next free number, then:

```markdown
# NNNN. <Decision, stated as a choice>

- **Status:** Accepted | Superseded by NNNN
- **Decision:** the choice, in one sentence.

## Context

What forced a decision, and the constraints in force.

## Decision

What was chosen, and the rule a future change has to respect.

## Consequences

What this makes easy, and what it makes impossible or costly. Name the trade-off plainly.

## Alternatives considered

What else was on the table, and the specific reason each lost.
```
