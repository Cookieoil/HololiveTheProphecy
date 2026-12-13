---
description: Answer a side question without touching the task - read-only, one lookup, ten lines, then say what resumes.
---

# By the way

A side question is the cheapest thing a session can be asked and the most expensive thing it can
answer badly. `/btw` exists because the two existing answers are both wrong: answering it in-line
spends the step's attention and invites an edit nobody planned (`PLAN.md` grows a new box, the fast
Act model leaves the File Touch Map), and refusing it costs the user a whole context switch for one
fact. Claude Code's own `/btw` solved this by keeping the answer out of the transcript, which this
client cannot do - so the bound is the *shape* of the answer instead of its lifetime.

## Steps

1. **Decide whether it is a question at all.** "Why does the turn machine seed the RNG first?" is a
   `/btw`. "Can we add a wave counter?" is not - name the workflow that owns it (`/spec`, `/plan`,
   `/diagnose`) in one line and stop. A side answer that quietly decides work has become the work.
2. **One lookup, at most.** `repo_read_symbol`, `repo_context` or `repo_search` for the symbol or
   text being asked about; a question about Godot 4.7 behaviour gets `context7` or
   `python Tools/fetch_research.py <url> --digest-only`. Two lookups means the question was two
   questions, and the second one is worth saying as such.
3. **Answer in ten lines or fewer**, naming `path:line` for anything about this tree. No exhaustive
   history, no alternative designs, no "here is the code I would write".
4. **Touch nothing.** No file edit, no `git` command, no gate, no `PLAN.md` box, no `HANDOFF.md`
   snapshot, no `Tools/session_context.ps1 -DeadEnd`. A `/btw` that mutated state could not be
   safely run mid-`/execute`, which is exactly when it is asked.
5. **Close with the resume line.** `Resuming: <the open step and its file>`, taken from `PLAN.md` or
   the last completed action. That line is what tells the next turn - and a compaction - that the
   task never moved.
6. **Offer the record, do not write it.** If the answer is a fact the task will need again, say
   `-> record: repo_session mode=finding "<one line>"` rather than recording it unasked.

## Guardrails

- **A `/btw` never re-enters plan mode.** If the answer reveals the plan is wrong, say so in one
  line and recommend `/plan`; do not start repairing the plan inside the side answer.
- **The ten-line bound is the feature.** An unbounded answer to a bounded question is how a
  thirteen-step `/execute` run loses its place, and the user never sees the drift.
- **No gate, not even a fast one.** `quick_check.ps1` writes reports and can auto-fix; a side
  question that reddens the tree mid-step is worse than an unanswered question.
- **"I do not know from here" is a valid answer.** One line naming what would settle it beats an
  invented fact a later turn trusts.
