#!/usr/bin/env pwsh
# Keep one command's worth of output out of the context window: run it, write the whole log
# to reports/cmd-logs/, and print only the lines that carry a verdict - the failures, the
# warnings, the address of the thing that broke.
#
# Why this exists next to Tools/run_godot.ps1 and Tools/run_test.ps1: those two own Godot and
# gdUnit4, and everything else an agent runs ad-hoc - `git diff` after a refactor, `ruff`,
# `rg`, `psql` - still lands in the transcript at full length. Raw tool output is the largest
# source of context rot in a long session (Anthropic, Effective Context Engineering): a
# 400-line diff read once displaces evidence that has to be re-derived later. The log is not
# lost, it is on disk and named on the last line, so a detail outside the excerpt costs one
# read instead of a re-run.
#
# Usage:
#   pwsh -File Tools/digest.ps1 -- git --no-pager diff --stat HEAD
#   pwsh -File Tools/digest.ps1 -Keep 'error|Failed' -Max 60 -- ruff check Tools/
#   pwsh -File Tools/digest.ps1 -Tail 20 -- psql -d scratch -f Server/supabase/tests/migrations_test.sql
#
# Options (all before the `--`, which separates them from the command):
#   -Keep <regex>   the lines worth printing; defaults to the failure-shaped set below
#   -Max <n>        lines printed before the excerpt is cut (default 40)
#   -Tail <n>       lines printed when nothing matched and the command failed (default 12)
#
# There is deliberately no `param()` block, for the same reason Tools/run_godot.ps1 has none:
# the command's own flags include `--`, which PowerShell's binder rejects as a parameter name.
# The command is started directly with an ArgumentList, so a shell never re-parses it and a
# quoted argument survives intact. A pipeline or a redirect inside the command is therefore
# not supported - put it in a script, or run it plainly and let the log hold the detail.
#
# Exit code is the command's own, so `if ($LASTEXITCODE -eq 0) { ... }` reads the verdict.
# Usage errors (no command, or an option with no value) exit 2 without launching anything.
$ErrorActionPreference = 'Continue'

# Failure shapes, not mood: a verdict line names an error, a warning, a conflict or the
# `at: SomeCall (res://x.gd:12)` address that makes a message fixable.
$defaultKeep = '(?i)\b(errors?|failed|failure|fatal|invalid|warnings?|cannot|could not|not found|missing|conflict|denied|traceback|exception)\b|^\s*at:.*:\d+'

function Write-Usage {
    Write-Output 'digest.ps1: no command given.'
    Write-Output 'Usage: pwsh -File Tools/digest.ps1 [-Keep <regex>] [-Max <n>] [-Tail <n>] -- <command> [args...]'
    Write-Output '  e.g. pwsh -File Tools/digest.ps1 -- git --no-pager diff --stat HEAD'
}

$keep = $defaultKeep
$max = 40
$tail = 12
$command = @()
for ($i = 0; $i -lt $args.Count; $i++) {
    $token = [string]$args[$i]
    if ($token -eq '--') {
        $command = @($args[($i + 1)..($args.Count - 1)] | Where-Object { $_ -ne $null })
        break
    }
    if ($token -in @('-Keep', '-Max', '-Tail')) {
        if (($i + 1) -ge $args.Count) {
            Write-Output ('digest.ps1: ' + $token + ' requires a value.')
            exit 2
        }
        $value = [string]$args[$i + 1]
        switch ($token) {
            '-Keep' { $keep = $value }
            '-Max' { $max = [int]$value }
            '-Tail' { $tail = [int]$value }
        }
        $i++
        continue
    }
    # First token that is not one of ours starts the command, so `--` stays optional.
    $command = @($args[$i..($args.Count - 1)] | Where-Object { $_ -ne $null })
    break
}

if ($command.Count -eq 0) {
    Write-Usage
    exit 2
}

$exe = [string]$command[0]
$resolved = Get-Command $exe -ErrorAction SilentlyContinue
if (-not $resolved) {
    Write-Output ('digest.ps1: command not found: ' + $exe)
    exit 2
}

# ArgumentList quotes each element itself, so an argument with a space reaches the command as
# one token; CreateNoWindow keeps a stray GUI child from stealing focus.
$psi = [System.Diagnostics.ProcessStartInfo]::new()
$psi.FileName = $resolved.Source
$psi.UseShellExecute = $false
$psi.CreateNoWindow = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
$psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
for ($i = 1; $i -lt $command.Count; $i++) { $psi.ArgumentList.Add([string]$command[$i]) }

$proc = [System.Diagnostics.Process]::Start($psi)
# Read both pipes concurrently: draining one before the other can deadlock on a full buffer.
$outTask = $proc.StandardOutput.ReadToEndAsync()
$errTask = $proc.StandardError.ReadToEndAsync()
$proc.WaitForExit()
$text = @(($outTask.Result, $errTask.Result) | Where-Object { $_ -and $_.Trim().Length -gt 0 }) -join "`n"

$repoRoot = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $repoRoot 'reports/cmd-logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$guardPath = Join-Path $repoRoot 'reports/.gdignore'
if (-not (Test-Path -LiteralPath $guardPath)) {
    # The guard Tools/ReportsDir.gd writes for the Godot-side captures: reports/ holds no
    # project resources, and an unguarded tree imports every capture the editor finds.
    Set-Content -LiteralPath $guardPath -Encoding utf8 -Value '# Written by Tools/digest.ps1 - generated captures, not project resources.'
}
$logPath = Join-Path $logDir ('cmd-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.log')
Set-Content -LiteralPath $logPath -Encoding utf8 -Value $text

$lines = @($text -split "`r?`n" | ForEach-Object { $_ -replace "`e\[[0-9;]*m", '' })
# A command that ends its output with a newline splits into one extra empty tail element, which
# would make every count one too high - the number on the verdict line has to be the truth.
while ($lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq '') {
    $lines = @($lines | Select-Object -SkipLast 1)
}
$kept = @($lines | Where-Object { $_ -match $keep })
if ($kept.Count -eq 0 -and $proc.ExitCode -ne 0) {
    # A silent failure is still a failure, and its tail is the only evidence there is.
    $kept = @($lines | Select-Object -Last $tail)
}
$dropped = 0
if ($kept.Count -gt $max) {
    $dropped = $kept.Count - $max
    $kept = @($kept[0..($max - 1)])
}
foreach ($line in $kept) { Write-Output $line }
if ($dropped -gt 0) {
    Write-Output ('... ' + $dropped + ' more matching line(s) in the full log')
}
if ($kept.Count -eq 0) {
    Write-Output ('OK: ' + $lines.Count + ' line(s) of output, none matching the keep pattern.')
}
Write-Output ('exit ' + $proc.ExitCode + ' | ' + $lines.Count + ' line(s) | Full log: ' + $logPath)

exit $proc.ExitCode
