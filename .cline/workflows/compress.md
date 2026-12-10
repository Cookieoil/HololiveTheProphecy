---
description: Compress a long session into a summary anchored to git and gate state instead of a guessed one.
---

# Compress

Use this when the conversation is long enough that Cline is about to auto-compact, or when a
debugging loop has left more thread than the question needs. It is the anchor followed by
`/smol`: the evidence is gathered from the repository first, and `-SmolPrompt` turns it into the
instruction to paste, so the summary that replaces the transcript has something true to stand
on.

This is deliberately *not* named `/compact`: Cline already binds `/compact` to its built-in
`/smol`, and that built-in would skip the checkpoint step this workflow exists for.

The failure this prevents: an auto-summary keeps the narrative and drops the evidence — the
exact failing command, the `file:line` a half-finished edit sits at, and every dead end with
the reason it failed. Those are the three things the next turn cannot re-derive.

## Steps

1. **Snapshot and build/merge the anchored summary.**
   - First run `pwsh -File Tools/session_context.ps1 -Snapshot` so `HANDOFF.md` and `reports/snapshot_state.txt` capture the latest git and gate state.
   - Then build (or iteratively merge on a 2nd/3rd compaction) the structured anchor and self-verify all four probes in one call:
     ```powershell
     python Tools/compact_summary.py --write reports/session_summary.md --verify
     # On a 2nd/3rd compaction in the same long session, merge prior decisions/dead-ends/reads:
     python Tools/compact_summary.py --merge reports/session_summary.md --write reports/session_summary.md --verify
     ```
   - Pass `--read <paths>` for key read-only files you investigated so they survive under `## Files examined`. Restorable log paths under `reports/test-logs/` and `reports/cmd-logs/` are included automatically so raw command logs can be dropped without losing tracebacks.
2. **Write `HANDOFF.md` only for what the diff cannot show:** every **Verified** line with the exact command behind it, every **Decision** with its one-line reason, and every **Dead end** with why it failed (`pwsh -File Tools/session_context.ps1 -DeadEnd "..."` appends one bullet without rewriting the file).
3. **Send the verified keep-list to `/smol`.** Run `python Tools/compact_summary.py --smol-prompt` (or `pwsh -File Tools/session_context.ps1 -SmolPrompt` for the compact single-screen version) and paste its output when `/smol` asks what to keep. Everything else (raw gate logs, tool output, exploration chatter) may go.
4. **Continue from Next step**, not the top of the task, and re-run one **Verified** command if a rebase happened since it was recorded.
5. **Probe `/smol`'s output before trusting it.** Paste the generated summary into `reports/last_summary.md` and run `python Tools/verify_summary.py --summary reports/last_summary.md`. It checks **Recall** (failing gates plus their error line or restorable log path), **Artifact** (every touched file in `git status`), **Continuation** (`Next step` names a file+edit), and **Preservation** (**Decisions** and **Dead ends** survive). On a `REDO`, pass `--patch` to print a single **Missing evidence addendum** block, paste it at the top of the summary, and re-run to confirm `KEPT`.
