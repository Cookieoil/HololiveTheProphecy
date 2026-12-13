---
description: Second-pass review of the branch against main before a pull request.
---

# Review

The judgement calls are in `.agents/standards/review.md`; the workflow around them is
`.agents/skills/code-review.md`. This command is the mechanical half.

**Run this in plan mode, not in the mode that wrote the code.** The point of a separate reviewer is
a different model family with fresh eyes: a fast Act model grading its own diff misses the same
thing twice, and the two-model handoff is the one place that asymmetry is free.

## Steps

1. Commit first — the review diffs the branch against its base, so uncommitted work is
   invisible to it.
2. `pwsh -File Tools/preflight.ps1 -Review -Summary` — the high-signal rules fail the run
   under `--strict`; `Tools/review_diff.gd` also prints the blast-radius tier and the
   measured fan-in, which is how much line-by-line reading the change earns.
3. Cross-check the diff against the acceptance criteria. When `PLAN.md` or `HANDOFF.md` holds a
   `- [ ]` list, every open box is either finished in this diff with a **Check** command that
   passed, or it is explicitly listed as out of scope in the PR body — an unchecked criterion
   that the diff silently skipped is the scope creep the checklist exists to stop. Do not tick a
   box whose command you have not seen pass this session. A `[x]` the diff does not support is a
   worse finding than an open box: it is a claim `/execute` made and this pass has to disprove.
4. Read the report against the Standards/Spec axes and name the least-sure risk in the PR
   body: say what would break and how you would notice, not that you are confident.
5. Fix findings on the branch. Do not weaken the rule that caught them.
