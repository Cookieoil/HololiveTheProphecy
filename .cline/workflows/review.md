---
description: Second-pass review of the branch against main before a pull request.
---

# Review

The judgement calls are in `.agents/standards/review.md`; the workflow around them is
`.agents/skills/code-review.md`. This command is the mechanical half.

## Steps

1. Commit first — the review diffs the branch against its base, so uncommitted work is
   invisible to it.
2. `pwsh -File Tools/preflight.ps1 -Review -Summary` — the high-signal rules fail the run
   under `--strict`; `Tools/review_diff.gd` also prints the blast-radius tier and the
   measured fan-in, which is how much line-by-line reading the change earns.
3. Read the report against the Standards/Spec axes and name the least-sure risk in the PR
   body: say what would break and how you would notice, not that you are confident.
4. Fix findings on the branch. Do not weaken the rule that caught them.
