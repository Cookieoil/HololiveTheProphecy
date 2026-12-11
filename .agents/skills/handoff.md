# Skill — handoff

**Use when** a session is ending (or its context is about to be compacted) and the next
session must pick up without re-deriving what this one learned — or when you are *starting* a
session and need to orient in one read instead of five greps.

The artifact is `HANDOFF.md` at the repo root: gitignored session state the agent can still read
(unlike `reports/`, which `.clineignore` hides), rewritten every session so it is the current
state and never a log. `Tools/session_context.ps1` prints it alongside the branch, the working
tree and the last five commits.

## Write the handoff (end of a session)

1. Run `pwsh -File Tools/session_context.ps1` and copy the branch and short HEAD into the note.
2. Fill the template below in its fixed sections. Every line is one decision, one command that
   passed, or one dead end — verbose prose is a tax the next session pays on its first turn.
3. Do not mark anything "done" you have not seen pass. A green claim with no command behind it
   is the exact failure this artifact exists to prevent.
4. Overwrite the file. History belongs in git, not in a note that grows a screen at a time.
   Before the overwrite, keep the half that will not survive it: `python Tools/session_lessons.py
   --archive` copies **Dead ends** and **Decisions** into `reports/session_lessons.jsonl`, and
   `--report` ranks them by approach so a rule that keeps failing is a count rather than a memory
   (`.agents/skills/retro.md`).

## Start the next task (the same task tree, a new session)

`pwsh -File Tools/session_context.ps1 -ResetSession` is the mechanical half of "overwrite the file",
for the turn that is starting something new rather than resuming: it archives the note's **Dead ends**
and **Decisions** first (so the rewrite cannot delete them), clears the per-task trails under
`reports/` (intent, read and findings trails, the context-pressure log, the snapshot baseline) and
rewrites `HANDOFF.md` as the seeded skeleton. It refuses while the note still owes a `- [ ]` box or
while the archive itself failed — either way that rewrite would delete work, so `-Force` is the
caller saying it accepts the loss, and a plan wider than one session in `PLAN.md`, which the reset
never touches. Record the new goal with `-Intent` and the note is a working note again instead of a
transcript of the last one.

## Resume from the handoff (start of a session)

0. Read the boot card first: `pwsh -File Tools/session_context.ps1 -Resume` is the whole ledger cut
   to six lines — the branch at its commit, the gate verdicts with only the failing lines, the next
   open box *with the Check command that closes it*, the note's **Next step**, and how many dead
   ends are still on the list. It is the cheap orient; drop to the full ledger when it raises a
   question. (Both shortcuts are also editor tasks - `Session: Resume card` and
   `Session: Copy /smol keep-list to clipboard` in `.vscode/tasks.json`, where a checkout has it.)
1. Run `pwsh -File Tools/session_context.ps1` and read the branch, the tree and the note. It
   also prints `reports/last_gate_summary.txt` — the `PASS`/`FAIL`/`SKIP` line of every gate
   in the last sweep — so the note's **Verified** lines start from a recorded verdict rather
   than a remembered one.
2. Re-run the command the note lists under **Verified** to confirm the state still holds — a
   test that passed yesterday can fail after a rebase, and trusting it silently hides the drift.
3. Start at **Next step**, not at the top of the task. If the note is missing or stale, say so
   before exploring, so the divergence is visible rather than rediscovered.

## Checkpoint mid-session (before a pivot or a compaction)

The mechanical half is `pwsh -File Tools/session_context.ps1 -Snapshot`: it rewrites only the
delimited block at the top of the note (branch, gate verdicts, the changed `.gd` declarations, the
artifact trail of every other file the tree created, modified or deleted, and the
open boxes) and carries every hand-written line through untouched, so the evidence is on disk
before an automatic compaction drops it — with no hook to install, because Cline's hooks are
CLI/SDK-only (`../adr/0007-session-state-is-a-tool-not-a-hook.md`). It also records a baseline
(commit, tree fingerprint, gate verdicts) in `reports/snapshot_state.txt`, so the second or third
compaction in one long session is told only what moved since instead of re-summarising settled
work. `Tools/preflight.ps1`,
`Tools/quick_check.ps1` and `Tools/run_test.ps1` call it as `-Snapshot -Quiet` before they exit,
so the block is already current when a compaction interrupts a run.

The same file serves a second purpose in a single long session: rewritten *before* the
conversation is compacted or the work switches subtask, it is the summary the compaction
would otherwise reconstruct from a lossy log. The `/checkpoint` workflow in
`.cline/workflows/checkpoint.md` runs this list; `/compress` in `.cline/workflows/compress.md`
writes the note and then runs `/smol`, so the generated summary stands on recorded facts
rather than the transcript (it avoids the `/compact` name because Cline already binds that to
its built-in `/smol`). `Tools/session_context.ps1` parses the checklist boxes out of the
note and prints the open ones, each with the `Check:` command indented under it, so an unchecked
`- [ ]` line surfaces as the next step instead of being summarised away - and the proof that
closes it travels with it rather than being remembered. Its `-ForCompaction` switch is the same
read cut to the keep-list:
the gate ledger as counts plus only the failing lines, the first open box, the symbols the
working tree has changed (read from the diff, so a session that wrote no note still shows its
work in progress), the artifact trail of every other file the tree created, modified or deleted
(read from `git status`, so a JSON balance edit or a shader is not invisible for having no
declaration), and the **Verified**, **Decisions**, **In progress**, **Next step**,
**Dead ends** and **Open questions** sections verbatim — a paraphrase of the command that
failed names a different command. `-SmolPrompt` is the other half of that pair: instead of the
evidence to read, it prints the instruction to send, with the branch, the verdicts, the working
set, the artifact trail, the open box and the note sections already carrying bullets (with their
counts) inlined, so the summary cannot restate a FAIL as done or drop a file it was never told
about.

1. Update the sections in place — **Verified**, **Decisions**, **Dead ends** and **Next step**
   first, because those are what a summary loses: the exact failing command, the reason a design
   went the way it did, the approach already ruled out, the file plus edit you were mid-way
   through. One fact needs no rewrite at all: `-Verify "<command> - <what it proved>"`,
   `-Decision "<choice> - <why>"` and `-DeadEnd "<approach> - <why it failed>"` append a single
   bullet, idempotently, so they are safe to run the moment the fact is known — the entry is taken
   literally, because PowerShell eats backticks before the value arrives.
2. Carry a **Verified** line forward only while its command still passes; a command whose
   result you have not seen since the last rebase moves to **Open questions**.
3. Keep the screen. A checkpoint that grows into a transcript is a second conversation to
   read at the start of the next one.

### When the summary lost the one fact you need

A compaction is lossy by construction, and the keep-list only protects what it was handed. When the
resumed turn needs a detail the summary never carried — the exact stack trace, the parameter that
was wrong, the reason a design was rejected — the transcript may still be a file:

```powershell
python Tools/transcript_search.py "<the line you remember>"   # bounded hits, one per line
python Tools/transcript_search.py --locate                    # where the history is, or why it is not
```

That is Cursor's *Dynamic context discovery* applied to a compaction: degrade the summary, keep the
evidence greppable. It searches the coding client's own task history, and it claims a task only when
the transcript names **this** checkout's absolute path, so a scratch tree or a second clone is never
answered with another workspace's conversation. A client that persists no history says
`no transcript` rather than `no matches` — the first is a fact about the client, the second about the
search. Reach for it *before* re-exploring the tree, because re-deriving is the cost a summary was
supposed to save.

## Template

```markdown
# Handoff
- Branch / commit: <branch> @ <short-sha>
- Goal: <one sentence: what "done" means>

## Verified (ran and passed)
- `<exact command>` — <what it proved>

## In progress
- <file>:<symbol> — <what is half-done, and what is left>

## Next step
- <the single next concrete action: file plus edit>

## Dead ends (do not retry)
- <approach tried> — <why it failed>

## Decisions (made in this session)
- <choice you made> — <why, in one line>

## Open questions / assumptions
- <what a reviewer must decide, or what you assumed>
```

## Reference

- A feature that spans several sessions also gets a checklist, so scope cannot quietly grow and
  "done" is measured one criterion at a time: see
  [`../templates/feature_checklist.md`](../templates/feature_checklist.md). When it outlives one
  session keep it in a gitignored `PLAN.md` at the repo root - `Tools/session_context.ps1` reads
  `PLAN.md` and `HANDOFF.md` as one checklist, so the durable plan and the session note cannot
  disagree about what is still open.
- Automatic compaction keeps the conversation flowing but drops the branch name, the exact
  failing command and the "do not retry" list; this note is what survives the reset.
- Keep it to a screen. A handoff nobody reads is a handoff nobody wrote.
