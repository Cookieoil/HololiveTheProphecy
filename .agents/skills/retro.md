# Skill — retro

**Use when** a session is done and the goal is for the *next* session to go better. You are
proposing improvements to the agent's **environment**, not to the code.

## Steps

1. **Read the session's primary sources.** The conversation (or the specified session), the
   commands that were run, and the repo's own guardrails (`AGENTS.md`, `.clinerules`,
   `.github/workflows/`, `Tools/preflight.ps1`).

2. **Collect candidates**, then present them **most severe first**. Categories:

   - **Navigation** — how hard was it to find the right file? A hidden dependency? Would a
     pointer help? *Use when* finding one piece of information took a long time. (Check for a
     stale index: `godot --headless --path . --script res://Tools/check_navigation.gd`.)
   - **Automated checks** — is there a mistake an existing or new check could have caught? Read
     the repo's own check command first, so a check that exists but is unwired or silently
     broken is the finding, not a reinvention. A repo with no guardrail is itself a finding.
     Start from the record rather than from memory: `python Tools/gate_stats.py` ranks the gates
     in `reports/gate_history.jsonl` by failure rate and by average duration, so "the sweep is
     slow" and "this gate keeps going red" become numbers with a name attached.
   - **Coding standards** — should a reviewer gain a rule? Classify the violation: a
     **mechanical** one (a fixed pattern, a banned API, a file-location rule) gets a
     deterministic check — a linter rule, a pre-commit hook, a gate — *full stop*. Reserve
     prose standards for genuine **judgement calls**.
   - **`AGENTS.md` / steering** — a line too long to stay relevant, a rule that belongs in a
     check, a no-op the model already obeys by default. *Use when* the steering files swelled.
   - **Tool economy** — an expensive, token-inefficient call that could be streamlined.
   - **Information access** — a crucial signal the agent could not see (logs, a read-only
     view). *Use when* an answer was not available.

3. **Default to building the check.** A mistake repeats until a gate catches it; prose is the
   last resort.

4. **Read the recurrence record before proposing a rule.** `python Tools/session_lessons.py
   --report` ranks this repository's archived `## Dead ends` and `## Decisions` by approach, so
   "the same mistake keeps happening" is a count with the branch beside it instead of an
   impression. Archive first (`--archive`) when the note about to be overwritten is the only copy;
   a course that failed twice is the one worth a rule, and the report says so. With the `repo` MCP
   server registered, `repo_diagnostics` `mode: lessons` is that ranking in one call; `mode: retro` adds
   the gate failure rates and the compaction-probe rates beside it, so the rule to write, the gate
   to fix and the keep-list line to tighten are read together (`.agents/runbooks/repo-mcp.md`).

## Reference

- **Implementation vs review.** The implementation agent carries the most context pressure
  (exploration, code, debugging); the review agent the least (it receives a diff). So the
  *review* agent should impose coding standards, and the implementation agent should keep
  navigating.
- **Where things live.** `AGENTS.md`/`.clinerules` are pushed into every turn: keep them
  sparse, mostly navigation pointers. Standards are read during review. Docs are referenced by
  other files. A skill's description is what enters context, so name them for when they fire.
- **The sharpest retro move** is turning a repeated agent mistake into a deterministic gate
  here (a new `line_godot_slop.py` rule, a navigation pointer, a playtest scenario) and then
  deleting the prose that described it.
