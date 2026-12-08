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
   scenario. Name the exact command, not "tests pass".
3. Paste both lists at the top of the current **Goal** section of `HANDOFF.md` (or the PR body
   when the work is one branch), so a compaction cannot take them away.
4. Work in Act mode. Tick a line only with that command's output in front of you — never from
   your memory of what you built.
5. Before finishing, an unticked line is either cut from scope or reported as unfinished. Do
   not reframe it as done.
