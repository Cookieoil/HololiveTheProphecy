# Runbook — running commands on Windows (PowerShell 7)

The default integrated terminal is PowerShell 7 from `$env:USERPROFILE\Tools\PowerShell7`
(upgraded from PS 5.1, whose shell integration never reported command completion).

## A freshly opened shell may have a stale PATH

A shell that a harness, the Kanban board or a GUI launcher started inherits the `PATH` its launcher
had, which can be a few system directories - so `pwsh`, `rg`, `fd`, `uv`, `gh`, `node`, `gdformat`
or `jq` read as "not recognized" over a machine where each one runs. For interactive commands,
prepend the user-space toolchain:

```powershell
$env:Path = "$env:USERPROFILE\Tools\PowerShell7;$env:USERPROFILE\Tools\bin;$env:USERPROFILE\.local\bin;C:\Program Files\GitHub CLI;C:\Program Files\nodejs;C:\ffmpeg;" + [Environment]::GetEnvironmentVariable('Path','Machine')
```

`Tools/preflight.ps1` no longer needs the prepend: it appends the persisted Machine and User `PATH`
after the inherited entries (the same rule `Tools/repo_mcp.py` applies to its children), because
node, deno, psql, gitleaks and actionlint installed after a launcher started were invisible to every
gate - three `FAIL` and three `SKIP` over a host running all six. An explicit `PATH` still wins.

Ask what the sweep itself resolves without running a gate:

```powershell
pwsh -File Tools/preflight.ps1 -Toolchain
```

One line per tool (`git`, `python`, `pwsh`, `godot`, `node`, `deno`, `psql`, `actionlint`,
`gitleaks`, `ruff`), `MISSING` where the host has none, and exit 1 only when a tool every gate needs
is absent; `Tools/preflight_test.py` pins the precedence.

`gh` is installed and authenticated as `Cookieoil`, so `gh pr create`, `gh pr checks`,
`gh pr merge`, `gh run list` and `gh api` work as-is; re-run `gh auth login` only if
`gh auth status` reports otherwise.

## Godot is a GUI-subsystem binary

Steam's `godot.exe` never lets PowerShell wait for it, and `$LASTEXITCODE` stays empty — a
gate can *look* failed while it actually passed. Launch each gate with
`Start-Process -Wait -PassThru` and judge `.ExitCode`; that is exactly what
`Tools/preflight.ps1` does.

## Running one Godot command without scratch files

Re-deriving that dance for a single gate, or hand-rolling `-RedirectStandardOutput` into
`foo.log`, is how the repo root fills with stray `*.log` / `*.err` / `*.txt` evidence files.
`Tools/run_godot.ps1` wraps it: it resolves the binary (honouring `-Godot`), runs the
remaining arguments through `Start-Process -Wait -PassThru`, echoes stdout/stderr captured in
the OS temp dir (never the working tree), and exits with Godot's own code:

```powershell
pwsh -File Tools/run_godot.ps1 --headless --path . --script res://Tools/check_scripts.gd
pwsh -File Tools/run_godot.ps1 --headless --path . res://Tools/validator.tscn -- --strict
if ($LASTEXITCODE -eq 0) { 'green' }
```

Use it whenever you want one gate's output inline instead of the whole `preflight.ps1` sweep.

## A new `class_name` needs one `--import` before anything can name it

The engine reads `.godot/global_script_class_cache.cfg` at startup and only the editor scan
rewrites it, so a `class_name` script created on disk is invisible to the very next headless run:
`check_scripts.gd` fails with `Identifier "X" not declared in the current scope`, and
`Tools/godot_lsp_check.py` reports the same thing as its stale-cache note (exit 2). One command
fixes both:

```powershell
pwsh -File Tools/run_godot.ps1 --headless --path . --import
```

It is also what a CI runner does before its gates, so a cache the local editor happens to hold is
never the thing a green sweep depends on.

## Keeping a long command's output out of the context window

`Tools/run_godot.ps1` and `Tools/run_test.ps1` own Godot and gdUnit4. Everything else an agent
runs ad-hoc — `git diff` after a refactor, `ruff`, `rg`, `psql` — still arrives at full length,
and in a single long session that is the largest single source of context rot. `Tools/digest.ps1`
runs one command, writes the whole log to `reports/cmd-logs/`, and prints only the failure-shaped
lines plus a verdict line naming the log:

```powershell
pwsh -File Tools/digest.ps1 -- git --no-pager diff --stat HEAD
pwsh -File Tools/digest.ps1 -Keep 'error|Failed' -Max 60 -- ruff check Tools/
pwsh -File Tools/digest.ps1 -Tail 20 -- psql -d scratch -f Server/supabase/tests/migrations_test.sql
```

It starts the command directly with an `ArgumentList` (no shell re-parse, so an argument with a
space survives) and exits with that command's own code — so it never turns a failure into a pass.
A pipe or a redirect inside the command is not supported: compose it in a script, or run it
plainly and read the log. `-Keep`, `-Max` and `-Tail` are the only knobs, and a command that
matched nothing says `OK: <n> line(s)` rather than printing nothing.

There is no `--quiet` flag to build on any of these wrappers: `-Summary` and `-Digest` exist
because gate output is evidence to read when a gate fails and noise when it passes.

## Fast pre-commit back-pressure

`.githooks/pre-commit` runs the sub-second checks (anti-slop lint, ruff, localization
token/BBCode validity, and a refusal of scratch files like `reports/` or a Godot `~` temp), plus
— only when a `.gd`/`.tscn`/`.tres` is staged (added, modified, renamed *or deleted*: a removed
script leaves its `Docs/` page behind) and godot is reachable — the two engine gates a
compacted session forgets: the compile sweep and the `Docs/` index check. Set `GODOT_BIN` when
godot is not on PATH (`-Godot` is what the wrapper actually takes); a missing engine prints that
the two were unchecked rather than passing them silently. It is opt-in per clone; enable it with:

```powershell
git config core.hooksPath .githooks
```

The full gate sweep in `Tools/preflight.ps1` and CI still owns everything the hook skips.


## Two traps when detaching a run

A detached `pwsh -File Tools/preflight.ps1` inherits the **session** PATH, so after
prepending the toolchain above (which drops Steam's entry) it exits at once with
`Godot executable not found: godot`. Pass `-Godot` explicitly.

`Start-Process -ArgumentList` joins array elements with spaces **without quoting them**, so a
path with a space is silently split — `-Godot C:\Program Files (x86)\...\godot.exe` reaches
the child as `-Godot C:\Program` and preflight exits with
`Godot executable not found: C:\Program`. Give the path element its own quotes:

```powershell
$g = '"C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.exe"'
Start-Process pwsh -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','Tools/preflight.ps1','-Godot',$g
```
## A pipe-capturing caller needs the launcher's real host, not `$env:OS`

`Tools/bg_run.ps1` returns in about 0.4 s with a job id even when the caller captures stdout and reads to
**EOF** - `preflight.ps1 -Summary` does exactly that for every gate - because on Windows it detaches the
runner with `Start-Process -WindowStyle Hidden`, and `Start-Process` with no redirection goes through
`ShellExecute`, which hands the child no inherited handles. The Unix branch cannot do that (a forked child
keeps every inherited fd), so there the runner's two streams are redirected into
`reports/bg/<job>.runner.{out,err}.log`: the same detachment by another road.

That distinction rests on knowing the host, and the launcher used to read it out of `$env:OS`. A shell that
exports `OS=Linux` - an agent harness can, and this suite's own Unix branch test used to - then took the Unix
branch *on Windows*, where `-RedirectStandard*` forces `UseShellExecute = $false` with `bInheritHandles =
TRUE`: the runner inherited the caller's stdout pipe and a 5 s job held the caller **6.2 s** instead of
returning a job id in 0.4 s. Both timings measured here; the launch now asks the runtime (`$IsWindows`, and
`PSEdition` for Windows PowerShell 5.1), and `Tools/bg_run_test.py` launches a live 4 s job with `OS=Linux`
exported so a regression fails in the local loop.

The hook that forces the Unix detach shape is `BG_RUN_FORCE_UNIX_DETACH=1`, never `$env:OS`. And read a
job's output with `-Wait`/`-Status`/`-Tail` rather than `| Out-String`, because those bound the wait where a
pipe read does not.

The wrong value can also arrive from outside this repository. VS Code's extension host was found exporting
`OS=Linux` on this Windows machine, and every terminal it starts inherits it - so the leak reaches python,
node, deno and any helper that branches on the variable, not just `bg_run.ps1`. Three layers repair it:
`.vscode/settings.json` sets `"OS": "Windows_NT"` under `terminal.integrated.env.windows` (local, gitignored -
a fresh clone wants that line too, or the shell hands the leak on); `Tools/preflight.ps1` and
`Tools/bg_run.ps1` write the runtime's answer before they launch children, covering a sweep and a detached
job even under a shell that was already wrong; and `Tools/pwsh_lint.py` is a gate that refuses any `.ps1`
which *reads* the variable, while allowing the assignment.

The same launcher truncates two more variables, and the cost is a phantom "tool not found" rather than a wrong
branch. This workspace's Cline host handed the MCP server `PATHEXT=.CPL` and no `ComSpec`, so `Get-Command`
searched exactly one extension: `node`, `deno`, `actionlint`, `gitleaks` and `psql` all read as absent over a
machine that runs each one, and `git` reported the checkout as "not inside a git repository". `PATH` was
intact throughout - the executable was reachable and its extension was not searched. Three layers repair this
too: `Tools/repo_mcp.py` (`repaired_executable_resolution`, the environment every shell tool it spawns gets),
`Tools/bg_run.ps1` and `Tools/preflight.ps1` (the same restore before they launch a child, so a job launched
from a bare shell and one launched through the MCP server see the same toolchain). Diagnose it with
`pwsh -File Tools/preflight.ps1 -Toolchain`, which prints `MISSING` per tool without running a gate.



## A `git` command blocks on a pager nobody set

`git log`, `git diff` and `git show` hand their output to `core.pager`, and with no pager configured on
this host `less` starts and waits for a keypress that never comes. The call does not fail: it sits until
the harness's own timeout (300 s in this client) and comes back as `proceeded while leaving it running`.
Measured across forty sessions, 52 calls hung that way, nearly all of them an ordinary
`git log -n 15 --oneline` or `git diff --stat`.

The fix is one setting, and it belongs to the checkout rather than to each call:

```powershell
git config --local core.pager cat          # this repository; `--global` if you want it everywhere
git --no-pager log -n 15 --oneline         # one command, no setting
$env:GIT_PAGER = 'cat'                     # one shell session
```

`Tools/digest.ps1` already runs git with `--no-pager`. `python Tools/session_health.py` counts the hung
results, so a session that keeps doing this says so on its own card (RT-23).

## The model's context window is a setting in `~/.cline/data/settings/models.json`

Cline reads a per-model `contextWindow` from its own settings store, and an entry there overrides what
the upstream model would allow - so a window pinned far above what a task needs turns every audit into
a cache miss billed on the whole prefix. Raise it only as far as the work justifies, and keep the
direct-provider routes on their own entries. This is a tuning rather than an invariant: presets and
prices change, so the number belongs in the settings store, not here. `python Tools/session_health.py`
prints spend and cache-hit share per model, so a window that is too generous shows up as cost rather
than as a mystery.

## The agent's command budget is 30 seconds

The Cline CLI and the Kanban board give one shell call **30 seconds**, hard-coded, and a call
that overruns it is killed with no output and no exit code — so the sweep this repository
requires before a commit cannot be awaited in one call. `Tools/bg_run.ps1` launches the command
detached from that budget, streams it into `reports/bg/`, and lets a later, short call read the
verdict:

```powershell
pwsh -File Tools/bg_run.ps1 -Run 'Tools/preflight.ps1 -Summary'  # returns in <1 s, prints its numbered poll
pwsh -File Tools/bg_run.ps1 -Job <id> -Wait 20 -Poll -PollSeq 1  # the line it printed; a live job exits 0
pwsh -File Tools/bg_run.ps1 -Status -Poll                        # is it still running?
pwsh -File Tools/bg_run.ps1 -Tail 25                             # the tail of the log
```

`-Wait` exits `0` when the job passed, `1` when it failed (after naming the first failing line),
and `3` while it is still running; `-List` reports `LOST` for a job whose runner died before it
could write an exit code. Pass `-Godot` through to the child when a sweep needs the engine path,
since a detached process inherits the session `PATH` (see the trap below). `-Command '<inline>'`
exists for a one-liner, and `-Cleanup` drops old job files. `-Wait` is a poll, so it is refused
with exit `2` in the same call as `-Run`/`-Command`: a launch hands back a job id and a poll reads a
job that already exists, and a dropped `-Wait` reads as a wait that found the job already finished.
The launcher quotes a bare `--` separator itself, because PowerShell eats that token before the
command it separates ever runs — a `record`-style playtest launched without it ran the default suite.

**`-Poll` is not optional for an agent.** A coding harness renders any non-zero exit code as a
*failed tool call*, so a bare poll answering `3` reads as a broken tool even though it read a healthy
job: a 277 s sweep is fourteen such calls, and the harness's consecutive-error breaker stopped a real
turn eight polls in while the sweep was green throughout. `-Poll` answers that same RUNNING state with
`0`, so every poll of a live job succeeds; a finished `FAIL`/`LOST` is still exit `1`, and the launch
output already hands back the `-Poll` spelling. `repo_bg_run` (`mode=run|wait|status|tail|list`) is the
same job over MCP, with two differences that matter: a running job is a normal result there, and one
`mode=wait` covers 45 s, so the same sweep is six clean calls instead of fourteen.

**A poll repeated five times in a row is what stopped the turn, not the exit code.** Polling a 282 s
sweep through `python Tools/repo_mcp.py --call repo_bg_run '{"mode":"wait"}'` in a *shell* call was
the second shape of the same mistake: `--call` is a debug harness that runs inside the 30 s budget, so
its `wait` is capped at the launcher's 20 s (and the answer names that cap whenever the cap is what
ended the wait), and six identical `{"mode":"wait"}` calls in a row is what a stall guard reads as a
loop. Over MCP, raise the server's own timeout (`"timeout": 300` in `cline_mcp_settings.json`), ask for
`{"mode":"wait","wait":200}` and between polls do the work the sweep is not doing (review the diff,
read the plan).

**Every poll line is numbered, so following it is never the call that printed it.** A 292 s sweep left
nothing else to do between polls, and `pwsh -File Tools/bg_run.ps1 -Wait 20 -Poll` typed a fifth time in
a row ended the turn on a sweep that was green throughout. Both launchers now answer a running job with
a `next:` line that *is* the next call - `-PollSeq 2` where the last poll said `1`, plus the `-Job` it
read, so a poll of "the newest running job" cannot pick the wrong one - and `repo_bg_run` does the same
with `"poll": n` (see `.agents/runbooks/repo-mcp.md`). Type the line it hands back instead of a poll of
your own, and the guard has nothing repeated to act on however long the sweep runs. Past the fifth poll
both stop handing a poll back and print a `verdict:` naming `-Tail`/`mode=tail`, because a job still
running after five reads is a decision.

**A live pid is not a live job.** A poll's `[RUNNING]` only proves the runner process exists: the
2026-12-12 freeze reported `RUNNING` for thirteen minutes while `pwsh` sat wedged in a gate and the
log had not moved since it started, and each 3-4 minute wait read as a slow sweep. So a report for a
running job whose newest log has been silent for two minutes (`BG_RUN_STALL_SECS` overrides it) adds a
`stall:` line with the idle seconds and the runner pid, plus the `-Tail 25`/`Stop-Process` pair that
ends it. A `stall:` is the one `RUNNING` that needs a decision rather than another poll.

A bare `-Status`/`-List` on a live job is the third shape of the same stop: it exits `3` for a job that
is fine, and a report carrying `RUNNING` without `-Poll` now says so on its own line. Two identical
`-Status` calls in a row is already a loop the client is counting.

Six habits keep the poll loop from becoming the thing that stalls a turn:

- **Always add `-Poll` to a poll an agent types.** Without it, a job that has not finished is exit `3`,
  which the harness reports as `Command exited with code 1` and counts against the turn.
- **Type the `next:` line back, never a poll of your own.** It carries the job it read and the next
  `-PollSeq`, which is what keeps a fifth consecutive poll from being the same call as the first four.
- **Never `--call` a poll from a shell.** `Tools/repo_mcp.py --call` is for debugging one schema by
  hand; it inherits the shell's 30 s, and a poll that long is a call that dies with no output.
- **A `-Wait` above 20 s is clamped to 20 s and says so.** The cap exists because start-up plus the
  job report has to fit in the *caller's* 30 s: a wait that spends all of it dies with no output,
  which from the agent side is indistinguishable from a hung tool. Add up the waits before typing a
  number — two 25 s polls in one turn is already beyond it.
- **Exit `3` is the answer while a job runs, not an error.** A poll that reports `[RUNNING]` succeeded
  at its job; read it as "come back later", and do not re-launch the sweep. With `-Poll` that call is
  `0` as well, so there is nothing to interpret.
- **A finished sweep does not need a second sweep to add the review.** `Tools/preflight.ps1
  -ReviewOnly` runs the branch diff alone (sub-second) when `Tools/verify_done.ps1 -Strict` already
  says the ledger covers this tree. Use the full `-Review` only when the tree moved since the sweep.

The same budget bites a long `Check:` line, so `python Tools/task_progress.py --run <id>` records
an overrun as exit `124` and prints the `bg_run.ps1` command that would run it detached.

## Waiting on CI is the same budget, one exit code worse

Do not wait on CI in the turn that opened the pull request: `/ship` arms auto-merge
(`gh pr merge <n> --auto --merge --delete-branch`) and ends the turn, because Cline runs one task
at a time and a polling task holds that slot. Auto-merge is enabled on this repo and `validate`,
`Scripts and tests` and `Second-pass review` are required on `main`, so GitHub lands the pull
request when they go green - nothing in the agent needs to watch.

`gh pr checks <n>` exits 8 while any check is still pending, so a hand-typed poll loop pays the
budget twice: every poll is a non-zero exit (a failed tool call), and the identical command typed
five times in a row is what stopped a real turn on a pull request that went green six minutes later.
`Tools/wait_pr_checks.ps1` is the payload for a later, on-request look - it polls
`gh pr checks --json`, prints `PASSED:`/`FAILED:` (the shape `Tools/bg_run.ps1` already scans its
log for), names the failing check with its link, and refuses to call "no checks reported yet" green.
`-Once` is the one-call status read; the detached wait is for a session whose whole job is to watch:

```powershell
pwsh -File Tools/wait_pr_checks.ps1 -Pr 198 -Once    # 0 green, 1 red, 2 cannot tell, 3 still pending
pwsh -File Tools/bg_run.ps1 -Run 'Tools/wait_pr_checks.ps1 -Pr 198'   # then type back its numbered poll
```

`gh pr checks <n> --watch` through the same launcher
(`-Command 'gh pr checks 198 --watch --interval 20'`) works too, but it has no timeout, so a stuck
runner holds the job open forever, and its table carries no line the job report can show.

## A Kanban worktree can leave HEAD detached

The board creates a git worktree per task and can delete it when the task ends, so a commit made
on a detached `HEAD` becomes unreachable the moment the worktree goes — the commits exist in
`git log` while nothing points at them, and the run reports "Done". `Tools/devloop.ps1` warns
when `HEAD` is detached; the fix is to name a branch and push it before the run stops:

```powershell
git switch -c feat/<short-name>
git push -u origin feat/<short-name>
```

## Never print a provider config

`~/.cline/data/settings/providers.json` holds API keys in plaintext (outside the repository, so
the secret-scan gate cannot see it). Reading that file into a transcript publishes the key to
every model call in the session, and a browser or CLI export may carry it further. Inspect the
provider *names* only — `(Get-Content <path> -Raw | ConvertFrom-Json).providers.PSObject.Properties.Name` —
and rotate a key in the provider's console if one ever reaches a log.

## Long-running installs and downloads

Start a detached process that logs to a file, then poll the log with the read tool — do not
block the terminal, it has no reliable completion signal for long commands:

```powershell
Start-Process -WindowStyle Hidden -FilePath powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','<script.ps1>'
```

Prefer `curl.exe` over `Invoke-WebRequest` (PS 5.1 uses the IE engine and can hang).

## Optional gate tooling

`Tools/preflight.ps1` runs every gate it can and prints a `SKIPPED` line for a tool that is
not installed — a skipped gate is not a passing gate, and CI runs all of them regardless.

| Tool | Gate | Install (Windows) |
| --- | --- | --- |
| `psql` + a server | Migration parity | `scoop install postgresql` — an installed but idle cluster is started for the gate and stopped after it |
| `gitleaks` | Secret scan | `scoop install gitleaks` |
| `actionlint` | Workflow lint | the checksum-verified recipe below — **not** `scoop install actionlint` |
| `shellcheck` | (the shell inside those workflows) | `scoop install shellcheck` |
| `ruff` | Python lint | `uv tool install ruff` |
| `deno` | Deno entrypoint types | the `curl.exe` recipe in the comment above that gate |

### Two gates are weaker locally than in CI, and neither used to say so

`actionlint` hands the shell embedded in a `run:` block to `shellcheck`, and when
`shellcheck` is not on `PATH` it checks the YAML and the expression grammar and reports
nothing about the shell — silently. That is the half CI fails on: an `SC2024`-class finding
(a redirect that `sudo` never sees) reached a branch exactly that way. `Tools/preflight.ps1`
now prints the missing half as a `SKIPPED` line, so a trimmed run cannot be read as a fully
green one, but installing `shellcheck` is what actually closes the gap.

### `actionlint` deadlocked on Windows: the 4,096-byte pipe, not the tool

`actionlint` feeds each embedded `run:` script to `shellcheck` and waits for the answer, and it
writes the whole script into the pipe before reading one. A Windows pipe buffer is 4,096 bytes, so
one `run:` block larger than that deadlocks the pair: `actionlint` blocks writing while `shellcheck`
blocks reading, and neither ever returns. Measured on the block that renders `wrangler.toml` —
4,095 bytes answered in 0.05 s, 4,200 bytes never came back. It was never the version pair, and
`actionlint '-shellcheck='` (the empty value turns the integration off) is still the way to check
the YAML and expressions by hand.

The fix belongs in the workflow, not the gate: `.github/workflows/deploy_gateway.yml` keeps that
step's explanation in YAML comments above the step and its shell at ~3.5 KB, and the pair now
answers in under a second on all eight workflows — `Workflow lint (shellcheck)` is a real check in a
local sweep, recorded in the ledger as its own `PASS`. `Tools/preflight.ps1` keeps a 15-second clock
as a backstop, so a workflow that grows back past the budget shows up as a skipped half instead of a
stuck sweep. Keep a `run:` block's prose above it.

`ruff` only runs its `EXE` rules on Unix, so on Windows nothing sees a `Tools/*.py` whose
`#!` line git stores as `100644` — a permission error on any Unix checkout, and invisible
here. `Tools/preflight.ps1` re-checks that pair straight out of `git ls-files -s`, which
needs no extra tool and gives the same answer on every platform.

### `scoop install actionlint` installs a fork

The scoop manifest resolves to `kjanat/actionlint`, a different binary from the
`rhysd/actionlint` release CI downloads and checksum-verifies. Install the pinned upstream
build instead, into the `Tools\bin` directory the `deno` recipe already uses (it precedes
`scoop\shims` on `PATH`, so it shadows a leftover fork):

```powershell
$v = '1.7.12'
curl.exe -sSL -o "$env:TEMP\actionlint.zip" "https://github.com/rhysd/actionlint/releases/download/v$v/actionlint_${v}_windows_amd64.zip"
curl.exe -sSL -o "$env:TEMP\actionlint_sums.txt" "https://github.com/rhysd/actionlint/releases/download/v$v/actionlint_${v}_checksums.txt"
Select-String -Path "$env:TEMP\actionlint_sums.txt" -Pattern 'windows_amd64'   # must match the hash below
(Get-FileHash "$env:TEMP\actionlint.zip" -Algorithm SHA256).Hash.ToLower()
Expand-Archive "$env:TEMP\actionlint.zip" -DestinationPath "$env:USERPROFILE\Tools\bin" -Force
actionlint -version   # 1.7.12, "installed by downloading from release page"
```

For `1.7.12` the `windows_amd64` digest is
`6e7241b51e6817ea6a047693d8e6fed13b31819c9a0dd6c5a726e1592d22f6e9`.

The PostgreSQL package initializes its cluster for the `postgres` role, not the Windows
user, so a shell needs `$env:PGUSER = 'postgres'` before `psql` will connect. A *piped*
`pg_ctl -D ... start` never returns on Windows: the server it forks inherits the pipe's write end,
so PowerShell keeps waiting for a close that never comes. `Tools/preflight.ps1` waits on the
`pg_ctl` process instead. Do the same by hand — `Start-Process pg_ctl -ArgumentList ...` without
`-Wait` (PowerShell's `-Wait` follows the daemon), or launch it from a shell you do not need back.
