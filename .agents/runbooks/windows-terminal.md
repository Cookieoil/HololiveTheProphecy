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
| `actionlint` | Workflow lint | `scoop install actionlint` |
| `shellcheck` | (the shell inside those workflows) | `scoop install shellcheck` |
| `ruff` | Python lint | `uv tool install ruff` |
| `deno` | Deno entrypoint types | the `curl.exe` recipe in the comment above that gate |

`actionlint` only runs shellcheck's checks over the shell embedded in a `run:` block when
`shellcheck` is on `PATH`. Without it a workflow passes locally and fails in CI on a
`SC2024`-class finding, which is exactly how the `sudo`/redirect issue above got in.

The PostgreSQL package initializes its cluster for the `postgres` role, not the Windows
user, so a shell needs `$env:PGUSER = 'postgres'` before `psql` will connect. `pg_ctl -D
"$env:USERPROFILE\scoop\apps\postgresql\current\data" start` also never returns — the server
inherits the terminal — so launch it the detached way described above, or leave it to a
shell you do not need back.
