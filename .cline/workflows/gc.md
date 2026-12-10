---
description: Sweep the drift no single-file gate can see, and pay the debt down in small commits.
---

# Garbage collection

Technical debt compounds like interest: a dead flag, an orphan signal or a ratchet kept at
its old ceiling is cheap to fix today and expensive once a second one joins it. This command
is the periodic pass — run it at a milestone, before a release, or when a diff feels like it
is explaining the same thing twice. The principle is OpenAI's own: small, boring, fast to
review commits, run continuously, instead of one painful cleanup.

## Steps

1. **Ask the audit what drifted.** `python Tools/audit_entropy.py` — it fails on a flag no
   runtime script gates and on an `EventBus` signal nothing emits or connects, and it lists
   the flags that ship to every run and are therefore launch-ready. Both findings are real
   bugs in the sense that a reader is trusting a rollout that does not exist. Then ask where
   the work is starting, not just what is wrong: `python Tools/audit_entropy.py --grade` prints
   the bounded scorecard (folders by size, scripts past 400 lines, scripts no `GDTest/` suite
   names, the files carrying the most `#` lines) and never fails. Pick one entry from it as this
   pass's target instead of scanning the tree.
2. **Ratchet, never raise.** A `Tools/slop_baseline.json` entry may only shrink: run
   `python Tools/line_godot_slop.py --strict` and, for a file whose comment or header count
   went down, lower its entry in the same commit that removed the prose.
3. **Decide each graduation candidate.** A 100% flag with no canary is a decision, not a
   test: either keep the `enabled` line as the documented kill switch (the description must
   say so) or delete the flag, its `is_active` check and the flag-off branch together. A
   half-deleted flag is the worst of the three — the control path stays but nothing proves it.
4. **One commit per kind of debt.** A flag deletion, a signal removal and a ratchet are
   three commits, each with the gate that proves it. Paste the audit's before/after line in
   the description.
5. **Do not let this pass grow into a branch.** Three small PRs land; one large "cleanup"
   branch does not get reviewed. Anything that turns out to need new behaviour goes back to
   `/spec` and behind a flag, not into the sweep.
