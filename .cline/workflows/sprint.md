---
description: Set the sprint, name today's goal, or wrap the day up before the hour costs the week.
---

# Sprint

The agent can work all night; the supervisor cannot. This command is where the plan meets the
clock: `ROADMAP.md` holds the milestones and the sprint's feature bets, the gitignored
`reports/sprint_state.json` holds today's goal, and `python Tools/sprint_tracker.py` measures the
hours against them from the client's own transcript and `git log`, judged from the supervisor's
side. The mode list is in `.agents/README.md`.

## Steps

1. **Read the ledger before planning.** `python Tools/sprint_tracker.py` prints hours today against
   the cap, the sprint's hours, the game/harness split, each bet's spend against its appetite, the
   board's sprint tasks (with `#code`, step progress and hours against appetite), and the active
   milestone. `--json` is the same facts for a script; `--check` lints the roadmap and accepts a
   sprint whose plan is board tasks instead of `## Bets`. The board itself is one call away:
   `python Tools/kanban_board.py list --sprint` (and `show <code>` for one task).
2. **Name today's goal first.** `--set-day "<the one outcome>"` writes the goal to
   `reports/sprint_state.json` (never the committed plan, so a daily edit cannot dirty the tree or
   collide across branches); `--set-day --tomorrow "<goal>"` is the 22:30 brain-dump note, and
   `--stretch` carries the optional nice-to-have. `--day-done` is how a day ends without moving the
   goalpost at 23:00, and a goal already won is deliberately silent on the next card.
3. **The sprint's tasks are the board's `in_sprint` tasks.** Mark one with the board's Details
   dialog or `python Tools/kanban_board.py update <code> --sprint --appetite <h>`. A commit that
   serves a task names it in the subject (`feat(cards): entrance (#11)`) so the hour is billed to
   that task, not split by guesswork; a task's scopes are the fallback when the subject names no
   code. `reports/sprint_summary.json` is regenerated on every tracker run, and the editor's Tasks
   panel reads it as a read-only Sprint bar.
4. **Pay a past appetite with scope, never with hours.** A bet or task over its appetite is the
   signal to cut the `~` lines or re-shape it - the Shape Up rule, and the reason the appetite
   exists rather than an estimate. A bet's scopes are the conventional-commit namespaces its own
   commits use: never `tools` or `harness` on a feature bet, because that bills every unrelated
   tool commit to it. A milestone whose target is inside a week is a schedule risk, not a mood.
5. **Close the sprint with `--retro`.** Hours per day, the peak, the split, bets and tasks against
   appetite, and whether the rest day was taken. An unfinished must-have is carried into the next
   sprint's board tasks, not into one more evening.
6. **Take the cooldown between milestones.** `- cooldown:` is planned rest and cleanup; the tracker
   shows those days as absent because nothing landed, which is what a healthy week looks like.

## The shape to copy

```markdown
## Milestones
### M1 - <playable target>
- target: 2026-12-27
- exit: <what a player can do that they could not do before>
- cooldown: 3 days
- status: active

## Sprint
- name: Sprint 1 - <theme>
- start: 2026-12-11
- length: 7 days

## Bets
- [10h] hud, cards: <the must-have this sprint>
- [~4h] items: <the nice-to-have that is cut first>
```

`--init` tunes the ceiling, the rollover hour and the quiet window into gitignored
`reports/sprint_state.json`, so a personal schedule never becomes a committed one; the roadmap
keeps only the plan. Silence on a healthy day is the contract: a card that prints every run is a
card the reader learns to skip, which is the failure this tool exists to avoid.
