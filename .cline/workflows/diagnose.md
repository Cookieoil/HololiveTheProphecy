---
description: Triage a bug or a performance regression into a reproduction before touching code.
---

# Diagnose

The procedure is `.agents/skills/diagnose.md`. This command is the order to reach for
evidence in, because the cheapest evidence here is a deterministic replay.

## Steps

1. Reproduce with the cheapest existing seam: `pwsh -File Tools/run_test.ps1 -Suite <name>`
   for a unit, `godot --headless --path . res://Tools/simulate_runs.tscn -- --seeds 3` for
   the battle loop, a saved scenario under `Tools/scenarios/` for the UI.
2. Shrink it to one failing assertion or one seed. A bug you cannot shrink is a bug you
   will fix by accident.
3. Read the owning script through `Docs/map/` for that path rather than the whole file, and
   `rg -n '^name\t' Docs/symbols.tsv` for a symbol.
4. Fix the cause and prove it with the same command that failed; leave a `GDTest/` case
   behind so the regression cannot return silently.
