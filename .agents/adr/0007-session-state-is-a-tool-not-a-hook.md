# 0007. Session state is refreshed by a tool, not by an agent hook

- **Status:** Accepted
- **Decision:** The evidence a compaction destroys is written to `HANDOFF.md` by
  `Tools/session_context.ps1 -Snapshot`, and every steering fact that can be checked is a
  script or a gate — never a lifecycle hook.

## Context

Anthropic's *Claude Code Best Practices* and *Effective Context Engineering*, and OpenAI's
*Harness Engineering*, agree on the shape of a working agent setup: a short always-loaded
steering file, deterministic checks the agent can run instead of instructions it must remember,
and a summary that is anchored to recorded evidence rather than reconstructed from a
transcript ("context rot" — recall degrades as the window fills).

This project runs a single long session in the **VS Code Cline extension**, which is the
constraint that decides the mechanism: Cline's `hooks` and plugins are SDK/CLI-only and
"not applicable on VSCode and JetBrains Extension". A prose rule saying *remember to checkpoint
before compaction* is exactly the kind of instruction that is skipped under pressure, and an
automatic compaction fires without asking. So the checkpoint has to be a command anyone — the
agent, a person, CI — can run, and it has to be cheap enough to run often.

## Decision

`Tools/session_context.ps1` carries four modes over the same three parsers: the full boot
ledger, `-ForCompaction` (the keep-list a summary must preserve), `-Snapshot` (that same
evidence written into the delimited block at the top of `HANDOFF.md`), and `-SmolPrompt` (the
keep-list as the instruction to paste into `/smol`, with the branch, verdicts and open box
inlined, so the summary cannot promote a FAIL or an unchecked box). The block is the only
part of the note a tool owns; `## Verified`, `## Decisions`, `## In progress`, `## Next step`,
`## Dead ends` and `## Open questions` stay hand-written, because a tool cannot invent why an
approach failed or why a design went the way it did, and a guessed one names a different
command. `/checkpoint` and `/compress` run `-Snapshot`
first, so the note is current even when the compaction arrives mid-step.

Each changed declaration in that working set also carries the line range `Docs/symbols.tsv`
gives it, and a `.gd` file whose edit moved no declaration is named as a body-only change: a
summary that says `Core/Card.gd: func play` without the range sends the next turn through the
whole file to find it, which is the cost the anchor exists to remove.

A checkpoint is therefore not a ritual anyone has to remember. `Tools/preflight.ps1`,
`Tools/quick_check.ps1` and `Tools/run_test.ps1` refresh the block with `-Snapshot -Quiet` before
they exit, so the note is written by the command that already ran and an auto-compaction arriving
mid-run finds a block describing the tree it interrupted; the write is best-effort, so it can
never turn a green gate red. `-Verify`, `-Decision` and `-DeadEnd` append one bullet to the
matching section for the turn that already knows the answer, because those three facts — the
command that just passed, the choice just made, and the reason an approach just failed — are
exactly what a compaction destroys first and exactly what nobody types twice. All three are
idempotent: a retried command is not a second proof.

The rule a future change has to respect: **a check that can be a script is a script.** Adopting
a new agent-side ritual means adding a mode or a tool plus a case in `Tools/session_context_test.py`,
not a new paragraph in `.clinerules` — the byte cap on that file (8 KB) is the budget that keeps
every turn cheap.

## Consequences

- The note survives an unannounced compaction, and `GDTest`-free Python tests pin the three ways
  the write can go wrong: a hand-written line lost, a copied `- [ ]` box counted twice, and a
  blank line growing on every run until the diff of the note means nothing.
- Because the gate runners refresh the block themselves, the note is current without anyone
  asking; the cost is a few git calls per gate run, and the same suite pins the append modes
  against a duplicated bullet and against the seed's placeholder surviving as if it were proof.
- No dependency on a Cline feature this environment cannot run, so the same commands work in
  the extension, a terminal, or CI.
- The derived block is only as good as what git and `reports/last_gate_summary.txt` can show; a
  session that has run no gate and changed no `.gd` file gets a note that says so, which is
  honest rather than empty.
- Someone must still write the failure reason into **Dead ends** — the one section no script
  can produce.

## Alternatives considered

- **Cline PreCompact/PostToolUse hooks** — the right mechanism in the CLI, and documented for the
  extension only after this decision was taken; the constraint that still decides is that the
  extension wants a `.clinerules` *directory* holding a shebang script, and this Windows checkout
  proves neither. See **Revisited — 2026-12-09** below.
- **Cline Memory Bank (six files)** — five of its six files duplicate `AGENTS.md`,
  `GLOSSARY.md`, `Docs/CODEBASE_MAP.md` and the ADRs, and a duplicate is a cache that goes
  stale. The one thing it adds (current focus) is what this block and the handoff sections
  already are.
- **`rtk` / external output filters** — `Tools/run_godot.ps1` keeps a gate's failure-shaped
  lines under its `-Digest` flag, and `Tools/run_test.ps1` folds a green test run into one line;
  both name the full log, so a second binary in the loop would duplicate that with another
  install step.
- **Subagents** — deliberately out of scope: this project is worked in one session.

## Revisited — 2026-12-09

Someone will read this ADR and propose a hook again, so the re-check is recorded here instead of
being re-derived from the web. What was fetched, and what it settled:

- **Cline hooks** (`docs.cline.bot`) — the constraint stated above is out of date. The VS Code
  extension now discovers hooks in a `.clinerules/hooks/` directory, one file per event named
  exactly the event (`PreToolUse`, `PostToolUse`, `PreCompact`), each with a shebang and the
  executable bit; the documented example is a `PreToolUse` guard that blocks a read, edit or
  command matching a `.clineignore` pattern. The same article marks `.clineignore` itself for
  removal in favour of that guard.
- **Anthropic, *Claude Code best practices* and *Effective context engineering*** — short
  always-loaded steering, deterministic checks instead of remembered instructions, and a summary
  anchored to recorded evidence rather than a transcript. Each practice was mapped against this
  tree and already has an owner: the `.clinerules` byte cap, `Tools/quick_check.ps1` and the gate
  sweep, `Tools/task_progress.py` for "done", `Tools/session_context.ps1` with the five probes in
  `Tools/verify_summary.py`, `Tools/repo_mcp.py` for bounded retrieval, and `.clineignore` for the
  read filter. Nothing arrived that a script here does not already own.
- **Anthropic, *Effective harnesses for long-running agents*** — a feature list a session may not
  promote, a clean end state, and a progress note. That is `Tools/task_progress.py`, the sweep
  plus `Tools/verify_done.ps1 -Strict`, and `HANDOFF.md`.

The decision stands, on two constraints that the documentation update did not lift:

1. **A hook here would move `.clinerules`.** The extension looks for a `.clinerules` *directory*,
   and this checkout's `.clinerules` is a file the whole steering set is written against — Windows
   will not hold a file and a directory of one name. Turning it into a directory rewrites what
   every sentence in `AGENTS.md` and this library means by `.clinerules`, to buy a guard that
   `.clineignore` already applies to automatic context loading.
2. **The mechanism is unproven on this machine.** A hook is an extensionless file with a shebang
   and the executable bit; every shell here is PowerShell 7 on Windows, and nothing in this
   checkout shows Cline resolving an interpreter for such a file. A guardrail that silently does
   not run is worse than none: it reads as enforced. This ADR's rule is that a check a session
   depends on must be a script in `Tools/` that its own test pins.

If a later session *demonstrates* the extension running a hook on Windows, reopen this ADR rather
than appending to it. The migration is then `.clinerules` file to directory, and the guard's logic
belongs in a `Tools/` script the hook only wraps — so the same check still runs from a terminal
and from CI, which is the property this record exists to protect.

## Revisited — 2026-12-11 (the platform answers it, so the Windows spike is unnecessary)

The 2026-12-09 revision left one question open: whether Cline resolves a shebang file on this
Windows checkout. It is no longer the deciding question, because the capability is not offered to
this client at all. Reading `docs.cline.bot` again:

- **Configuration → Hooks** is a stub whose entire text is *"See details under SDK Plugins page."*
- **Configuration → Plugins**, which the stub points at, opens with *"This feature currently only
  applies to Cline SDK, CLI, and Kanban. This feature is not applicable on VSCode and JetBrains
  Extension for now."* The same page describes the mechanism: plugins are installed with
  `cline plugin install` into a plugin store (global `~/Documents/Cline/...`, per-project
  `.cline/plugins`), declared in a `package.json`'s `cline` field with a `capabilities` array of
  `tools` and `hooks`, and written in TypeScript/JavaScript — not the shebang script the earlier
  note expected.

So there are three independent reasons the hook route stays closed, and only the first is the one
this project cannot fix from inside the repository: the feature is SDK/CLI/Kanban-only, its
distribution is an npm-shaped plugin rather than a file in a rules directory, and the installed
editor has no plugin store on this machine (the client's `Documents/Cline` folder holds one MCP
settings file and nothing else). The second consequence - that a hook would not be a `Tools/`
script - breaks the invariant this ADR exists to protect: a check a session depends on must run
from a terminal and from CI, not only inside a client.

The deterministic half is therefore already the answer, and it is a tool:
`repo_verify_edits` is the `PostToolUse` lint rebuilt as a `tools/call` (autofix, scoped lint, the
affected suites, one verdict), and `-Snapshot` now enforces the note's one-screen budget itself
(`$handoffCap`, pinned equal to `Tools/context_budget.py`'s `SESSION_CAP` by a case in
`Tools/session_context_test.py`) instead of waiting for someone to remember `-TrimHandoff`. Both are
consequences of a command a session already runs, which is the property a hook was wanted for.

Reopen this ADR only if a client that does run hooks becomes the target — the migration is then
`.clinerules` file to directory plus a plugin entry point in TypeScript, and the guard's logic stays
in `Tools/` where the terminal and CI can reach it.
