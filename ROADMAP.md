# Roadmap

The plan the supervisor owns: milestones weeks or months out and the sprint's feature bets with an
hour appetite each. `python Tools/sprint_tracker.py` reads this file and `--check` lints it. Today's
goal is not here, because it changes every morning and every night: it lives in the gitignored
`reports/sprint_state.json` (`--set-day`, `--set-day --tomorrow`, `--day-done`), and the shape to
copy is in `.cline/workflows/sprint.md` (`/sprint`).

The sprint's tasks live on the Godot board (`kanban_tasks_data.kanban`), which you edit in the
editor's Tasks panel and the agent reads with `python Tools/kanban_board.py list --sprint`. A task
carries an immutable `#code`, and marking `in_sprint` is what commits it to the sprint: the tracker
bills a landed commit to the task its subject names (`feat(cards): entrance (#11)`), then to a task
whose scopes the commit matches. `## Bets` below stays as Sprint 1's committed record; a sprint
whose board already carries its tasks needs no bet line, and `--check` accepts either.

A milestone is playable, not a phase name: `- exit:` says what a player does that they could not
do before. A bet is a fixed amount of time on a scope (the Shape Up rule), so when its appetite is
spent the answer is to cut the `~` nice-to-haves or re-shape the bet, not to work a longer day. A
bet's scopes are the conventional-commit namespaces its own commits use: naming a catch-all like
`tools` or `harness` would bill every unrelated tool commit to it. `- cooldown:` is the rest and
cleanup between milestones, planned the same way the work is.

## Milestones

### M1 - Card play feel
- target: 2026-12-27
- exit: a hand card animates entrance, merge and cancel, and hover lifts it without overlapping its neighbour
- cooldown: 3 days
- status: active

### M2 - Readable feedback
- target: 2027-01-17
- exit: every status and tooltip icon is hand-drawn, and a card's full text is readable without a legend
- cooldown: 3 days
- status: planned

### M3 - Run progress and save
- target: 2027-02-14
- exit: a run checkpoint survives quit and relaunch, and inventory plus socketed stones carry across battles
- cooldown: 4 days
- status: planned

### M4 - Demo release
- target: 2027-03-14
- exit: a downloadable build plays three encounters end to end with localization and telemetry verified
- cooldown: 1 week
- status: planned

## Sprint

- name: Sprint 1 - feel and clarity
- start: 2026-12-11
- length: 7 days

## Bets

- [10h] hud, stage, camera, battle: felt feedback - End Turn plate, chrome fade, parallax backdrop, camera cuts
- [10h] cards: hand-card entrance and merge animation
- [~6h] items, inventory, settings: stone sockets, inventory polish, pause menu fit
- [6h] sprint, roadmap: the supervisor pace guard (this file, the tracker, its tests and wiring)
