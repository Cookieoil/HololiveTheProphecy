---
description: Audit the harness itself - steering budget, MCP registry, workflow picker, recurring dead ends - and separate what an agent may fix now from what needs a human decision.
---

# Doctor

A coding harness has a half-life. Models improve, the harness gains capabilities, the codebase
moves, and the instructions written for last quarter's model stay behind - paid for on every turn
and quietly wrong. Addy Osmani calls the fix routine self-audit; Armin Ronacher and Peter Steinberger
both prune their setup instead of growing it. This repository already measures the cost
(`Tools/context_budget.py`), the workflow's own health (`Tools/eval_workflow.py`) and the dead ends
that keep recurring (`Tools/session_lessons.py`); `/doctor` is the one pass that reads them together
and decides what to cut.

`/gc` is the sibling and the boundary is sharp: `/gc` pays down **code** debt (dead flags, orphan
signals, ratchets). `/doctor` pays down **steering** debt - the prose, the schemas and the tools the
agent itself is made of.

## Steps

1. **Measure what every turn pays.** `python Tools/context_budget.py --tools` prints the
   always-loaded docs against their caps and the MCP registry against `MCP_CAP`, plus the tools no
   recorded session ever called. A doc over its cap and a never-called tool are the two silent
   taxes; both are printed with the number that makes the decision arguable.
2. **Ask whether the workflow regressed.** `python Tools/eval_workflow.py` - a suite picker that
   answers a runtime change with nothing, a compaction record older than `HEAD`, a gate flaking past
   its threshold. `--strict` turns the same checks into a failing exit, which is the version CI or a
   pre-push run should use.
3. **Read the recurring dead ends.** `python Tools/session_lessons.py --report` ranks the approaches
   that keep failing. A dead end seen three times is a missing rule or a missing tool, not bad luck:
   the fix is a gate, a script or one `# TAG:` line, and the rule that repeats is the one to write.
4. **Ask where the sweep's time goes.** `python Tools/gate_stats.py` names the slowest gate and the
   one that fails most (`reports/gate_history.jsonl`). A gate that fails half the time is teaching
   sessions to ignore it; that is a gate bug, not a discipline problem.
5. **Separate the findings into two piles** before touching anything:
   - **Safe now** - a mechanical fix with no judgement: `pwsh -File Tools/session_context.ps1
     -TrimHandoff` for a note past its screen (a note still past its cap after that trim is stale
     task evidence - `-ResetSession` when the task ends), `pwsh -File Tools/quick_check.ps1 -AutoFix`
     for the exec bit and ruff's fixes, a ratchet lowered in `Tools/slop_baseline.json` for a file
     whose comments went down. Do these in the pass.
   - **Needs a decision** - retiring a tool from `Tools/repo_mcp.py` and its row in
     `.agents/runbooks/repo-mcp.md`, shrinking or splitting a document, deleting a skill or workflow
     that stopped changing behaviour. Present these as a list with the measured number beside each,
     and wait: an unasked deletion of a rule is the one edit a harness cannot review.
6. **Act on one pile, commit once.** One commit per kind of finding, each with the command that
   proves it. Then re-run `context_budget.py` and quote the before/after line in the message.

## Guardrails

- **Never raise a cap to fit a document.** The caps are the mechanism; a paragraph that does not fit
  belongs in `.agents/` where it is free until its branch fires, not in the always-loaded file.
- **A tool is retired on evidence, not on one quiet week.** `--tools` says exactly this: retire a
  schema only when a real task never reaches it. Five never-called tools across a few days is a
  hypothesis; a month of tasks that never needed one is the evidence.
- **Never delete a gate to shorten the sweep.** The sweep is the only thing between a wrong line and
  every player; a slow gate is optimized, not removed (`.agents/runbooks/gates.md` names the command
  behind each one).
- **A rule earns its place by changing behaviour.** If deleting a workflow or a skill changes nothing
  in a session that would have used it, the deletion was correct and its cost drops on every later
  turn - that is the whole point of the audit.
- **This pass does not grow.** It ends with fewer bytes, fewer tools or fewer documents than it
  started with, or with a written reason each one stays.
