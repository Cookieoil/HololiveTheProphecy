---
name: code-review
description: Use when a change is ready to review before a pull request, or on request to "review since X", "review my branch", "second-pass this diff".
---

# Code review

The procedure is [`.agents/skills/code-review.md`](../../../.agents/skills/code-review.md); the
judgement calls, the smell baseline and the blast-radius tiers are
[`.agents/standards/review.md`](../../../.agents/standards/review.md).

Run the repo's own reviewer first: `pwsh -File Tools/preflight.ps1 -Review -Summary`. Commit
before reviewing — the tool diffs the branch against its base, so uncommitted work is invisible
to it.
