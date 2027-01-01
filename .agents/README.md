# `.agents/` — the agent reference library

The always-loaded steering files (`AGENTS.md`, `.clinerules`) stay small on purpose: they
name this folder and the condition for reaching each document, and the detail lives here.
This is **progressive disclosure** — an agent reads a pointer every turn but pays the full
cost of a document only when its branch fires.

Nothing in this folder is compiled or indexed: the navigation index (`Tools/gen_code_index.gd`)
parses only `.gd` and `.tscn`, so these `.md` files are invisible to every gate.

## Start here, by branch

| You are about to… | Read |
| --- | --- |
| name a domain concept (a mechanic, a module, a test) | [`../GLOSSARY.md`](../GLOSSARY.md) |
| wonder *why* the code is shaped this way | [`adr/`](adr/README.md) |
| answer "what is this, and what breaks if I change it" in one call | `python Tools/context_pack.py <symbol or path>` |
| bring an outside source (a docs page, a proposal, a talk) in as a cited note, not a raw page | `python Tools/fetch_research.py <url> --digest-only`, or `--search "<q>"` / `--research "<q>" --digest-only` to find and batch pages in parallel ([`../.cline/workflows/learn.md`](../.cline/workflows/learn.md), `/learn`) |
| answer a side question without moving the task | [`../.cline/workflows/btw.md`](../.cline/workflows/btw.md) (`/btw`) |
| read one symbol's body without pulling its whole file into the conversation | `repo_read_symbol` (the `repo` MCP server, by `name` and optionally `path`) |
| touch a player-facing screen, or turn "fix the sidebar" into a node and a test | [`feature-map.md`](feature-map.md) |
| understand what is there before writing code, then compact at that boundary | [`skills/research.md`](skills/research.md) (`/research`) |
| hand a resolved design to a fast, literal Act model with nothing left to invent | [`skills/plan.md`](skills/plan.md) (`/plan`), [`templates/execution_plan.md`](templates/execution_plan.md) |
| run that plan to green without asking between steps | [`../.cline/workflows/execute.md`](../.cline/workflows/execute.md) (`/execute`) |
| reject a `PLAN.md` a fast model would have to guess at, before act mode starts | `python Tools/check_plan.py PLAN.md` (`skills/plan.md`) |
| change UI or a shader and need visual / interaction proof | [`runbooks/ui-proof.md`](runbooks/ui-proof.md) |
| look at the rendered screens in one call, or pixel-diff two captures | `repo_ui_snapshot` (the `repo` MCP server, `runbooks/repo-mcp.md`) |
| run a command from a shell | [`runbooks/windows-terminal.md`](runbooks/windows-terminal.md) |
| run one specific gate, or ask what a red one means | [`runbooks/gates.md`](runbooks/gates.md) |
| keep one long command's output out of the context window | [`runbooks/windows-terminal.md`](runbooks/windows-terminal.md) (`Tools/digest.ps1`) |
| read a failure out of a capture log without dumping the whole file | `repo_log_tail` (the `repo` MCP server: lists `reports/` logs, or the verdict lines of one) |
| close the loop on the file just edited, without the whole sweep | `pwsh -File Tools/quick_check.ps1 -Files <paths>` |
| set today's expected goal, or ask whether the sprint is on pace, before planning | [`../.cline/workflows/sprint.md`](../.cline/workflows/sprint.md) (`/sprint`) |
| run the whole edit loop (check + affected suites + task recitation) with a 2-strike breaker | `pwsh -File Tools/devloop.ps1` (`runbooks/windows-terminal.md`) |
| typecheck an edited `.gd` in about a quarter second, without starting the engine | `python Tools/godot_lsp_check.py <paths>` (`runbooks/gates.md`) |
| await a sweep or gate that outlives the shell's 30 s budget | `pwsh -File Tools/bg_run.ps1 -Run '<cmd>'` (`runbooks/windows-terminal.md`) |
| hydrate a whole task (map rows, scripts, rules, ADRs, suites) in one call | `python Tools/hydrate.py --feature "<query>"` |
| ask for one verdict covering the lint and the affected suites | `repo_verify_edits` (the `repo` MCP server, next row) |
| review a diff before pushing | [`standards/review.md`](standards/review.md) |
| write or fix a test | [`standards/testing.md`](standards/testing.md) |
| prove a change works the way a player meets it, then keep the proof | [`skills/verify.md`](skills/verify.md) |
| get a second opinion from a local reviewer CLI that can read the checkout, not only the diff | [`skills/agent-dispatch.md`](skills/agent-dispatch.md) |
| run a repeatable workflow (grill, tdd, diagnose, retro…) | [`skills/`](skills/README.md) |
| end or resume a long session without re-deriving it | [`skills/handoff.md`](skills/handoff.md) |
| keep a note that outgrew its budget, without losing its lessons | `pwsh -File Tools/session_context.ps1 -TrimHandoff` (archives the older bullets first) |
| start the next task from a clean note, with the old lessons archived | `pwsh -File Tools/session_context.ps1 -ResetSession` |
| check a compaction summary against the tree before trusting it | `python Tools/verify_summary.py --latest-transcript` (no clipboard) or `--summary <file>` |
| do both halves of the post-`/smol` ritual in one call: probe the summary, then the card | `repo_session` `mode: after_compact` (the `repo` MCP server) |
| compress before the window fills, with the anchor written first | `repo_session` `mode: compress_prep` (`../.cline/workflows/compress.md`) |
| decide how hard to look at a file *before* editing it | `repo_context` — its `zone:` line states the tier `Tools/review_diff.gd` only states afterwards |
| recover a fact a compaction's summary dropped | `repo_transcript_search` (the `repo` MCP server) or `python Tools/transcript_search.py "<pattern>"` (`skills/handoff.md`) |
| apply a mechanical fix instead of reading it back | `pwsh -File Tools/quick_check.ps1 -AutoFix` |
| ask which probe this checkout's summaries keep failing | `python Tools/verify_summary.py --stats` |
| ask which guardrail blind spots are still open, and what each one costs | `python Tools/redteam_guardrails.py` ([`runbooks/guardrail-redteam-cases.md`](runbooks/guardrail-redteam-cases.md)) |
| ask which MCP tools this checkout actually calls, and which only cost their schema | `python Tools/context_budget.py --tools` |
| re-orient in six lines after a compaction | `pwsh -File Tools/session_context.ps1 -Resume` |
| ask those questions as MCP calls instead of shell commands | [`runbooks/repo-mcp.md`](runbooks/repo-mcp.md) (`python Tools/repo_mcp.py`) |
| see which dead ends and decisions keep coming back | `python Tools/session_lessons.py --report` |
| ask whether the *workflow itself* regressed - the picker, the keep-list, the budget, a flaky gate | `python Tools/eval_workflow.py` (`--strict` to fail, `repo_diagnostics` `mode: workflow` over MCP) |
| audit what the harness costs and decide what to cut | [`../.cline/workflows/doctor.md`](../.cline/workflows/doctor.md) (`/doctor`) |
| ask where the sweep's time and failures actually go | `python Tools/gate_stats.py` (`reports/gate_history.jsonl`) |
| keep a plan wider than one session, with its open boxes | [`templates/feature_checklist.md`](templates/feature_checklist.md) (`PLAN.md`, read with the handoff) |
| land a green branch as a pull request, with the proof pasted | [`../.cline/workflows/ship.md`](../.cline/workflows/ship.md) |
| cut a client release (Windows / Linux / Web), or rehearse the export without publishing | [`runbooks/release.md`](runbooks/release.md) |
| sweep the drift no single-file gate can see (dead flags, orphan signals) | [`../.cline/workflows/gc.md`](../.cline/workflows/gc.md) |
| invoke a ritual as one word instead of re-writing the prompt | [`../.cline/workflows/`](../.cline/workflows) |

## Workflows (slash commands)

The repeatable rituals live in [`../.cline/workflows/`](../.cline/workflows) as slash commands, and
each has a native skill beside it in `skills/`. This table is the branch that fires one; `.clinerules`
only names the folder, because the list is paid for on every turn and this is not.

| Command | Fires when |
| --- | --- |
| `/research` | understanding comes before code — writes a `path:line`-anchored `PLAN.md` and compacts at that boundary |
| `/plan` | the work is understood and the next turn is a fast Act model — writes `PLAN.md` in the execution-plan shape, then lints it |
| `/execute` | a linted `PLAN.md` runs to green: every box executed, every `Check:` pasted, six named reasons to interrupt |
| `/learn` | an outside source (a docs page, a proposal, a talk) becomes a cited note under `reports/research/`, found with `--search` and batched with `--research` |
| `/btw` | a side question answered read-only in ten lines, ending with the step that resumes |
| `/doctor` | the harness audits itself: steering budget, MCP registry, picker, recurring dead ends |
| `/gates` | one gate is red and the command behind it is not obvious (`runbooks/gates.md`) |
| `/checkpoint` | mid-session, before a pivot or an automatic compaction (`skills/handoff.md`) |
| `/compress` | the window is filling: snapshot, then `/smol` with the anchored keep-list |
| `/verify` | prove a change the way a player meets it (`skills/verify.md`) |
| `/review` | the second-pass review before a PR (`standards/review.md`, `skills/code-review.md`) |
| `/diagnose` | a hard bug, from symptom to cause (`skills/diagnose.md`) |
| `/spec` | settle a design before code (`skills/grill-with-docs.md`) |
| `/ship` | land a green branch as a pull request |
| `/sprint` | the plan meets the clock: today's goal, the sprint's appetites, the wrap-up and retro |
| `/gc` | sweep the drift no single-file gate can see: dead flags, orphan signals |

## Layout

- `adr/` — Architecture Decision Records: the choices that are hard to reverse, surprising
  without context, and the result of a real trade-off. Read before re-litigating.
- `runbooks/` — step-by-step procedures for the long recipes the steering files summarise.
- `standards/` — the judgement calls a reviewer applies (they are read during review, not
  during implementation).
- `skills/` — small, composable workflows an agent follows on demand.
- `templates/` — copyable shapes (a feature checklist, the Plan → Act execution plan) the skills
  point at, not read on their own.

## Keeping this honest

A document here earns its place only while it changes agent behaviour. When a rule can be
checked by a tool, build the check and delete the prose (that is the `retro` skill); when a
document stops bearing on the work, delete it rather than let it sit. Keep each meaning in a
single place — if two files describe the same rule, one of them is a cache that will go
stale.
