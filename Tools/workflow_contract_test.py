#!/usr/bin/env python3
"""Regression suite for the CI/CD contract in `.github/workflows/`.

    python Tools/workflow_contract_test.py

Why this exists: the merge queue, the bot-token auto-merge, the Windows/Web release smoke jobs
and the production gateway rollback are promises made in YAML that no compiler checks. Losing
the `merge_group` trigger stalls every queued merge, dropping `--delete-branch` from the wrong
place (or adding it back) stops auto-merge from arming, and deleting the rollback step leaves a
broken Worker live - each fails silently until a release or a merge is stuck. Each invariant is
pinned against the committed workflow text, and a case that cannot find its marker fails rather
than passing on absence.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORKFLOWS = ROOT / ".github" / "workflows"

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def read_workflow(name: str) -> str:
    return (WORKFLOWS / name).read_text(encoding="utf-8")


def job_block(text: str, job: str) -> str:
    """The text of one top-level job, from its header to the next job header or EOF."""
    marker = f"\n  {job}:\n"
    start = text.find(marker)
    if start < 0:
        return ""
    rest = text[start + len(marker):]
    match = re.search(r"(?m)^  [A-Za-z0-9_-]+:\s*$", rest)
    return marker + (rest[:match.start()] if match else rest)


def non_comment_lines(text: str) -> list[str]:
    return [line for line in text.splitlines() if not line.lstrip().startswith("#")]


def step_blocks(job_text: str) -> list[tuple[str, str]]:
    """Each step in a job as (name, block text until the next '- ' item)."""
    starts = list(re.finditer(r"(?m)^      - ", job_text))
    blocks: list[tuple[str, str]] = []
    for index, match in enumerate(starts):
        end = starts[index + 1].start() if index + 1 < len(starts) else len(job_text)
        block = job_text[match.start():end]
        name_match = re.match(r"      - name: (.+)", block)
        name = name_match.group(1).strip() if name_match else block.splitlines()[0].strip()
        blocks.append((name, block))
    return blocks


# merge-queue validation path
validate = read_workflow("validate_game_data.yml")
review = job_block(validate, "review")
check(
    "validate_game_data.yml triggers on merge_group",
    re.search(r"(?m)^  merge_group:\s*$", validate) is not None,
)
job_if = next(
    (line for line in review.splitlines() if line.startswith("    if: ") and "merge_group" in line),
    "",
)
check(
    "the review job admits merge_group runs",
    "github.event_name == 'merge_group'" in job_if,
    job_if,
)
check(
    "the review job has a merge_group pass step",
    "- name: Merge queue pass\n        if: github.event_name == 'merge_group'" in review,
)
review_steps = step_blocks(review)
check(
    "the review job lists its steps",
    len(review_steps) >= 8,
    str([name for name, _ in review_steps]),
)
unguarded = []
for name, block in review_steps:
    if name == "Merge queue pass":
        continue
    if_line = next((line for line in block.splitlines() if line.strip().startswith("if:")), "")
    if "github.event_name != 'merge_group'" not in if_line:
        unguarded.append(name)
check(
    "every review step except Merge queue pass has its own merge_group guard",
    not unguarded,
    ", ".join(unguarded),
)

# Dependabot auto-merge contract
dependabot = read_workflow("dependabot_auto_merge.yml")
dependabot_code = non_comment_lines(dependabot)
check(
    "Dependabot reads its merge token from the PR_BRANCH_BOT_TOKEN secret",
    "BOT_TOKEN: ${{ secrets.PR_BRANCH_BOT_TOKEN }}" in dependabot,
)
check(
    "Dependabot merges with that token",
    'merge_token="${BOT_TOKEN:-$GH_TOKEN}"' in dependabot
    and 'GH_TOKEN="$merge_token" gh pr merge' in dependabot,
)
check(
    "Dependabot arms auto-merge with --auto --merge",
    'gh pr merge "$pr" --repo "$GITHUB_REPOSITORY" --auto --merge' in dependabot,
)
check(
    "Dependabot never passes --delete-branch on a command line",
    all("--delete-branch" not in line for line in dependabot_code),
)

# localization auto-merge contract
sync = read_workflow("sync_localization.yml")
sync_code = non_comment_lines(sync)
check(
    "Sync Localization reads the bot token secret",
    "BOT_TOKEN: ${{ secrets.PR_BRANCH_BOT_TOKEN }}" in sync,
)
check(
    "Sync Localization arms auto-merge with the bot token before falling back",
    'if [ -n "${BOT_TOKEN:-}" ] && GH_TOKEN="$BOT_TOKEN" gh pr merge "$pr" --auto --merge; then' in sync
    and 'elif gh pr merge "$pr" --auto --merge; then' in sync,
)
check(
    "Sync Localization announces the GITHUB_TOKEN fallback",
    'elif gh pr merge "$pr" --auto --merge; then\n'
    '            echo "::notice::PR_BRANCH_BOT_TOKEN was unset or could not arm auto-merge; GITHUB_TOKEN armed PR #$pr instead."'
    in sync,
)
check(
    "Sync Localization never passes --delete-branch on a command line",
    all("--delete-branch" not in line for line in sync_code),
)

# gateway rollback contract
gateway = read_workflow("deploy_gateway.yml")
rollback_name = "- name: Roll back a failed production deploy"
rollback_at = gateway.find(rollback_name)
assert_at = gateway.find("- name: Assert a direct hit is refused")
check("the gateway deploy step carries id: deploy", "- name: Deploy the Worker\n        id: deploy" in gateway)
check("the gateway rollback step exists", rollback_at >= 0)
check("the rollback step sits after the post-deploy checks", 0 <= assert_at < rollback_at)
rollback = gateway[rollback_at:rollback_at + 1200] if rollback_at >= 0 else ""
check(
    "the rollback condition requires failure, production, configuration and a successful deploy",
    "        if: ${{ failure() && inputs.target_environment != 'staging' && steps.config.outputs.configured == 'true' && steps.deploy.outcome == 'success' }}"
    in rollback,
)
check(
    "the rollback runs the pinned wrangler rollback non-interactively",
    'wrangler@${WRANGLER_VERSION}" rollback --message' in rollback,
)

# release smoke-test contract
release = read_workflow("release_client.yml")
windows_smoke = job_block(release, "windows-smoke")
web_smoke = job_block(release, "web-smoke")
publish = job_block(release, "publish")
check(
    "windows-smoke boots the published HololiveTheProphecy.exe",
    "Join-Path $dir 'HololiveTheProphecy.exe'" in windows_smoke
    and "HololiveTheProphecy.console.exe" not in windows_smoke,
)
check(
    "windows-smoke fails on a missing or empty log or a log without the Godot banner",
    "(Get-Item $out).Length -eq 0" in windows_smoke
    and "'^Godot Engine v'" in windows_smoke,
)
check(
    "windows-smoke boots headless and fails on a non-zero exit",
    "'--headless'" in windows_smoke
    and "if ($proc.ExitCode -ne 0)" in windows_smoke
    and 'throw "the exported Windows binary exited $($proc.ExitCode)"' in windows_smoke,
)
check(
    "windows-smoke scans boot errors and ignores only exit-cleanup leak notices",
    "'^(SCRIPT ERROR|ERROR|Parse Error)'" in windows_smoke
    and "-notmatch 'resources still in use at exit|were leaked at exit|Texture with GL ID of \\d+: leaked' }"
    in windows_smoke
    and "if ($bad) { $bad | ForEach-Object { $_.Line }; throw 'the exported Windows binary logged errors while booting' }"
    in windows_smoke,
)
check(
    "web-smoke boots the exported build through Tools/web_smoke.cjs",
    "cp Tools/web_smoke.cjs reports/web-smoke/smoke.cjs" in web_smoke
    and "node reports/web-smoke/smoke.cjs" in web_smoke,
)
check(
    "web-smoke installs the pinned Playwright Chromium",
    "npx playwright install --with-deps chromium" in web_smoke,
)
check(
    "publish waits for both smoke jobs",
    "needs: [version, build, windows-smoke, web-smoke]" in publish,
)
web_script = (ROOT / "Tools" / "web_smoke.cjs").read_text(encoding="utf-8")
check(
    "web_smoke.cjs records HTTP error responses as failures",
    "page.on('response'" in web_script
    and "res.status() < 400" in web_script
    and "problems.push(`response: HTTP" in web_script,
)
check(
    "web_smoke.cjs waits for the engine main loop (the #status overlay removed, canvas sized)",
    "!document.getElementById('status')" in web_script and "canvas.width > 0" in web_script,
)
check(
    "web_smoke.cjs fails the run when the engine never reaches its main loop or a problem was recorded",
    "problems.push(`boot: engine did not reach its main loop" in web_script
    and "if (problems.length > 0)" in web_script
    and "process.exit(1);" in web_script
    and "verdict" not in web_script,
)
preflight_text = (ROOT / "Tools" / "preflight.ps1").read_text(encoding="utf-8")
check(
    "workflow_contract_test.py is registered in the CI test list and the preflight gate table",
    "Tools/workflow_contract_test.py" in validate
    and "Tools/workflow_contract_test.py" in preflight_text,
)

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
