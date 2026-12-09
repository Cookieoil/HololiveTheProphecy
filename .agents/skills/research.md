# Skill — research

**Use when** a task needs understanding before it needs code: "where does this actually live",
"what breaks if I change it", "which of these two approaches fits the tree". It is the first third
of Research → Plan → Implement, and its output is a file, so the implementation turn reads an
anchor instead of re-deriving a search.

The failure it prevents is the one that costs the most in a single long session: research, plan and
implementation all sharing one transcript, so the window fills with search noise before the first
edit and the agent's recall of its own findings degrades exactly when it starts writing code
(Anthropic, *Effective Context Engineering*: recall falls as the window fills — keep the window
short by compacting deliberately, not by waiting for the auto-summary).

## Steps

1. **State the question as a decision**, not a topic: "does the turn machine own the wave counter,
   or does `BattleScene`?", "which script draws the sidebar?". One question per run; a second
   question is a second run.
2. **Answer it with the index, not by opening files.** All four are bounded, and each prints an
   anchor the implementation turn can use directly:
   - `python Tools/context_pack.py <symbol or path>` — index row, map doc, labelled callers, the
     affected suites, in one call.
   - `python Tools/find_refs.py <name>` — every use with the declaration that encloses it.
   - `rg -n '^name\t' Docs/symbols.tsv` — the `path:start-end` of a symbol, so the read is a range.
   - `Docs/CODEBASE_MAP.md` — the overview, then one page under `Docs/map/`.
   A long command's output goes through `Tools/digest.ps1`; a diff through `Tools/diff_summary.py`.
3. **Write the brief to `PLAN.md`** at the repo root, in the shape the tooling already parses
   (`.agents/templates/feature_checklist.md`):
   ```markdown
   # Research: <the decision>
   Goal: <what is true when this is answered>
   ## Findings
   - <fact> — `<path:start-end>`
   ## Approach
   - <the shape of the change, one line per step>
   ## Criteria
   - [ ] <outcome a player or the engine meets>
         Check: `<exact command>`
   ## Out of scope
   ## Open questions
   ```
   **A finding with no anchor is a guess**: if it has no `path:line` behind it, either go and get
   one or move it to **Open questions**. `Tools/session_context.ps1` reads the criteria boxes and
   prints the first open one *with* its Check command, which is what makes the plan survive a
   compaction.
4. **Compact at the boundary, before the first edit.** `pwsh -File Tools/session_context.ps1
   -Snapshot -ForCompaction` writes the anchor, then `/compress` replaces the transcript with a
   summary standing on it. The implementation turn starts from `PLAN.md` plus **Next step** — its
   cheapest, most accurate moment — instead of from a window two-thirds full of search results.
5. **Stop when the brief answers its question.** A research run that keeps going becomes the
   implementation, and the compaction it was meant to enable never happens.

## What this is not

Not a substitute for `/spec` (which turns a request into criteria) or `/diagnose` (which explains a
failure). Research answers *what is there*; spec decides *what done means*; neither writes code.
