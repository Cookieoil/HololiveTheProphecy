---
description: Answer "what is there and what breaks if I change it" into a file:line-anchored PLAN.md brief, then compact before the first edit.
---

# Research

The first third of Research → Plan → Implement. The procedure is
[`.agents/skills/research.md`](../../.agents/skills/research.md); this file is the slash command
that runs it and the reason it exists.

A single long session has one window, and three phases spend from it: research, plan, implement. If
they share a transcript, the searches and file dumps fill it first, and the model's recall of its own
findings degrades exactly when it starts writing code — so the plan it is following gets vaguer as
the code gets realer. The fix is not a bigger window, it is a **deliberate compaction at the phase
boundary**: research writes a small anchored file, the transcript is compressed against it, and
implementation begins in the cheapest window it will ever have.

## Steps

1. **Ask one question as a decision.** "which script owns the wave counter" is a decision.
   "understand the battle scene" is a topic and will not terminate.
2. **Answer it with the index** — `python Tools/context_pack.py <symbol or path>`,
   `python Tools/find_refs.py <name>`, `rg -n '^name\t' Docs/symbols.tsv`, `Docs/CODEBASE_MAP.md`
   then one page under `Docs/map/`. Every fact gets an anchor: `path:start-end`.
3. **Write `PLAN.md`** in the shape `.agents/templates/feature_checklist.md` gives (Goal, Findings
   with anchors, Approach, Criteria with indented `Check:` lines, Out of scope, Open questions).
   A finding with no anchor is a guess — anchor it or move it to **Open questions**.
4. **Compact before the first edit.** `pwsh -File Tools/session_context.ps1 -Snapshot
   -ForCompaction`, then `/compress` (not `/compact`: the built-in skips the snapshot). The next
   turn reads `PLAN.md` and **Next step** instead of re-searching.
5. **Stop when the brief answers its question.** Past that point it is implementation, and the
   compaction that was the whole point never happens.

If the research itself needs several long outputs, `pwsh -File Tools/digest.ps1 -- <command>` keeps
the failure-shaped lines and leaves the log on disk, and `python Tools/diff_summary.py` does the
same for a diff.

An external source - a docs page, a proposal thread, a GDC talk - is not this tree and the index
cannot answer for it: `python Tools/fetch_research.py "<url>" --digest-only` prints its title,
headings and size for one screen, and `/learn` captures it under `reports/research/` with a
`[MM:SS]` or a line anchor to cite. Keep the finding, not the page.
