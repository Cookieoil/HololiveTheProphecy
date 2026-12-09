# Template — feature checklist

**Use for** a feature large enough to span more than one session. It is one list of end-to-end
behaviours, each with a box that flips only after a real check runs — so an agent cannot declare
the whole feature done because part of it looks finished, and cannot quietly widen the scope one
session at a time.

Copy the block into the issue, a scratch note, or the top of `HANDOFF.md`. Tick a line
only when its **Check** command has actually passed *this* session.

```markdown
# Feature: <name>
Goal: <what a player or the engine can do when every box is checked>

- [ ] <behaviour 1>
      Check: `<command, GDTest name or playtest scenario>`
- [ ] <behaviour 2>
      Check: `<command, GDTest name or playtest scenario>`
- [ ] flag-off path unchanged
      Check: `<command with the feature flag disabled>`
```

## Rules

- One behaviour per line, stated as what is *observed*, not what is *built* ("the sidebar hides
  when the hand is full", not "add a sidebar toggle").
- A criterion with no runnable **Check** is not a criterion: give it a `GDTest/` case, a playtest
  scenario (`Tools/scenarios/`) or a gate command first.
- The **Check** line stays indented directly under its box: `Tools/session_context.ps1` reads it
  there and prints the open box as `<behaviour> (Check: <command>)` in the boot card, the
  compaction anchor and the `/smol` keep-list. That is what stops a criterion being ticked on a
  command nobody can name — and a box whose proof is the *next* box's command reads as a tick
  over the wrong thing, so the pairing is positional on purpose.
- Anything behind a feature flag lists both paths — on (the behaviour) and off (no regression).
- When every box is checked the feature graduates: delete the flag, fold its proof into the
  normal gates, and remove the checklist.
