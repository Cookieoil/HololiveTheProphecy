---
description: Turn a one-line request into acceptance criteria and the exact commands that prove them, before the first edit.
---

# Spec

The single-session guard against scope drift: state what "done" means as a handful of
checkable lines, plus the command behind each, *before* you write code. It is the light
version of [`.agents/templates/feature_checklist.md`](../../.agents/templates/feature_checklist.md)
for work that fits one session.

## Steps

1. In Plan mode, list the criteria as outcomes: the inputs, the behaviour a player meets, and
   what must not change. One line each. A line no command can settle is not a criterion — move
   it to **Open questions**.
2. Attach the proof to every criterion: a `GDTest/` case, a gate, a seed replay, a playtest
   scenario. Name the exact command, not "tests pass". For a code edit the default single-session
   check is `repo_verify_edits` through the `repo` MCP server — the same answer as
   `pwsh -File Tools/quick_check.ps1 -Changed` plus `pwsh -File Tools/run_test.ps1 -Changed -Digest`
   by hand, folded into one verdict.
3. Write both lists down *before the first edit*, in the exact shape `Tools/session_context.ps1`
   parses, so the plan, the progress counter and the compaction anchor are one list rather than
   three that can disagree. A feature that outlives one session keeps them in `PLAN.md` at the
   repository root; work that fits one session keeps them at the top of the **Goal** section of
   `HANDOFF.md` (or in the PR body when the work is one branch). The `Check:` line is indented
   under its own box — that indentation is what pairs a proof with a criterion, and an unindented
   one belongs to no box at all:

   ```markdown
   - [ ] <criterion as an outcome a player meets>
         Check: `<exact command>`
   ```

   `-Resume`, `-ForCompaction` and `-SmolPrompt` then print the first open box *with* its command,
   so the next turn reads the proof instead of remembering it.
4. Work in Act mode. Tick a line only with that command's output in front of you — never from
   your memory of what you built.
5. Before finishing, an unticked line is either cut from scope or reported as unfinished. Do
   not reframe it as done.
