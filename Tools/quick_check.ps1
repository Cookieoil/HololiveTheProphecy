#!/usr/bin/env pwsh
# The shortest check worth running after one edit, so a broken change is caught on the
# next turn instead of at the full sweep. It is deliberately not a substitute for
# Tools/preflight.ps1: the data gate, the replay, the unit tests and the real-input
# playtest are what "green" means before a commit, and none of them run here.
#
# Default (roughly a second): the anti-slop lint, the architecture lint and the doc-link check.
# All three read files only, so they need no engine start - which
# is exactly why they are cheap enough to run on every edit.
#
# -Compile adds the GDScript compile gate (a few seconds: it starts Godot headless, which
# is the only way to typecheck GDScript) and -Index adds the generated-index check.
#
# -Files runs the anti-slop lint over just the scripts it is handed, which is the check an
# agent wants on the turn after an edit: the same rules, one file, well under a second, so
# the loop closes before the next tool call instead of at the next sweep. It is not the
# gate - the whole-tree run is - and the lint says so on its own first line.
#
# -Changed answers the question an agent actually has after an edit - did the change I just made
# break a rule - from the diff instead of from a list it has to type: the tracked `.gd` files that
# moved plus the untracked ones, the same set Tools/run_test.ps1 -Changed feeds to the affected
# suites. A deleted script is not in the set (there is nothing left to lint, and the lint fails on
# a path that names no file, so an honest deletion would turn the loop red), and a diff that leaves
# no `.gd` file to read falls through to the whole-tree run, because a scoped run over nothing
# prints a green tick over nothing.
#
# -Diff (and -Changed on its own) also runs the added-line check, `line_godot_slop.py --diff`: the
# comments this edit ADDS are judged against the rules no matter how much slack the file's ratchet
# has left, which is how a narrated `#` line is caught on the turn that wrote it instead of at the
# next sweep. It reads `Tools/*.py` and `Tools/*.ps1` too.
#
# -Fix runs the one deterministic fixer in the loop (ruff's `--fix`) before the checks, so a
# mechanical finding - an unsorted import, a duplicated name - is applied instead of described back
# to the model. It never decides the verdict: what it cannot repair is still a red lint below.
#
# -AutoFix is -Fix plus the other mechanical repair a gate would otherwise fail on: the exec bit a
# `Tools/*.py` with a `#!` line needs in the git index. Both are "never send an LLM to do a linter's
# job": a repair costs no turn, a description costs one. It is not a check either - the lint below
# is still the verdict. It writes to the index only: the mode of a tracked tool, and - for a tool the
# sweep judges before `git add` reaches it - that path's first entry, which is the `--add` the gate's
# own hint names. The content in the working tree stays whatever the edit left it.
#
# Usage:
#   pwsh -File Tools/quick_check.ps1
#   pwsh -File Tools/quick_check.ps1 -Fix
#   pwsh -File Tools/quick_check.ps1 -AutoFix
#   pwsh -File Tools/quick_check.ps1 -Compile
#   pwsh -File Tools/quick_check.ps1 -Compile -Index
#   pwsh -File Tools/quick_check.ps1 -Changed
#   pwsh -File Tools/quick_check.ps1 -Diff
#   pwsh -File Tools/quick_check.ps1 -Files Core/Card.gd,Scenes/HUD/Bar.gd
#   pwsh -File Tools/quick_check.ps1 -Godot 'C:\path\to\godot.exe'
#
# A `-Compile` with a known file set (an explicit `-Files`, or the diff under `-Changed`) checks only
# those scripts: the engine still starts, but the typecheck is scoped to the edit instead of the
# tree, which is the loop that catches a typo now. The tree-wide compile stays gate 2.
#
# Exits 0 when every check selected is green, 1 otherwise.
param(
    [string]$Godot = 'godot',
    [switch]$Compile,
    [switch]$Index,
    [switch]$Changed,
    [switch]$Diff,
    [switch]$Fix,
    [switch]$AutoFix,
    [string[]]$Files = @()
)

$ErrorActionPreference = 'Continue'

# `pwsh -File` does no expression parsing: `-Files a.gd,b.gd` arrives as the single string
# "a.gd,b.gd", which the lint then reports as one path that names no file. Splitting here makes
# the documented form the working form, and it is what the MCP server forwards a path list as.
$Files = @($Files | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

$failed = @()

function Invoke-Check {
    param([string]$Name, [string]$FilePath, [string[]]$Arguments)
    if ($Arguments.Count -eq 0) {
        & $FilePath
    }
    else {
        & $FilePath @Arguments
    }
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        Write-Host ('FAILED: ' + $Name) -ForegroundColor Red
        $script:failed += $Name
    }
    else {
        Write-Host ('ok: ' + $Name) -ForegroundColor Green
    }
}

# The note's derived block is refreshed from the working tree as a side effect of the check, so
# a compaction that arrives mid-edit finds HANDOFF.md describing the tree it is looking at.
# Best-effort: the snapshot is not a check, so a failure inside it cannot fail the loop - and it
# runs in this process (no PowerShell start) to keep the one-edit loop at about a second.
function Update-SessionSnapshot {
    $sessionContext = Join-Path $PSScriptRoot 'session_context.ps1'
    if (-not (Test-Path -LiteralPath $sessionContext)) { return }
    try { & $sessionContext -Snapshot -Quiet | Out-Null } catch { }
}

# `.gitattributes` stores `.gd` as LF, so normalise CRLF before the sweep judges bytes git drops.
function Repair-CrlfToLf {
    param([string[]]$Paths)
    $repaired = @()
    foreach ($path in @($Paths)) {
        if (-not $path) { continue }
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        $bytes = [System.IO.File]::ReadAllBytes($path)
        if ([System.Array]::IndexOf($bytes, [byte]13) -lt 0) { continue }
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        $start = 0
        if ($hasBom) { $start = 3 }
        $text = [System.Text.Encoding]::UTF8.GetString($bytes, $start, $bytes.Length - $start)
        $encoded = [System.Text.Encoding]::UTF8.GetBytes($text.Replace("`r`n", "`n").Replace("`r", "`n"))
        if ($hasBom) {
            $withBom = [byte[]]::new($encoded.Length + 3)
            $withBom[0] = 0xEF
            $withBom[1] = 0xBB
            $withBom[2] = 0xBF
            [System.Array]::Copy($encoded, 0, $withBom, 3, $encoded.Length)
            $encoded = $withBom
        }
        [System.IO.File]::WriteAllBytes($path, $encoded)
        $repaired += $path
    }
    return $repaired
}

$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }

# The diff is read before the checks are chosen, so `-Changed` and an explicit `-Files` list go down
# the same scoped path and nothing downstream has to know where the list came from.
if ($Changed -and $Files.Count -eq 0) {
    $git = Get-Command git -ErrorAction SilentlyContinue
    if ($git) {
        # `--diff-filter=ACMRT` drops a deleted path (D) before it can reach the lint, and the
        # `Test-Path` repeats the judgement against the working tree for anything a rename or a
        # checkout has already emptied. Both exist for the same reason: the scoped lint exits 1 on
        # a path that names no file, so a deleted script would make an honest deletion look red.
        $moved = @(& $git.Source 'diff' '--name-only' '--diff-filter=ACMRT' 'HEAD' '--' '*.gd' 2>$null)
        $fresh = @(& $git.Source 'ls-files' '--others' '--exclude-standard' '--' '*.gd' 2>$null)
        $changedFiles = @($moved + $fresh |
            Where-Object { $_ } |
            ForEach-Object { ([string]$_).Trim() } |
            # WHY: the lint never lints these trees (whole-tree run skips them), so naming one in a
            # scoped run exits 1 - an addon edit made the one-edit loop red with nothing to fix.
            Where-Object { $_ -notmatch '^(addons|Trash|reports|Docs|\.godot|bin|Playground)/' } |
            Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
            Select-Object -Unique)
        if ($changedFiles.Count -gt 0) {
            $Files = $changedFiles
            Write-Host ('-Changed: ' + $changedFiles.Count + ' changed script(s) taken from the diff') -ForegroundColor DarkGray
            $repairedCrlf = @(Repair-CrlfToLf -Paths $changedFiles)
            if ($repairedCrlf.Count -gt 0) {
                Write-Host ('ok: normalised CRLF -> LF on ' + $repairedCrlf.Count + ' changed script(s): ' + ($repairedCrlf -join ', ')) -ForegroundColor Green
            }
        }
    }
}

# The one deterministic fixer in the loop, run before the checks so a mechanical finding never
# costs a turn: "never send an LLM to do a linter's job" (HumanLayer) - an unsorted import or a
# duplicated name is cheaper to apply than to describe back to the model. It is not a check: what
# -Fix cannot repair is still reported by the lint below, which stays the verdict.
if ($Fix -or $AutoFix) {
    $ruff = Get-Command ruff -ErrorAction SilentlyContinue
    # `ruff` is its own executable, not a python entry point, so python being absent says nothing
    # about whether the fixer can run.
    if (-not $ruff) {
        Write-Host 'SKIPPED: -Fix needs ruff on PATH' -ForegroundColor Yellow
    }
    else {
        & $ruff.Source 'check' '--fix' '--config' 'Tools/ruff.toml' 'Tools/'
        if ($LASTEXITCODE -eq 0) {
            Write-Host 'ok: ruff --fix applied; nothing mechanical is left' -ForegroundColor Green
        }
        else {
            Write-Host 'note: ruff had findings it cannot fix; the lint check below is the verdict' -ForegroundColor DarkGray
        }
    }
}

# The other mechanical repair in the loop, and the one the sweep's `Python shebangs (exec bit)` gate
# fails on most often: a `Tools/*.py` with a `#!` line that git still stores as 100644 is a permission
# error on every Unix checkout, and nothing about it needs a model to decide. `git update-index
# --add --chmod=+x` is the same fix the gate's own hint names, applied instead of printed.
if ($AutoFix) {
    $crlfTargets = @($Files | Where-Object { $_ -like '*.gd' })
    $repairedCrlf = @(Repair-CrlfToLf -Paths $crlfTargets)
    if ($repairedCrlf.Count -gt 0) {
        Write-Host ('ok: -AutoFix normalised CRLF -> LF on ' + $repairedCrlf.Count + ' script(s)') -ForegroundColor Green
    }
    $git = Get-Command git -ErrorAction SilentlyContinue
    if (-not $git) {
        Write-Host 'SKIPPED: -AutoFix cannot repair the exec bit without git' -ForegroundColor Yellow
    }
    else {
        $repaired = @()
        foreach ($entry in @(& $git.Source 'ls-files' '-s' '--' 'Tools/')) {
            # `<mode> <sha> <stage>\t<path>`, and the path keeps its own spaces in field 4.
            $field = $entry -split '\s+', 4
            if ($field.Count -lt 4) { continue }
            if (-not $field[3].EndsWith('.py')) { continue }
            if ($field[0] -eq '100755') { continue }
            if ((Get-Content -LiteralPath $field[3] -TotalCount 1 -ErrorAction SilentlyContinue) -like '#!*') {
                $repaired += $field[3]
            }
        }
        # An untracked tool is not in the index yet, and the order this repo mandates is sweep ->
        # `git add`, so `--add` records the mode for it without waiting for that step.
        foreach ($path in @(& $git.Source 'ls-files' '--others' '--exclude-standard' '--' 'Tools/')) {
            $path = ([string]$path).Trim()
            if (-not $path.EndsWith('.py')) { continue }
            if ((Get-Content -LiteralPath $path -TotalCount 1 -ErrorAction SilentlyContinue) -like '#!*') {
                $repaired += $path
            }
        }
        foreach ($path in @($repaired | Select-Object -Unique)) {
            & $git.Source 'update-index' '--add' '--chmod=+x' '--' $path 2>$null
            $applied = ($LASTEXITCODE -eq 0)
            if ($applied) {
                Write-Host ('ok: -AutoFix marked ' + $path + ' executable in the index') -ForegroundColor Green
            }
            else {
                Write-Host ('note: could not mark ' + $path + ' executable; run git update-index --add --chmod=+x ' + $path) -ForegroundColor DarkGray
            }
        }
        if ($repaired.Count -eq 0) {
            Write-Host 'ok: -AutoFix found no shebang to mark executable' -ForegroundColor Green
        }
    }
}

if (-not $python) {
    Write-Host 'FAILED: python not found (required by the anti-slop and doc-link checks)' -ForegroundColor Red
    $failed += 'python'
}

elseif ($Files.Count -gt 0) {
    # A scoped run answers one question - did the edit I just made break the rules - and it
    # skips the doc-link check on purpose: a .gd edit cannot move a path the steering docs name.
    Invoke-Check -Name ('Anti-slop lint (scoped: ' + $Files.Count + ' file(s))') `
        -FilePath $python.Source -Arguments (@('Tools/line_godot_slop.py', '--files') + $Files)
    # The layer-direction rules have no --files scope and no baseline: the whole tree is
    # cheap to read, and a new upward reference anywhere is worth catching on this edit.
    Invoke-Check -Name 'Architecture lint' -FilePath $python.Source -Arguments @('Tools/arch_lint.py')
    # The typecheck that needs no engine start: Godot's own language server already indexes the
    # project, so a static-type error on the edit is a fraction of a second away instead of a Godot
    # boot. It reads the same scope the lint just did, so the two verdicts describe one file set.
    # Exit 2 means no server answered - an editor that is not open, a CI runner with no LSP - and
    # that is a note, not a failure: a check that could not run must not read as one that failed.
    # `-Compile` stays the engine-backed check this cannot replace, because only the engine
    # typechecks the whole tree.
    $lspFiles = @($Files | Where-Object { $_ -like '*.gd' })
    if ($lspFiles.Count -gt 0) {
        & $python.Source 'Tools/godot_lsp_check.py' @lspFiles
        $lspCode = $LASTEXITCODE
        if ($lspCode -eq 0) {
            Write-Host ('ok: LSP typecheck (' + $lspFiles.Count + ' file(s))') -ForegroundColor Green
        }
        elseif ($lspCode -eq 2) {
            Write-Host 'note: LSP typecheck skipped - no verdict (no server on the port, or an editor that has not indexed the edit); -Compile is the engine check' -ForegroundColor DarkGray
        }
        else {
            Write-Host 'FAILED: LSP typecheck' -ForegroundColor Red
            $script:failed += 'LSP typecheck'
        }
    }
}
else {
    Invoke-Check -Name 'Anti-slop lint' -FilePath $python.Source -Arguments @('Tools/line_godot_slop.py', '--strict')
    Invoke-Check -Name 'Architecture lint' -FilePath $python.Source -Arguments @('Tools/arch_lint.py')
    Invoke-Check -Name 'Doc links' -FilePath $python.Source -Arguments @('Tools/doc_links.py')
}

# The engine is the only thing that can typecheck GDScript, so both engine checks go
# through Tools/run_godot.ps1: Steam's godot.exe is a GUI-subsystem binary and a bare
# `godot` call returns before the engine exits, which would read as a pass.
$pwsh = (Get-Process -Id $PID).Path
if ($Compile) {
    $compileArgs = @('-File', 'Tools/run_godot.ps1', '-Godot', $Godot, '--headless', '--path', '.', '--script', 'res://Tools/check_scripts.gd')
    # The engine still starts, but the typecheck is scoped to the edit - which is the whole win,
    # because the boot is most of the cost and the edited file is the one that just changed. A
    # base-class edit still needs the tree-wide compile (gate 2), so this is the inner loop only.
    # Only a script can be typechecked: `-Changed` yields `.gd`, but a caller may hand this the path
    # of a `.py` or a `.json` too, and loading one is a red verdict about a file no gate compiles.
    $compilable = @($Files | Where-Object { $_ -like '*.gd' })
    if ($compilable.Count -gt 0) {
        $compileArgs += '--'
        # Both spellings a caller types (`Core/Card.gd`, `res://Core/Card.gd`) become the one `res://`
        # form the checker reads: prefixing blindly turns an engine path into `res://res://...`, which
        # fails to load and reads as a broken edit instead of a check.
        foreach ($file in $compilable) {
            $enginePath = ($file -replace '\\', '/').Trim()
            if (-not $enginePath.StartsWith('res://')) { $enginePath = 'res://' + $enginePath.TrimStart('/') }
            $compileArgs += $enginePath
        }
        Invoke-Check -Name ('Compile ' + $compilable.Count + ' edited script(s)') -FilePath $pwsh -Arguments $compileArgs
    }
    elseif ($Files.Count -gt 0) {
        Write-Host 'note: -Compile found no .gd file in the edit, so there is nothing to typecheck' -ForegroundColor DarkGray
    }
    else {
        Invoke-Check -Name 'Compile all scripts' -FilePath $pwsh -Arguments $compileArgs
    }
}
if ($Index) {
    Invoke-Check -Name 'Navigation index' -FilePath $pwsh `
        -Arguments @('-File', 'Tools/run_godot.ps1', '-Godot', $Godot, '--headless', '--path', '.', '--script', 'res://Tools/check_navigation.gd')
}

# The check the whole-file lint cannot make: it reads what this edit ADDS against HEAD. A file
# with slack on its comment ratchet can absorb a new narrated comment and still measure inside
# it, so the file-scoped run above passes and the act-mode agent is told nothing. This is also
# the only check that reads `Tools/*.py` and `Tools/*.ps1`, which the whole-tree lint skips.
if ($python -and ($Diff -or ($Changed -and $Files.Count -gt 0))) {
    Invoke-Check -Name 'Anti-slop diff (added lines)' -FilePath $python.Source `
        -Arguments @('Tools/line_godot_slop.py', '--diff')
}

Update-SessionSnapshot

Write-Host ''
if ($failed.Count -gt 0) {
    Write-Host ('QUICK CHECK FAILED: ' + ($failed -join ', ')) -ForegroundColor Red
    Write-Host 'Fix it here, then run the full Tools/preflight.ps1 before committing.' -ForegroundColor DarkGray
    exit 1
}
Write-Host 'QUICK CHECK PASSED. The full Tools/preflight.ps1 is still the gate before a commit.' -ForegroundColor Green
exit 0
