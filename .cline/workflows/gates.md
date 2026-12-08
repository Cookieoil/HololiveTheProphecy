---
description: Run the gate sweep and report one line per gate, then fix the root cause of a red one.
---

# Gates

The gates CI runs are listed in `.clinerules`. This command is the order to run them in.

1. **Inner loop first** while the edit is still moving:
   `pwsh -File Tools/preflight.ps1 -Fast -Summary` — compile, navigation index, anti-slop
   lint, ruff. One line per gate; a failure replays that gate's own log.
2. **One suite, not the sweep**, for the behaviour you touched:
   `pwsh -File Tools/run_test.ps1 -List` then `pwsh -File Tools/run_test.ps1 -Suite <name>`.
3. **The full sweep before committing**: `pwsh -File Tools/preflight.ps1 -Summary`.
4. **Then prove the sweep is still about this tree**: `pwsh -File Tools/verify_done.ps1 -Strict`
   must print `VERIFIED`. It reads `reports/last_gate_summary.txt` and fails on a recorded
   FAIL, on any change newer than the ledger, and on a `-Fast` sweep passed off as full —
   the one failure a long session cannot see for itself. `-Proof` prints the PR block.
5. **A red gate is a root cause, never a threshold**: do not baseline, suppress or loosen a
   check to get green — `Tools/slop_baseline.json` and the ruff rule set are one-way ceilings.
6. State what ran in the commit body or PR proof: the exact command, not "tests pass".

Anything under `Scenes/` or `Shaders/` also owes gate 13 (real input) — start at
`.agents/runbooks/ui-proof.md`.
