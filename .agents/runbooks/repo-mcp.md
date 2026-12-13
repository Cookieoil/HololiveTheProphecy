# Runbook — the repository MCP server

`Tools/repo_mcp.py` serves this repository's own tools to a coding client over MCP (stdio), so a
question that needed a shell command, a PowerShell start-up and a quoting rule becomes one call
with a schema. It is a wrapper: every handler runs the script that owns the rule, so a fix to
`Tools/context_pack.py` is a fix to the tool.

## Why a hand-written server instead of an SDK

Standard library only, like every other tool in `Tools/`. The MCP SDK would add an install step
the gates do not run and a resumed session cannot count on, and the transport is small enough to
own: newline-delimited JSON-RPC on stdin/stdout, `initialize` · `tools/list` · `tools/call` ·
`ping`, and the three error envelopes (`-32700` malformed, `-32602` bad params, `-32601` unknown
method). `Tools/repo_mcp_test.py` pins the framing against the failures that are otherwise
invisible - a notification that gets answered, a stray print that desynchronises the stream.

## Register it (VS Code Cline)

Add the entry to Cline's MCP settings (`cline_mcp_settings.json`), replacing the paths with this
checkout's own:

```json
{
  "mcpServers": {
    "repo": {
      "command": "C:\\GodotProjects\\HololiveTheProphecy\\.venv\\Scripts\\python.exe",
      "args": ["C:\\GodotProjects\\HololiveTheProphecy\\Tools\\repo_mcp.py"],
      "disabled": false,
      "timeout": 300,
      "autoApprove": [
        "repo_context",
        "repo_hydrate",
        "repo_refs",
        "repo_search",
        "repo_data_lookup",
        "repo_read_symbol",
        "repo_review_bundle",
        "repo_gate_ledger",
        "repo_diff_summary",
        "repo_diagnostics",
        "repo_log_tail",
        "repo_transcript_search"
      ]
    }
  }
}
```

`autoApprove` is the cheap read-only twelve. `repo_quick_check` runs gates, `repo_verify_edits`
chains gates and can start the engine, `repo_ui_snapshot` starts the engine to render the real
screens, `repo_record_anim` starts it to record an animation frame by frame, `repo_verify_summary`
writes the summary history under `reports/`, `repo_task_progress` can add/run/remove a task, and
`repo_session` writes `HANDOFF.md`, so those stay behind a click: a write that happens unasked is
the one thing a session should have to mean. (`repo_diagnostics` is read-only for the same
reason at one remove: the `--archive` write its `lessons` mode ranks is a deliberate handoff
step, not a tool call.)
`repo_log_tail` only reads a capture log under `reports/` and never writes, so it is safe to
auto-approve; `repo_transcript_search` is the same bargain over the client's own task history, and
the one call a turn makes right after `/smol` - a read that costs a click is a recovery that gets
skipped. `repo_affected_tests` reads only, but a wrong `paths` list answers for the wrong diff,
so it asks.

## The calls

| Tool | Answers | Wraps |
| --- | --- | --- |
| `repo_context` | what is this, and what breaks if I change it (or the same block cut short with `concise`) | `Tools/context_pack.py` |
| `repo_hydrate` | the whole pre-edit packet: feature-map rows, branch rules, ADRs and suites, in one call | `Tools/hydrate.py` |
| `repo_refs` | who calls this symbol | `Tools/find_refs.py` |
| `repo_search` | where does this text appear, capped at a screen | `Tools/search_bounded.py` |
| `repo_data_lookup` | one entry of a `Data/json/` file, or the ids matching a field, not the file | `Tools/data_lookup.py` |
| `repo_read_symbol` | the exact source lines of one symbol, not the whole file | `Docs/symbols.tsv` + a sliced read |
| `repo_affected_tests` | which suites this diff can break | `Tools/affected_tests.py` |
| `repo_bg_run` | launch the sweep that outlives the shell budget, or poll it: `run` · `wait` · `status` · `tail` · `list` (a job still running is a success, not an error) | `Tools/bg_run.ps1` |
| `repo_review_bundle` | diff + suites + open checklist + red gates, for a review against the spec | `Tools/review_bundle.py` |
| `repo_diff_summary` | the change as files, counts and the declarations each touched | `Tools/diff_summary.py` |
| `repo_quick_check` | the inner loop for the files just edited | `Tools/quick_check.ps1` |
| `repo_verify_edits` | one verdict for the edit: autofix first, then scoped lint + the suites it reaches, run when asked | `quick_check.ps1 -Changed -AutoFix` + `affected_tests.py` + `run_test.ps1 -Changed -Digest` |
| `repo_session` | resume card · post-`/smol` re-anchor card · `after_compact`, the five probes and that card in one call · compaction keep-list · the `/smol` prompt · `compress_prep`, the snapshot and that prompt in one call · snapshot · the session's one-line intent · append a fact or a read finding (start the next task from a clean note with `Tools/session_context.ps1 -ResetSession`, which is a CLI mode and not a tool call) | `Tools/session_context.ps1` + `verify_summary.py` |
| `repo_task_progress` | the verification-gated task list: read it, or add/run/remove one task | `Tools/task_progress.py` |
| `repo_verify_summary` | are the five compaction probes kept by this summary - read out of the client's own transcript (JSON history or its session index) by default, so no clipboard copy | `Tools/verify_summary.py` + `Tools/transcript_search.py` |
| `repo_transcript_search` | what the conversation `/smol` replaced actually said: a bounded regex over the client's own task history, so a fact the summary dropped costs one search instead of a re-exploration (`list` answers "is there a transcript at all") | `Tools/transcript_search.py` |
| `repo_diagnostics` | the harness judging its own evidence, by `mode`: `lessons` ranks the dead ends and decisions that keep coming back · `retro` names the gate that fails most and the compaction probe that keeps losing evidence · `workflow` scores the harness itself (the suite picker's silent-empty direction, the probes, the steering budget, gate flakiness) | `Tools/session_lessons.py` · `Tools/gate_stats.py` + `verify_summary.py --stats` · `Tools/eval_workflow.py` |
| `repo_gate_ledger` | the last sweep's verdicts and failing lines | `reports/last_gate_summary.txt` |
| `repo_log_tail` | the failure-shaped lines of a capture log, not the whole file | `reports/` cmd-logs · test-logs · mcp |
| `repo_ui_snapshot` | render the real screens and name the PNGs to open, or pixel-diff two captures | `Tools/run_godot.ps1` + `Tools/snapshot_runner.tscn` + `Tools/compare_snapshots.py` |
| `repo_record_anim` | record an animation frame by frame and name the frame of every pop, snap, stall, flicker or off-window rest, with one labelled filmstrip to look at | `Tools/run_godot.ps1` + `Tools/playtest_runner.tscn` + `Tools/analyze_anim.py` |

A tool result is an error result when the command it wrapped failed, so a red gate cannot read as
a green answer. `repo_bg_run` is the one place a non-zero exit code is a *state*: `Tools/bg_run.ps1`
answers `3` for a job still running, which the handler reports as a successful read, because a
harness that treats every non-zero code as a failed call stops the turn partway through a sweep.

## The three budgets a `mode=wait` answers to

A poll holds a call open, and how long it may is the *transport's* question, not the tool's:
a shell call dies at 30 s, an MCP client's default tool timeout is 60 s, and a client that raises
that timeout can afford a call covering most of a sweep. So `wait` defaults to 45 s (inside 60),
the ceiling is 240 s and is only reached by asking for it, and `--call` — the CLI harness, which
runs *inside* a shell — is pinned to the launcher's own 20 s. `Tools/repo_mcp_test.py` pins all
three (`bg_wait_budget`), because the failure that is otherwise invisible is a poll that asks for
more time than its carrier has: it dies with no output, and from the caller's side that is a hung
tool call, not a long one.

`"timeout": 300` above is what makes the ceiling usable: with it, `{"mode":"wait","wait":200}`
answers a 282 s sweep in one or two calls instead of six. Without it the default 45 s still works — it
just costs more.

The registry itself has a byte budget: `python Tools/context_budget.py` measures the `tools/list`
payload (not the file) against `MCP_CAP` in that module, and it printed `over` until the descriptions
were trimmed. A new sentence in a tool description is charged on every request of every session, so
trim a description somewhere else rather than raise the cap.

`poll` is what makes even the cheap path safe. A running answer ends with the exact next call -
`next: repo_bg_run {"mode":"wait","job":"bg-...","wait":45,"poll":2}` - and the counter keeps that call
from being spelled like the one that printed it, because a harness stops a turn on the same call five
times in a row. An agent with nothing else to do between polls therefore repeats a *hint* that differs
each time instead of a command that does not. The wait is carried over as well: the budget the caller
just proved it can hold is the one the hint asks for, clamped to its own transport's cap.
Past five polls the hint stops being a poll at all: the answer is a `verdict:` naming `mode=tail`, the
same ceiling `Tools/bg_run.ps1` prints after its fifth `-PollSeq`. A numbered line that keeps coming
would turn the guard's own instruction into the loop it exists to stop (RT-08, RT-23).
`Tools/repo_mcp_test.py` pins all of it, and `Tools/bg_run.ps1` prints the same numbered line as
`-PollSeq` for the shell path (`.agents/runbooks/windows-terminal.md`).

## What each tool says about itself

Three things exist for the caller being a model rather than a human at a terminal (Anthropic's
*Writing effective tools for agents*):

- **`annotations` on every tool** in `tools/list` - `readOnlyHint`, `destructiveHint`,
  `idempotentHint`, `openWorldHint` (always false: nothing here reaches the network). A client
  decides from those which calls it may auto-approve and which may not be retried blindly;
  `repo_task_progress` is the one destructive tool, because `remove` deletes a task and `add` is not a
  retry, and `repo_bg_run` is also non-idempotent for the same reason - a repeated `run` launches a
  second job rather than reading the first.
- **A `next:` line on every error result**, naming the recovery instead of leaving the caller to
  re-derive it from an exit code: `repo_read_symbol` says to pass `path` when a name is declared
  twice, `repo_gate_ledger` says to run the sweep, `repo_verify_summary` says a REDO means re-running
  `/smol` with the keep-list. A handler that printed its own - `compress_prep` and `after_compact`
  both do, because the repair differs by failure - keeps it and the registry's generic line is
  withheld, so one error never reads as two different repairs. The success path carries one too
  where the next step is fixed:
  a KEPT summary ends with `next: repo_session {"mode":"reanchor"}`, because a summary that passed is
  a session that resumes and the card that resumes it is one call away.
- **`repo_session` `mode: "compress_prep"`**, the snapshot and the `-SmolPrompt` keep-list in one
  call. They are one question - "compress now" - so two calls spend a round trip on nothing a reader
  decides between; the snapshot runs first and unquiet, because the anchor landing in `HANDOFF.md`
  before the prompt is printed is the safety property, not an ordering convenience. A snapshot that
  fails ends the call and withholds the keep-list: a prompt to compact over a note that never landed
  spends the one thing `/smol` cannot give back. A failing keep-list is the smaller failure and is
  answered as its own - the anchor is reported because it is already on disk, the prompt header and
  the `/smol` invitation stay out, and the recovery is `mode=smol_prompt` rather than a second
  snapshot.
- **`repo_session` `mode: "after_compact"`**, the same idea on the other side of the compaction: the
  five probes and the re-anchor card in one call. `/smol` is reached closest to the window limit,
  which is the turn with no attention left for two rituals - so the one that can say "this summary
  lost evidence" runs first, and the card is printed either way, because a session that has just
  compacted has to continue even when its summary is thin. A REDO is an error result whose recovery
  is the addendum already in the answer, not a second `/smol` over a transcript that is gone - and
  where the miss has no line to paste (a dropped `## Session intent`, a Next step naming no file) it
  names the keep-list instead, because an addendum that is not there is not a repair.
- **`repo_transcript_search`**, the recovery the summary itself cannot offer: a bounded regex over
  the client's own task history (JSON file or session index, whichever the build keeps), so a fact
  `/smol` dropped costs one search instead of a re-exploration of the tree. It is read-only and
  auto-approved for that reason - it is the call a turn makes immediately after a compaction, and a
  recovery that costs a click is a recovery that gets skipped. `list` answers "is there anything to
  search", because a search that finds nothing and a transcript that is not there read the same and
  only one of them is repairable.
- **`reports/session_reads.txt`**, one line per declaration `repo_context` or `repo_read_symbol` has
  opened, newest last and capped. It is the half of Factory's artifact trail a compaction drops - the
  files that were *read* rather than changed - and `Tools/session_context.ps1` inlines it into
  `-SmolPrompt`, `-Reanchor` and `-ForCompaction` as *do not re-read*. Gitignored with the rest of
  `reports/`, best-effort, never a gate. `repo_session` `mode: "finding"` annotates it: the line
  records `<path> - <what the file answered>`, and a finding supersedes the bare read it explains, so
  the resumed turn gets the conclusion instead of re-opening the file to remember one sentence.
- **`reports/context_pressure.jsonl`**, one row per call with the size of the answer it returned, and
  a `context:` line naming the total *and the tools that spent it* on the boot card (`repo_session`
  `resume` / `reanchor` / `for_compaction`) once the session has taken in enough output to make an
  early `/compress` cheaper than a late summary. The window cannot
  be seen from inside a session; the sizes of the answers it asked for can. A gap of six hours
  between rows is a new session, so yesterday's reading never inflates today's number. The same
  measurement is appended to the result of the call that *crossed* the budget, once - the boot card
  is a screen a long turn may never ask for, and an automatic compaction fires without asking.
  `--mark-compaction` writes a `compact` boundary row, which `Tools/session_context.ps1 -Reanchor`
  hands out on the card pasted right after `/smol`: the reading before it belongs to a window that no
  longer exists, so the card restarts there instead of warning about it forever.

`repo_session` `mode: "intent"` is the other half: one recorded line in
`reports/session_intent.txt` naming what the session is for, stated by every later resume card and
keep-list so a summary cannot keep every path and forget the goal.

`reports/smol_keep.txt` is the third: `-SmolPrompt` writes the paths and the decision/dead-end
bullets it handed over, and `Tools/verify_summary.py`'s artifact and preservation probes read that
record instead of re-deriving a demand from `git status` and the note. A summary can only be judged
on evidence it was shown, so the one tool that knows what it printed is the one that records it -
otherwise a wide change or a note past one screen fails the check forever, which is what `--stats`
reported on both probes before the record existed.

## The cap is part of the contract

A result longer than 6000 characters is written whole to `reports/mcp/<tool>.log` and only its
head is returned, with the path in the pointer line. `reports/` is gitignored, so a capped
answer never becomes a committed artifact, and the full text stays one read away. Without the
cap, one verbose call spends the context the call exists to protect - the same reason
`Tools/digest.ps1` exists for the shell.

## What deliberately is not a tool here

`Tools/fetch_research.py` reaches the network, so it stays a shell command and does not join this
registry. Two reasons, in that order: it would be the first `openWorldHint: true` tool in a set that
currently promises the opposite (nothing here leaves the machine), and its schema would have to come
out of a 16,000-byte registry already at 99.5% of that cap. The prose answer is Armin Ronacher's -
`MCP` is for what a script cannot wrap, and a script that takes a URL and writes a file wraps itself.

## Checking it by hand

```powershell
python Tools/repo_mcp.py --list-tools
python Tools/repo_mcp.py --call repo_context '{"argument": "Core/GameUI.gd", "limit": 3}'
python Tools/repo_mcp.py --mark-compaction
```

`--call` answers on stdout and exits 1 on an error result, which is how a schema is debugged
without a client in the loop. `python Tools/repo_mcp_test.py` is the gate.
