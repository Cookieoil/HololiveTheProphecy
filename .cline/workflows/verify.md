---
description: Prove a changed behaviour the way a player meets it, and keep the proof.
---

# Verify

Green gates rasterise nothing and click nothing. This command is the step between "the
compiler is happy" and "I saw it work"; the full procedure is `.agents/skills/verify.md`
and the scenario language is `.agents/runbooks/ui-proof.md`.

## Steps

1. Name the feature in the player's words and open `.agents/feature-map.md`; the row gives
   the owning scripts, the playtest targets and any scenario that already exists.
2. Run the playtest that already covers it, or the whole suite with real input:
   `pwsh -File Tools/preflight.ps1 -Playtest -Summary`
3. If the change moves pixels, render before and after and let the comparator decide:
   `pwsh -File Tools/preflight.ps1 -Snapshots -Summary` then
   `python Tools/compare_snapshots.py --before reports/ui-snapshots/before --after reports/ui-snapshots/after --write-diff reports/ui-snapshots/diffs`.
4. Keep the proof: the scenario under `Tools/scenarios/` and a `GDTest/` case that pushes
   real input through `Tools/UiInteractionDriver.gd`. A gesture nobody saved is a check
   nobody reruns.
