# Runbook — running commands on Windows (PowerShell 7)

The default integrated terminal is PowerShell 7 from `$env:USERPROFILE\Tools\PowerShell7`
(upgraded from PS 5.1, whose shell integration never reported command completion).

## A freshly opened shell may have a stale PATH

If `pwsh`, `rg`, `fd`, `uv`, `gh`, `node`, `gdformat` or `jq` are "not recognized", prepend
the user-space toolchain:

```powershell
$env:Path = "$env:USERPROFILE\Tools\PowerShell7;$env:USERPROFILE\Tools\bin;$env:USERPROFILE\.local\bin;C:\Program Files\GitHub CLI;C:\Program Files\nodejs;C:\ffmpeg;" + [Environment]::GetEnvironmentVariable('Path','Machine')
```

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


## An agent's shell call has a 30-second budget

The Cline CLI and the Kanban board hard-code `bashTimeoutMs ?? 30000` on every `run_commands` call
(`@cline/core`, and `kanban/dist/cli.js`), and no setting exposes it. A gate sweep does not fit in
that budget, so `pwsh -File Tools/preflight.ps1` dies mid-run with
`Command timed out after 30000ms`, and hand-polling `Start-Sleep` costs more than the sweep itself.
`Tools/bg_run.ps1` launches the command detached, returns in under a second, and streams the output
into `reports/bg/`:

```powershell
pwsh -File Tools/bg_run.ps1 -Run 'Tools/preflight.ps1 -Summary'   # prints a job id, returns at once
pwsh -File Tools/bg_run.ps1 -Wait 20                              # poll the newest job, bounded
pwsh -File Tools/bg_run.ps1 -Status -Job bg-20261210-013503-9744  # one job: RUNNING/PASS/FAIL/LOST
pwsh -File Tools/bg_run.ps1 -Tail 40 -Job bg-20261210-013503-9744  # last lines of its log
```

Exit codes are the verdict: `0` every selected job exited 0, `1` a job failed, `2` bad arguments,
`3` still running (poll again). `LOST` means the runner never wrote an exit code — a crashed job is
never reported as a pass. `-Command '<shell text>'` runs an arbitrary command the same way, and
`-Cleanup -OlderThanHours 24` prunes finished jobs. `-Run` takes one string because pwsh's `-File`
binder refuses a parameter value that starts with `-`, so `-ScriptArgs '-Summary'` cannot be written.

### The CLI and the board read a different MCP file from VS Code

`~/.cline/data/settings/cline_mcp_settings.json` is what `cline` and `kanban` load; the VS Code
extension keeps its own copy under
`%APPDATA%\Code\User\globalStorage\saoudrizwan.claude-dev\settings\cline_mcp_settings.json`. A server
configured in one is invisible in the other, which is why a headless run can look tool-poor next to an
IDE session. `godot` is `disabled` in the CLI copy on purpose — a headless or phone run must not drive
the Godot editor on the desktop — and `context7` stays enabled. The repo-side server ships with the
agent-context tooling (it is not in every checkout) and its entry reads:

```json
"repo": {
  "command": "C:\\GodotProjects\\HololiveTheProphecy\\.venv\\Scripts\\python.exe",
  "args": ["C:\\GodotProjects\\HololiveTheProphecy\\Tools\\repo_mcp.py"],
  "disabled": false
}
```

Edit it through `cline mcp` or the TUI's Settings → MCP tab rather than by hand: the CLI holds a lock
on that file and rewrites it from its own state.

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

### A Kanban card runs on a detached HEAD, and the board deletes it at Done

`cline --worktree` — and therefore every Kanban task — creates `~/.cline/worktrees/<id>/<repo>` on a
**detached HEAD**, and moving the card to Done deletes that directory. A commit left there survives
only in the board's checkpoint ref, which is exactly how one work run lost its two commits. Land the
work before finishing:

```powershell
git checkout -b feat/<slug> ; git add . ; git commit -m "<msg>" ; git push -u origin HEAD
```

`pwsh -File Tools/devloop.ps1` prints that line whenever HEAD is detached. `kanban --skip-shutdown-cleanup`
keeps the worktree on shutdown as a second net, but the pushed branch is the durable answer.

### `git add` and `git commit` run in parallel collide on index.lock

Parallel `run_commands` entries race for `.git/index.lock` (`Unable to create ... File exists`). Write
the pair as one `;`-joined command, or run the commit in its own call.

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
| `psql` + a server | Migration parity | `scoop install postgresql` |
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

### `actionlint` can hang on Windows with `shellcheck` installed

`actionlint` feeds each embedded `run:` script to `shellcheck` and waits for it. With
`shellcheck 0.11.0` and the pinned `actionlint 1.7.12`, `.github/workflows/deploy_gateway.yml`
never returns: the workflow-lint gate sat with no output instead of reporting, and the whole
sweep looked stuck. It is one file, not the pair — the other workflows answer in under a
second, and `actionlint '-shellcheck='` (the empty value turns the integration off) answers in
0.1 s, which is also the way to check the YAML and the expressions by hand.

`Tools/preflight.ps1` therefore gives that gate a 60-second clock: on a timeout it prints a
warning, reports `Workflow lint (shellcheck)` as a **skipped** half, and re-runs with
`-shellcheck=` so the YAML and the expression grammar are still checked. A skipped half is
never silent, and CI runs the same pair on Linux where it works. If a workflow-lint gate
ever hangs again, this pair is the reason.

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
user, so a shell needs `$env:PGUSER = 'postgres'` before `psql` will connect. `pg_ctl -D
"$env:USERPROFILE\scoop\apps\postgresql\current\data" start` also never returns — the server
inherits the terminal — so launch it the detached way described above, or leave it to a
shell you do not need back.
