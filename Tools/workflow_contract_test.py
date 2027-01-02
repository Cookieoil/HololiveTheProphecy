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

import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

import bump_pinned_tools as bump

ROOT = Path(__file__).resolve().parent.parent
WORKFLOWS = ROOT / ".github" / "workflows"

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def read_workflow(name: str) -> str:
    return (WORKFLOWS / name).read_text(encoding="utf-8")


def project_godot_telemetry(key: str) -> str:
    """One value out of project.godot's [telemetry] section, the way the probes read it."""
    in_section = False
    for line in (ROOT / "project.godot").read_text(encoding="utf-8").splitlines():
        if line.startswith("["):
            in_section = line.strip() == "[telemetry]"
            continue
        if in_section and line.startswith(f"{key}="):
            return line.split("=", 1)[1].strip().strip('"')
    return ""


def job_block(text: str, job: str) -> str:
    """The text of one top-level job, from its header to the next job header or EOF."""
    marker = f"\n  {job}:\n"
    start = text.find(marker)
    if start < 0:
        return ""
    rest = text[start + len(marker):]
    match = re.search(r"(?m)^  [A-Za-z0-9_-]+:\s*$", rest)
    return marker + (rest[:match.start()] if match else rest)


def workflow_job_blocks(text: str) -> list[tuple[str, str]]:
    """(job name, job block) for every job declared under a workflow's `jobs:` key."""
    jobs_at = text.find("\njobs:\n")
    if jobs_at < 0:
        return []
    return [
        (match.group(1), job_block(text, match.group(1)))
        for match in re.finditer(r"(?m)^  ([A-Za-z0-9_-]+):\s*$", text[jobs_at:])
    ]


def non_comment_lines(text: str) -> list[str]:
    return [line for line in text.splitlines() if not line.lstrip().startswith("#")]


def mint_permissions(step_text: str) -> set[str]:
    """Every `permission-*` line in a mint step, so extra scopes fail the contract."""
    return {
        line.strip()
        for line in step_text.splitlines()
        if line.strip().startswith("permission-")
    }


def credential_check_step(step_text: str, notice: str) -> bool:
    """The pre-mint credential gate reads both secrets, writes enabled, and notices when unset."""
    return (
        "id: token" in step_text
        and "APP_ID: ${{ secrets.CI_BOT_APP_ID }}" in step_text
        and "APP_PRIVATE_KEY: ${{ secrets.CI_BOT_APP_PRIVATE_KEY }}" in step_text
        and 'if [ -z "${APP_ID:-}" ] || [ -z "${APP_PRIVATE_KEY:-}" ]; then' in step_text
        and 'echo "enabled=false" >> "$GITHUB_OUTPUT"' in step_text
        and 'echo "enabled=true" >> "$GITHUB_OUTPUT"' in step_text
        and f'echo "::notice::{notice}"' in step_text
    )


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


def sha_pins(text: str, *actions: str) -> bool:
    """True when every named action is `uses: owner/repo@<40-hex sha>` in the text."""
    pinned = {
        match.group(1)
        for match in re.finditer(
            r"uses: ([A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+)@([0-9a-f]{40})(?=$|\s)", text
        )
    }
    return all(action in pinned for action in actions)


def lock_pins(lock: dict, name: str) -> bool:
    """True when the lockfile pins one package by version and integrity hash."""
    entry = lock.get("packages", {}).get(f"node_modules/{name}", {})
    return bool(entry.get("version")) and bool(entry.get("integrity"))


def checksum_verified_before_use(step_text: str, digest_var: str) -> bool:
    """True when an unguarded `sha256sum -c -` on digest_var precedes every extract or execute."""
    lines = [
        line.strip()
        for line in step_text.splitlines()
        if line.strip() and not line.strip().startswith("#")
    ]
    verified = [
        index
        for index, line in enumerate(lines)
        if "sha256sum -c -" in line
        and digest_var in line
        and "|| true" not in line
        and ">/dev/null" not in line
    ]
    if not verified:
        return False
    markers = ("tar -x", "chmod +x", "--version", "--persona=regular", "scan source", "check Tools/")
    executed_before = any(marker in line for line in lines[:verified[0]] for marker in markers)
    executed_after = any(marker in line for line in lines[verified[-1] + 1:] for marker in markers)
    return executed_after and not executed_before


def harden_allowed_endpoints(step_text: str) -> list[str]:
    """The hosts listed under a harden-runner step's `allowed-endpoints: >` block, in order."""
    lines = step_text.splitlines()
    start = next((i for i, line in enumerate(lines) if "allowed-endpoints: >" in line), -1)
    if start < 0:
        return []
    key_indent = len(lines[start]) - len(lines[start].lstrip())
    hosts: list[str] = []
    for line in lines[start + 1:]:
        if not line.strip() or len(line) - len(line.lstrip()) <= key_indent:
            break
        hosts.append(line.strip())
    return hosts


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
review_names = [name for name, _ in review_steps]
check(
    "the review job carries every step the required check depends on",
    all(
        required in review_names
        for required in (
            "Merge queue pass",
            "Checkout",
            "Set up Godot and import the project",
            "Review the diff",
            "Fresh review (second model)",
            "Upload the review",
            "Comment on the pull request",
        )
    ),
    str(review_names),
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
fresh_review_step = dict(review_steps).get("Fresh review (second model)", "")
check(
    "Fresh review skips a Dependabot pull request by author, not actor",
    "PR_AUTHOR: ${{ github.event.pull_request.user.login }}" in fresh_review_step
    and 'if [ "${PR_AUTHOR:-}" = "dependabot[bot]" ]; then' in fresh_review_step,
)
check(
    "the fresh review's no-secret-access guard keys on the pull request author, not the run actor",
    "PR_NO_SECRET_ACCESS: ${{ github.event.pull_request.head.repo.full_name != github.repository"
    " || github.event.pull_request.user.login == 'dependabot[bot]' }}" in fresh_review_step
    and all("github.actor" not in line for line in non_comment_lines(validate)),
    fresh_review_step[:600],
)

# parallel-suite aggregator contract: the required "Scripts and tests" check name survives the split
project_job = job_block(validate, "project")
project_step = dict(step_blocks(project_job)).get("Require every suite job to have passed", "")
check(
    "the project job keeps the Scripts and tests name, waits on both suite jobs and runs when a leg is cancelled",
    "  project:\n" in validate
    and "    name: Scripts and tests" in project_job
    and "    needs: [headless, ui]" in project_job
    and "    if: ${{ always() }}" in project_job
    and "!cancelled()" not in project_job,
    project_job[:200],
)
check(
    "the aggregator fails unless both the headless and UI jobs succeeded",
    "HEADLESS_RESULT: ${{ needs.headless.result }}" in project_step
    and "UI_RESULT: ${{ needs.ui.result }}" in project_step
    and 'if [ "${HEADLESS_RESULT}" != "success" ]; then' in project_step
    and 'if [ "${UI_RESULT}" != "success" ]; then' in project_step
    and project_step.count("failed=1") == 2
    and 'exit "$failed"' in project_step,
    project_step[-200:],
)
check(
    "the headless and UI suites are two separate jobs carrying their own names",
    "  headless:\n" in validate
    and "    name: Headless Godot suites" in job_block(validate, "headless")
    and "  ui:\n" in validate
    and "    name: Rendered UI suites" in job_block(validate, "ui"),
)
codeql_workflow = read_workflow("codeql.yml")
codeql_config = (ROOT / ".github" / "codeql" / "codeql-config.yml").read_text(encoding="utf-8")
check(
    "CodeQL passes the repo config file, which ignores addons/ and Trash/",
    "config-file: ./.github/codeql/codeql-config.yml" in codeql_workflow
    and re.search(r"(?m)^paths-ignore:\s*$", codeql_config) is not None
    and "  - addons/**" in codeql_config
    and "  - Trash/**" in codeql_config,
    codeql_config,
)
check(
    "codeql.yml triggers on merge_group so the Analyze checks can be required on main",
    re.search(r"(?m)^  merge_group:\s*$", codeql_workflow) is not None,
)
check(
    "codeql.yml skips a Dependabot pull request by author, not actor",
    "github.event.pull_request.user.login != 'dependabot[bot]'" in codeql_workflow
    and "github.actor != 'dependabot[bot]'" not in codeql_workflow,
)
codeql_alert = job_block(codeql_workflow, "alert")
codeql_alert_issue = dict(step_blocks(codeql_alert)).get("Open or update the failure issue", "")
check(
    "codeql.yml reports a failed push or scheduled scan on one tracking issue, never a pull request run",
    "    needs: [analyze]" in codeql_alert
    and "if: ${{ always() && github.event_name != 'pull_request' && github.event_name != 'merge_group' && (needs.analyze.result == 'failure' || needs.analyze.result == 'cancelled') }}" in codeql_alert
    and "    permissions:\n      contents: read\n      issues: write\n" in codeql_alert
    and "CodeQL scan failed in:title" in codeql_alert_issue
    and 'gh issue create --title "CodeQL scan failed on ${GITHUB_SHA}"' in codeql_alert_issue
    and 'gh issue comment "$EXISTING" --body "$BODY"' in codeql_alert_issue,
    codeql_alert[:400],
)

# GitHub App bot-token contract: workflows mint a short-lived installation token
app_token_uses = "uses: actions/create-github-app-token@acaece7d8da19e4b5d04e168913c70a76932682e # v3.5.0"
app_token_with = (
    "        with:\n"
    "          app-id: ${{ secrets.CI_BOT_APP_ID }}\n"
    "          private-key: ${{ secrets.CI_BOT_APP_PRIVATE_KEY }}\n"
)
dependabot = read_workflow("dependabot_auto_merge.yml")
dependabot_code = non_comment_lines(dependabot)
dependabot_steps = dict(step_blocks(job_block(dependabot, "dependabot")))
dependabot_check = dependabot_steps.get("Check the bot app credentials", "")
dependabot_mint = dependabot_steps.get("Mint the bot token", "")
check(
    "Dependabot's credential check disables minting and notices when either secret is unset",
    credential_check_step(
        dependabot_check,
        "CI_BOT_APP_ID or CI_BOT_APP_PRIVATE_KEY is unset; falling back to GITHUB_TOKEN, "
        "which cannot land a .github/workflows change, so an action bump stays unmerged.",
    ),
    dependabot_check,
)
check(
    "Dependabot mints its merge token from the CI_BOT_APP_ID app credentials",
    app_token_uses in dependabot_mint
    and app_token_with in dependabot_mint
    and "id: bot_token" in dependabot_mint
    and "if: steps.token.outputs.enabled == 'true'" in dependabot_mint
    and "continue-on-error: true" in dependabot_mint
    and mint_permissions(dependabot_mint)
    == {
        "permission-contents: write",
        "permission-pull-requests: write",
        "permission-workflows: write",
    },
    dependabot_mint,
)
check(
    "Dependabot merges with the minted app token",
    "BOT_TOKEN: ${{ steps.bot_token.outputs.token }}" in dependabot
    and 'merge_token="${BOT_TOKEN:-$GH_TOKEN}"' in dependabot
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
check(
    "Dependabot fails when the App token cannot be minted and when auto-merge cannot be armed",
    "        if: steps.token.outputs.enabled == 'true' && steps.bot_token.outcome != 'success'"
    in dependabot
    and "::error::CI_BOT_APP_ID / CI_BOT_APP_PRIVATE_KEY are set but the GitHub App token could not be minted"
    in dependabot
    and "::error::could not arm auto-merge on PR #$pr" in dependabot
    and '            echo "::error::could not arm auto-merge on PR #$pr; the token needs Contents, '
    "Pull requests and Workflows write, and auto-merge must be enabled on the repository.\"\n            exit 1"
    in dependabot
    and "::notice::could not arm auto-merge on PR #$pr" not in dependabot,
)
dependabot_mint_failure = dependabot_steps.get("Fail when the App token could not be minted", "")
check(
    "Dependabot's mint-failure step exits non-zero and carries no continue-on-error",
    dependabot_mint_failure.strip().endswith("exit 1")
    and "continue-on-error" not in dependabot_mint_failure,
    dependabot_mint_failure[-200:],
)

# localization auto-merge contract
sync = read_workflow("sync_localization.yml")
sync_code = non_comment_lines(sync)
sync_steps = dict(step_blocks(job_block(sync, "sync")))
sync_check = sync_steps.get("Check the bot app credentials", "")
sync_mint = sync_steps.get("Mint the bot token", "")
sync_checkout = sync_steps.get("Checkout", "")
check(
    "Sync Localization's credential check fails the run when either bot app secret is unset",
    "id: token" not in sync_check
    and "APP_ID: ${{ secrets.CI_BOT_APP_ID }}" in sync_check
    and "APP_PRIVATE_KEY: ${{ secrets.CI_BOT_APP_PRIVATE_KEY }}" in sync_check
    and 'if [ -z "${APP_ID:-}" ] || [ -z "${APP_PRIVATE_KEY:-}" ]; then' in sync_check
    and 'echo "::error::CI_BOT_APP_ID or CI_BOT_APP_PRIVATE_KEY is unset' in sync_check
    and "exit 1" in sync_check
    and "::notice::" not in sync_check,
    sync_check,
)
check(
    "Sync Localization mints its push token from the CI_BOT_APP_ID app credentials",
    app_token_uses in sync_mint
    and app_token_with in sync_mint
    and "id: bot_token" in sync_mint
    and "if: steps.moved.outputs.moved == 'true'" in sync_mint
    and "continue-on-error: true" in sync_mint
    and mint_permissions(sync_mint)
    == {
        "permission-contents: write",
        "permission-pull-requests: write",
    },
    sync_mint,
)
check(
    "Sync Localization pushes, opens the pull request and arms auto-merge with the minted app token",
    "BOT_TOKEN: ${{ steps.bot_token.outputs.token }}" in sync
    and "persist-credentials: false" in sync_checkout
    and 'GH_TOKEN="$BOT_TOKEN" gh auth setup-git' in sync
    and 'GH_TOKEN="$BOT_TOKEN" git push --force --set-upstream origin chore/sync-localization' in sync
    and 'if ! GH_TOKEN="$BOT_TOKEN" gh pr create --base main --head chore/sync-localization' in sync
    and 'GH_TOKEN="$BOT_TOKEN" gh pr edit chore/sync-localization --title "$TITLE" --body "$BODY"'
    in sync
    and 'GH_TOKEN="$BOT_TOKEN" gh pr view chore/sync-localization --json number' in sync
    and 'GH_TOKEN="$BOT_TOKEN" gh pr merge "$pr" --auto --merge' in sync
    and "gh workflow run" not in sync,
)
check(
    "Sync Localization fails the run when no app token was minted instead of falling back to GITHUB_TOKEN",
    'if [ -z "${BOT_TOKEN:-}" ]; then' in sync
    and 'echo "::error::no GitHub App token was minted for this run' in sync
    and "elif gh pr merge" not in sync,
)
check(
    "Sync Localization never passes --delete-branch on a command line",
    all("--delete-branch" not in line for line in sync_code),
)

# branch-update bot contract
update_branch = read_workflow("update_pr_branches.yml")
update_branch_job = job_block(update_branch, "update")
update_branch_steps = dict(step_blocks(update_branch_job))
update_branch_check = update_branch_steps.get("Check the bot app credentials", "")
update_branch_mint = update_branch_steps.get("Mint the bot token", "")
check(
    "Update PR Branches' credential check disables minting and notices when either secret is unset",
    credential_check_step(
        update_branch_check,
        "CI_BOT_APP_ID or CI_BOT_APP_PRIVATE_KEY is unset, so no branch can be pushed; "
        "see this workflow's header.",
    ),
    update_branch_check,
)
check(
    "Update PR Branches mints its push token from the CI_BOT_APP_ID app credentials",
    app_token_uses in update_branch_mint
    and app_token_with in update_branch_mint
    and "id: bot_token" in update_branch_mint
    and "if: ${{ !cancelled() && steps.token.outputs.enabled == 'true' "
    "&& steps.list.outputs.count != '0' }}" in update_branch_mint
    and "continue-on-error: true" in update_branch_mint
    and mint_permissions(update_branch_mint)
    == {
        "permission-contents: write",
        "permission-workflows: write",
    },
    update_branch_mint,
)
check(
    "Update PR Branches mints the app token after the rebuild and before the push",
    0
    <= update_branch_job.find("- name: Rebuild the generated index")
    < update_branch_job.find("- name: Mint the bot token")
    < update_branch_job.find("- name: Push the rebuilt merges"),
)
check(
    "Update PR Branches pushes with the minted app token",
    "BOT_TOKEN: ${{ steps.bot_token.outputs.token }}" in update_branch
    and 'if [ -z "${BOT_TOKEN:-}" ]; then' in update_branch_job,
)
check(
    "no workflow reads the retired PR_BRANCH_BOT_TOKEN secret",
    not [
        path.name
        for path in sorted(WORKFLOWS.glob("*.yml"))
        if "PR_BRANCH_BOT_TOKEN"
        in "\n".join(non_comment_lines(path.read_text(encoding="utf-8")))
    ],
)

# gateway rollback contract: the job lives in the reusable workflow the entry calls per environment
gateway = read_workflow("deploy_gateway_environment.yml")
gateway_entry = read_workflow("deploy_gateway.yml")
rollback_name = "- name: Roll back a failed production deploy"
rollback_at = gateway.find(rollback_name)
assert_at = gateway.find("- name: Assert a direct hit is refused")
check("the gateway deploy step carries id: deploy", "- name: Deploy the Worker\n        id: deploy" in gateway)
check("the gateway rollback step exists", rollback_at >= 0)
check("the rollback step sits after the post-deploy checks", 0 <= assert_at < rollback_at)
rollback = gateway[rollback_at:rollback_at + 1200] if rollback_at >= 0 else ""
check(
    "the rollback condition requires failure, configuration and a successful deploy",
    "        if: ${{ failure() && steps.config.outputs.configured == 'true' && steps.deploy.outcome == 'success' }}"
    in rollback,
)
check(
    "the rollback runs the pinned wrangler rollback non-interactively",
    "npx --no-install wrangler rollback --message" in rollback,
)
gateway_rollback = dict(step_blocks(job_block(gateway, "gateway"))).get(
    "Roll back a failed production deploy", ""
)
check(
    "the gateway rollback re-probes the rolled-back Worker and fails when it does not answer",
    "GATEWAY_PROBE_URL: ${{ vars.GATEWAY_PROBE_URL || secrets.GATEWAY_PROBE_URL }}" in gateway_rollback
    and "GATEWAY_PROBE_KEY: ${{ vars.GATEWAY_PROBE_KEY || secrets.GATEWAY_PROBE_KEY }}" in gateway_rollback
    and 'if [ "$code" = "200" ]; then' in gateway_rollback
    and "the rollback did not restore service" in gateway_rollback,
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
    "npx --no-install playwright install --with-deps chromium" in web_smoke,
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

# ORDER: validate-static never waits on Godot; the `validate` aggregator keeps the check name.
validate_aggregate = job_block(validate, "validate")
validate_godot = job_block(validate, "validate-godot")
validate_static = job_block(validate, "validate-static")
validate_gate = dict(step_blocks(validate_aggregate)).get(
    "Require both validate jobs to have passed", ""
)
check(
    "the validate job keeps its id and has no name override, so the required check stays `validate`",
    "  validate:\n" in validate and "\n    name:" not in validate_aggregate,
    validate_aggregate[:200],
)
check(
    "the validate aggregator needs both the Godot and static jobs and runs even when one is cancelled",
    "    needs: [validate-godot, validate-static]" in validate_aggregate
    and "    if: ${{ always() }}" in validate_aggregate
    and "!cancelled()" not in validate_aggregate,
    validate_aggregate[:300],
)
check(
    "the validate aggregator fails unless both the Godot and static jobs succeeded",
    "GODOT_RESULT: ${{ needs.validate-godot.result }}" in validate_gate
    and "STATIC_RESULT: ${{ needs.validate-static.result }}" in validate_gate
    and 'if [ "${GODOT_RESULT}" != "success" ]; then' in validate_gate
    and 'if [ "${STATIC_RESULT}" != "success" ]; then' in validate_gate
    and validate_gate.count("failed=1") == 2
    and 'exit "$failed"' in validate_gate,
    validate_gate[-200:],
)
check(
    "the Godot data validation is its own job and the static job sets up no engine",
    "    name: Godot data validation" in validate_godot
    and 'run: godot --headless --path . "res://Tools/validator.tscn" -- --strict' in validate_godot
    and "uses: ./.github/actions/setup-godot-project" not in validate_static
    and "run: godot " not in validate_static,
)
static_steps = dict(step_blocks(validate_static))
tool_cache = static_steps.get("Cache the checksum-verified CI tools", "")
check(
    "validate-static caches the pinned tool downloads under a workflow-file hash key",
    "uses: actions/cache@55cc8345863c7cc4c66a329aec7e433d2d1c52a9" in tool_cache
    and "path: ~/.cache/ci-tools" in tool_cache
    and "key: ci-tools-${{ hashFiles('.github/workflows/validate_game_data.yml') }}" in tool_cache,
    tool_cache,
)
for tool_step_name, tool_digest_var in (
    ("Secret scan (gitleaks)", "GITLEAKS_SHA256"),
    ("Workflow lint (actionlint)", "ACTIONLINT_SHA256"),
    ("Workflow security (zizmor)", "ZIZMOR_SHA256"),
    ("Python lint (ruff)", "RUFF_SHA256"),
    ("Dependency vulnerability scan (osv-scanner)", "OSV_SHA256"),
    ("SQL migration lint (squawk)", "SQUAWK_SHA256"),
):
    tool_step = static_steps.get(tool_step_name, "")
    guard_at = tool_step.find(
        f'if ! echo "${{{tool_digest_var}}}  ${{download}}" | sha256sum -c - >/dev/null 2>&1; then'
    )
    fetch_at = tool_step.find('curl -sSfL -o "$download"')
    verify_at = tool_step.find(f'echo "${{{tool_digest_var}}}  ${{download}}" | sha256sum -c -\n')
    check(
        f"validate-static's {tool_step_name} fetches only when the cached download fails its sha256",
        0 <= guard_at < fetch_at < verify_at
        and checksum_verified_before_use(tool_step, tool_digest_var),
        tool_step[:300],
    )
    download_line = next(
        (line.strip() for line in tool_step.splitlines() if line.strip().startswith("download=")),
        "",
    )
    check(
        f"validate-static's {tool_step_name} downloads into the cached ~/.cache/ci-tools directory",
        download_line.startswith('download="$HOME/.cache/ci-tools/'),
        download_line,
    )

# supply-chain hardening contract
zizmor_step = static_steps.get("Workflow security (zizmor)", "")
osv_step = static_steps.get("Dependency vulnerability scan (osv-scanner)", "")
ruff_step = static_steps.get("Python lint (ruff)", "")
check(
    "validate installs zizmor by version and verifies its sha256 before running it",
    bump.current_pin(validate, "ZIZMOR") is not None
    and "/tmp/zizmor --persona=regular ." in validate
    and checksum_verified_before_use(zizmor_step, "ZIZMOR_SHA256"),
)
check(
    "validate runs osv-scanner over the deno SBOM and both npm lockfiles",
    bump.current_pin(validate, "OSV") is not None
    and "-L reports/deno-sbom.cdx.json" in validate
    and "-L Server/gateway/package-lock.json -L Tools/web_smoke/package-lock.json" in validate
    and checksum_verified_before_use(osv_step, "OSV_SHA256"),
)
jq_filter = (ROOT / ".github" / "osv" / "deno-lock-sbom.jq").read_text(encoding="utf-8")
check(
    "the deno.lock to CycloneDX jq conversion reads only the installed remote set and refuses an empty SBOM",
    ".redirects" not in validate
    and ".redirects" not in jq_filter
    and
    r'esm\\.sh/(?:v[0-9]+/|stable/)?(?<name>@[^/@?]+/[^@/?]+|[^@/?]+)@(?<version>[0-9][^/?]*)' in jq_filter
    and "jq -f .github/osv/deno-lock-sbom.jq" in validate
    and "> reports/deno-sbom.cdx.json" in validate
    and "the deno.lock conversion produced no component" in validate,
)
check(
    "the SBOM filter errors on a remote key it cannot read and on npm entries instead of dropping them",
    'error("deno.lock entries this SBOM filter cannot read' in jq_filter
    and "((.npm // {}) | keys | length)" in jq_filter,
)
check(
    "validate installs ruff from the checksum-verified release tarball, not pip",
    bump.current_pin(validate, "RUFF") is not None
    and "/tmp/ruff check Tools/ --config Tools/ruff.toml" in validate
    and checksum_verified_before_use(ruff_step, "RUFF_SHA256")
    and not any("pip install" in line for line in non_comment_lines(validate)),
)
squawk_step = static_steps.get("SQL migration lint (squawk)", "")
squawk_excludes = re.findall(r"--exclude=(\S+)", squawk_step)
check(
    "validate installs squawk from the checksum-verified release and lints every migration with the historical rules excluded",
    bump.current_pin(validate, "SQUAWK") is not None
    and "Server/supabase/migrations/*.sql" in squawk_step
    and squawk_excludes
    == [
        (
            "prefer-bigint-over-int,prefer-bigint-over-smallint,require-lock-timeout,"
            "require-statement-timeout,require-concurrent-index-creation,prefer-robust-stmts,"
            "ban-drop-function,ban-drop-view"
        )
    ]
    and checksum_verified_before_use(squawk_step, "SQUAWK_SHA256"),
    f"exclude_args={squawk_excludes}",
)
check(
    "bump_pinned_tools.py's PINS list carries the squawk pin the weekly bump rewrites",
    any(
        pin.name == "squawk"
        and pin.repo == "sbdchd/squawk"
        and pin.prefix == "SQUAWK"
        and pin.asset == "squawk-linux-x64"
        for pin in bump.PINS
    ),
)
check(
    "bump_pinned_tools.py's PINS list covers Deno, the Supabase CLI and butler in their workflows",
    all(
        any(
            pin.name == name and pin.prefix == prefix and pin.file == file
            for pin in bump.PINS
        )
        for name, prefix, file in (
            ("deno", "DENO", ".github/workflows/validate_game_data.yml"),
            ("supabase", "SUPABASE", ".github/workflows/server_e2e.yml"),
            ("butler", "BUTLER", ".github/workflows/release_client.yml"),
        )
    ),
)
deno_lint_step = static_steps.get("Deno lint", "")
check(
    "validate lints both TypeScript surfaces with the Deno it already installs for the type check",
    "run: deno lint Server/supabase/functions Server/gateway" in deno_lint_step,
    deno_lint_step,
)
dependency_review_step = static_steps.get("Dependency review (pull request)", "")
check(
    "validate runs the SHA-pinned dependency review action on pull requests across both lockfiles' scopes and licenses",
    "uses: actions/dependency-review-action@bbc44d14a204704ccc493733616cd1e93a0321ec # v5.0.1"
    in dependency_review_step
    and "if: github.event_name == 'pull_request'" in dependency_review_step
    and "fail-on-severity: low" in dependency_review_step
    and "fail-on-scopes: runtime, development" in dependency_review_step
    and "allow-licenses:" in dependency_review_step,
    dependency_review_step[:300],
)
github_yamls: list[tuple[str, str]] = [
    (workflow_name, read_workflow(workflow_name))
    for workflow_name in sorted(path.name for path in WORKFLOWS.glob("*.yml"))
] + [
    (f".github/actions/{path.parent.name}/action.yml", path.read_text(encoding="utf-8"))
    for path in sorted((ROOT / ".github" / "actions").glob("*/action.yml"))
]
offending_runs = [
    f"{source_name}: {line.strip()}"
    for source_name, source_text in github_yamls
    for line in non_comment_lines(source_text)
    if "npx --yes" in line or "npx -y" in line or "npm install" in line
]
check(
    "no workflow or composite action resolves a tool with npx --yes or an ad-hoc npm install",
    not offending_runs,
    " | ".join(offending_runs),
)
bare_npx = [
    f"{source_name}: {line.strip()}"
    for source_name, source_text in github_yamls
    for line in non_comment_lines(source_text)
    if re.search(r"\bnpx\s", line) and "npx --no-install" not in line
]
check(
    "every npx call in a workflow or composite action is --no-install",
    not bare_npx,
    " | ".join(bare_npx),
)

# harden-runner egress: block jobs name their allowlist; audit jobs carry none yet.
harden_blocked = [
    (
        "deploy_server_environment.yml",
        "supabase",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "registry.npmjs.org:443",
            "api.supabase.com:443",
            "*.supabase.co:443",
            "*.supabase.co:5432",
            "*.pooler.supabase.com:5432",
            "*.pooler.supabase.com:6543",
            "eu.i.posthog.com:443",
            "d2glxqk2uabbnd.cloudfront.net:443",
            "public.ecr.aws:443",
            "esm.sh:443",
            "azure.archive.ubuntu.com:80",
            "security.ubuntu.com:80",
        ],
    ),
    (
        "deploy_gateway_environment.yml",
        "gateway",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "nodejs.org:443",
            "registry.npmjs.org:443",
            "api.cloudflare.com:443",
            "sparrow.cloudflare.com:443",
            "*.workers.dev:443",
            "*.supabase.co:443",
        ],
    ),
    (
        "release_client.yml",
        "build",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "token.actions.githubusercontent.com:443",
            "fulcio.sigstore.dev:443",
            "rekor.sigstore.dev:443",
            "azure.archive.ubuntu.com:80",
            "security.ubuntu.com:80",
        ],
    ),
    (
        "release_client.yml",
        "nightly-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "sync_localization.yml",
        "sync",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
        ],
    ),
    (
        "validate_game_data.yml",
        "review",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "openrouter.ai:443",
        ],
    ),
    (
        "dependabot_auto_merge.yml",
        "dependabot",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "update_pr_branches.yml",
        "update",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
        ],
    ),
    (
        "update_pinned_tools.yml",
        "update",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
        ],
    ),
    (
        "update_pinned_tools.yml",
        "update-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "dependency_audit.yml",
        "audit",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "api.osv.dev:443",
            "osv-vulnerabilities.storage.googleapis.com:443",
        ],
    ),
    (
        "health_check.yml",
        "health",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "*.workers.dev:443",
            "*.pooler.supabase.com:5432",
            "discord.com:443",
            "hc-ping.com:443",
            "azure.archive.ubuntu.com:80",
            "security.ubuntu.com:80",
        ],
    ),
    (
        "release_client.yml",
        "publish",
        [
            "github.com:443",
            "api.github.com:443",
            "uploads.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "tuf-repo-cdn.sigstore.dev:443",
            "tuf-repo.github.com:443",
            "rekor.sigstore.dev:443",
            "storage.googleapis.com:443",
            "*.itch.zone:443",
            "itch.io:443",
            "*.itch.io:443",
        ],
    ),
    (
        "release_client.yml",
        "web-smoke",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "nodejs.org:443",
            "registry.npmjs.org:443",
            "cdn.playwright.dev:443",
            "storage.googleapis.com:443",
            "playwright.download.prss.microsoft.com:443",
            "playwright-akamai.azureedge.net:443",
            "playwright-verizon.azureedge.net:443",
            "azure.archive.ubuntu.com:80",
            "security.ubuntu.com:80",
            "security.ubuntu.com:443",
            "archive.ubuntu.com:80",
            "archive.ubuntu.com:443",
            "*.ec2.archive.ubuntu.com:80",
            "*.ec2.archive.ubuntu.com:443",
        ],
    ),
    (
        "validate_game_data.yml",
        "validate-godot",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
        ],
    ),
    (
        "validate_game_data.yml",
        "headless",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
        ],
    ),
    (
        "validate_game_data.yml",
        "ui",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "azure.archive.ubuntu.com:80",
            "security.ubuntu.com:80",
        ],
    ),
    (
        "validate_game_data.yml",
        "validate-static",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "nodejs.org:443",
            "api.osv.dev:443",
            "osv-vulnerabilities.storage.googleapis.com:443",
            "registry.npmjs.org:443",
            "sparrow.cloudflare.com:443",
            "esm.sh:443",
            "azure.archive.ubuntu.com:80",
            "security.ubuntu.com:80",
        ],
    ),
    (
        "ensure_main_validated.yml",
        "ensure",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "deploy_server.yml",
        "deploy-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "deploy_gateway.yml",
        "deploy-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "deploy_server.yml",
        "deploy-recover",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "deploy_gateway.yml",
        "deploy-recover",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "codeql.yml",
        "analyze",
        [
            "github.com:443",
            "api.github.com:443",
            "uploads.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
        ],
    ),
    (
        "scorecard.yml",
        "analysis",
        [
            "github.com:443",
            "api.github.com:443",
            "codeload.github.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
            "api.deps.dev:443",
            "api.osv.dev:443",
            "api.scorecard.dev:443",
            "www.bestpractices.dev:443",
            "oss-fuzz-build-logs.storage.googleapis.com:443",
            "fulcio.sigstore.dev:443",
            "rekor.sigstore.dev:443",
            "tuf-repo-cdn.sigstore.dev:443",
            "tuf-repo.github.com:443",
        ],
    ),
    (
        "balance_sim.yml",
        "sweep",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
        ],
    ),
    (
        "balance_sim.yml",
        "nightly-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "triage.yml",
        "intake",
        [
            "github.com:443",
            "api.github.com:443",
            "*.githubusercontent.com:443",
            "*.actions.githubusercontent.com:443",
            "*.blob.core.windows.net:443",
        ],
    ),
    (
        "sync_localization.yml",
        "sync-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "update_pr_branches.yml",
        "update-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "dependabot_auto_merge.yml",
        "alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "codeql.yml",
        "alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "scorecard.yml",
        "alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "triage.yml",
        "intake-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
    (
        "windows_nightly.yml",
        "nightly-alert",
        [
            "github.com:443",
            "api.github.com:443",
        ],
    ),
]
# Every scheduled alert job's recover twin holds only issues:write and reaches only the GitHub API.
recover_egress_jobs = (
    ("release_client.yml", "nightly-recover"),
    ("windows_nightly.yml", "nightly-recover"),
    ("balance_sim.yml", "nightly-recover"),
    ("scorecard.yml", "recover"),
    ("codeql.yml", "recover"),
    ("update_pinned_tools.yml", "update-recover"),
    ("sync_localization.yml", "sync-recover"),
    ("triage.yml", "intake-recover"),
    ("update_pr_branches.yml", "update-recover"),
    ("dependabot_auto_merge.yml", "recover"),
)
harden_blocked.extend(
    (workflow_name, job_name, ["github.com:443", "api.github.com:443"])
    for workflow_name, job_name in recover_egress_jobs
)
for workflow_name, job_name, expected_hosts in harden_blocked:
    harden_step = dict(step_blocks(job_block(read_workflow(workflow_name), job_name))).get(
        "Harden the runner (block egress)", ""
    )
    listed = harden_allowed_endpoints(harden_step)
    check(
        f"{workflow_name}:{job_name} blocks egress to exactly the audited allowlist",
        "egress-policy: block" in harden_step and sorted(listed) == sorted(expected_hosts),
        f"expected={sorted(expected_hosts)} got={sorted(listed)}",
    )
# AUDIT EXCEPTION: server_e2e compose DNS; Windows is audit only.
audit_exceptions = {
    ("server_e2e.yml", "e2e"),
    ("windows_nightly.yml", "suites"),
}
audit_jobs = {
    (path.name, job_name)
    for path in sorted(WORKFLOWS.glob("*.yml"))
    for job_name, block in workflow_job_blocks(path.read_text(encoding="utf-8"))
    if any("egress-policy: audit" in line for line in non_comment_lines(block))
}
check(
    "every audit-mode harden-runner job is one of the documented exceptions",
    audit_jobs == audit_exceptions,
    f"expected={sorted(audit_exceptions)} got={sorted(audit_jobs)}",
)
for workflow_name, job_name in sorted(audit_exceptions):
    audit_step = dict(step_blocks(job_block(read_workflow(workflow_name), job_name))).get(
        "Harden the runner (audit egress)", ""
    )
    check(
        f"{workflow_name}:{job_name} still audits egress with no allowlist yet",
        "egress-policy: audit" in audit_step and "allowed-endpoints" not in audit_step,
        audit_step[-300:],
    )
# SYNC: an alert job and its recover job must select the issue by the same title prefix.
filtered_alerts = (
    ("codeql.yml", "alert", "recover", "CodeQL scan failed"),
    ("scorecard.yml", "alert", "recover", "OpenSSF Scorecard failed"),
    ("triage.yml", "intake-alert", "intake-recover", "Task intake failed"),
    ("sync_localization.yml", "sync-alert", "sync-recover", "Sync Localization failed"),
    ("update_pr_branches.yml", "update-alert", "update-recover", "Update PR Branches failed"),
    ("windows_nightly.yml", "nightly-alert", "nightly-recover", "Windows nightly CI failed"),
    ("balance_sim.yml", "nightly-alert", "nightly-recover", "Nightly balance fuzz failed"),
    ("release_client.yml", "nightly-alert", "nightly-recover", "Nightly release rehearsal failed"),
    ("update_pinned_tools.yml", "update-alert", "update-recover", "Pinned tool bump failed"),
)
for workflow_name, alert_job, recover_job, issue_prefix in filtered_alerts:
    workflow_text = read_workflow(workflow_name)
    alert_text = "\n".join(non_comment_lines(job_block(workflow_text, alert_job)))
    recover_text = "\n".join(non_comment_lines(job_block(workflow_text, recover_job)))
    exact_filter = (
        f"'{issue_prefix} in:title' --json number,title --jq "
        f"'[.[] | select(.title | startswith(\"{issue_prefix} on \"))][0].number // \"\"'"
    )
    check(
        f"{workflow_name} selects its alert issue by title prefix, not the first fuzzy hit",
        exact_filter in alert_text
        and exact_filter in recover_text
        and f"--search '{issue_prefix} in:title' --json number --jq" not in workflow_text,
        f"{workflow_name}: {issue_prefix}",
    )

# ORDER: only pull requests share a concurrency group; a non-PR run gets its own github.run_id.
for workflow_name, group_prefix in (
    ("validate_game_data.yml", "validate-game-data"),
    ("codeql.yml", "codeql"),
    ("balance_sim.yml", "balance-sim"),
    ("server_e2e.yml", "server-e2e"),
):
    workflow_text = read_workflow(workflow_name)
    checkout_group = (
        f"  group: {group_prefix}-"
        "${{ github.event_name == 'pull_request' && github.ref || github.run_id }}\n"
    )
    check(
        f"{workflow_name} cancels superseded pull-request runs only and gives non-PR runs a unique group",
        checkout_group in workflow_text
        and "  cancel-in-progress: ${{ github.event_name == 'pull_request' }}\n" in workflow_text
        and "  cancel-in-progress: true\n" not in workflow_text,
    )
check(
    "sync_localization never cancels a stateful catalog sync",
    "  cancel-in-progress: false\n" in read_workflow("sync_localization.yml")
    and "  cancel-in-progress: true\n" not in read_workflow("sync_localization.yml"),
)
dependabot_alert = job_block(dependabot, "alert")
dependabot_recover = job_block(dependabot, "recover")
dependabot_alert_issue = dict(step_blocks(dependabot_alert)).get("Open or update the failure issue", "")
dependabot_recover_issue = dict(step_blocks(dependabot_recover)).get("Close the failure issue", "")
dependabot_title_filter = (
    "gh issue list --state open --search 'Dependabot auto-merge failed in:title' "
    "--json number,title | jq -r --arg title \"$TITLE\" "
    "'[.[] | select(.title == $title)][0].number // \"\"'"
)
check(
    "dependabot_auto_merge reports a failed arming pass and closes the issue once a pass succeeds",
    "    needs: [dependabot]" in dependabot_alert
    and "if: ${{ always() && (needs.dependabot.result == 'failure' || needs.dependabot.result == 'cancelled') }}" in dependabot_alert
    and "    permissions:\n      contents: read\n      issues: write\n" in dependabot_alert
    and "    needs: [dependabot]" in dependabot_recover
    and "if: ${{ !cancelled() && needs.dependabot.result == 'success' }}" in dependabot_recover
    and "    permissions:\n      contents: read\n      issues: write\n" in dependabot_recover,
    dependabot_alert[:400],
)
check(
    "dependabot_auto_merge keys its failure issue on the Dependabot head branch and reports its head commit, not the default branch's",
    "          HEAD_BRANCH: ${{ github.event.workflow_run.head_branch }}\n" in dependabot_alert_issue
    and "          HEAD_BRANCH: ${{ github.event.workflow_run.head_branch }}\n" in dependabot_recover_issue
    and "          HEAD_SHA: ${{ github.event.workflow_run.head_sha }}\n" in dependabot_alert_issue
    and "          HEAD_SHA: ${{ github.event.workflow_run.head_sha }}\n" in dependabot_recover_issue
    and "GITHUB_SHA" not in dependabot_alert_issue
    and "GITHUB_SHA" not in dependabot_recover_issue
    and 'TITLE="Dependabot auto-merge failed on ${HEAD_BRANCH}"' in dependabot_alert_issue
    and 'TITLE="Dependabot auto-merge failed on ${HEAD_BRANCH}"' in dependabot_recover_issue
    and dependabot_title_filter in dependabot_alert_issue
    and dependabot_title_filter in dependabot_recover_issue
    and 'gh issue create --title "$TITLE" --body "$BODY"' in dependabot_alert_issue
    and 'gh issue comment "$EXISTING" --body "$BODY"' in dependabot_alert_issue
    and 'gh issue close "$EXISTING"' in dependabot_recover_issue
    and "gh issue create" not in dependabot_recover_issue
    and '"Dependabot auto-merge failed on ${GITHUB_SHA}"' not in dependabot,
    dependabot_alert_issue[-400:],
)

# WHY: nothing else pins the steering docs that tell the agent to arm auto-merge, not wait on CI.
for steering_doc in (
    ".clinerules",
    ".cline/workflows/ship.md",
    ".agents/runbooks/windows-terminal.md",
):
    steering_text = (ROOT / steering_doc).read_text(encoding="utf-8")
    check(
        f"{steering_doc} tells the agent to arm --auto --merge and end the turn",
        "--auto --merge" in steering_text and "end the turn" in steering_text,
    )

# Shape, not a version: osv-scanner, not this file, keeps a Dependabot bump advisory-free.
gateway_lock = json.loads(
    (ROOT / "Server" / "gateway" / "package-lock.json").read_text(encoding="utf-8")
)
gateway_manifest = json.loads(
    (ROOT / "Server" / "gateway" / "package.json").read_text(encoding="utf-8")
)
web_smoke_lock = json.loads(
    (ROOT / "Tools" / "web_smoke" / "package-lock.json").read_text(encoding="utf-8")
)
check(
    "the gateway lockfile pins wrangler by version and integrity hash",
    lock_pins(gateway_lock, "wrangler"),
)
gateway_ws_override = gateway_manifest.get("overrides", {}).get("ws")
check(
    "the gateway manifest's ws override is the version the lockfile pins, with an integrity hash",
    isinstance(gateway_ws_override, str)
    and lock_pins(gateway_lock, "ws")
    and gateway_lock["packages"]["node_modules/ws"]["version"] == gateway_ws_override,
)
check(
    "the web-smoke lockfile pins playwright by version and integrity hash",
    lock_pins(web_smoke_lock, "playwright"),
)
check(
    "deploy_gateway installs wrangler with npm ci and runs the local binary",
    "npm ci --ignore-scripts --no-audit --no-fund" in gateway
    and "npx --no-install wrangler deploy" in gateway,
)
check(
    "release_client installs Playwright with npm ci from the committed lockfile",
    "cp Tools/web_smoke/package.json Tools/web_smoke/package-lock.json reports/web-smoke/"
    in release
    and "npm ci --no-audit --no-fund --ignore-scripts" in release,
)
check(
    "release_client disables setup-node's implicit package-manager cache",
    "package-manager-cache: false" in release,
)

# composite Godot setup contract
composite = (ROOT / ".github" / "actions" / "setup-godot-project" / "action.yml").read_text(
    encoding="utf-8"
)
check(
    "the composite Godot setup SHA-pins actions/cache and setup-godot",
    sha_pins(composite, "actions/cache", "chickensoft-games/setup-godot"),
)
check(
    "the composite Godot setup lets a release workflow disable the import cache",
    "if: inputs.cache == 'true'" in composite and 'cache: "false"' in release,
)
check(
    "the composite passes its cache decision to setup-godot's own download cache",
    "cache: ${{ inputs.cache == 'true' }}" in composite,
)
for workflow_name in (
    "validate_game_data.yml",
    "release_client.yml",
    "balance_sim.yml",
    "triage.yml",
    "update_pr_branches.yml",
    "windows_nightly.yml",
):
    workflow_text = read_workflow(workflow_name)
    check(
        f"{workflow_name} sets Godot up through the composite action only",
        "uses: ./.github/actions/setup-godot-project" in workflow_text
        and "chickensoft-games/setup-godot@" not in workflow_text,
    )
check(
    "the composite import keeps a 5-minute bound (composite steps cannot set timeout-minutes)",
    "run: timeout 300 godot --headless --path . --import" in composite,
)
check(
    "update_pr_branches disables the import cache so a branch tree cannot seed main's cache key",
    'import: "false"' in read_workflow("update_pr_branches.yml")
    and 'cache: "false"' in read_workflow("update_pr_branches.yml"),
)
check(
    "validate proves the deploy bundle from the lockfile with wrangler deploy --dry-run",
    "npm ci --ignore-scripts --no-audit --no-fund" in validate
    and "cp wrangler.toml.example wrangler.toml" in validate
    and "npx --no-install wrangler deploy --dry-run" in validate,
)

# Node coverage floors keep the measured basement with no dependency to pin
check(
    "the ingest suite enforces Node's coverage floors",
    "--test-coverage-lines=95 --test-coverage-branches=90 --test-coverage-functions=95"
    in validate,
)
check(
    "the gateway suite enforces Node's coverage floors",
    "--test-coverage-lines=80 --test-coverage-branches=60 --test-coverage-functions=75"
    in validate,
)

# template-injection regressions: expressions stay out of run: blocks
health_check = read_workflow("health_check.yml")
check(
    "the PR comment step passes the number through env instead of a run: expression",
    'gh pr comment "$PR_NUMBER"' in validate
    and "--body-file review.md --edit-last --create-if-none" in validate
    and "gh pr comment ${{" not in validate,
)
anti_slop_step = dict(step_blocks(validate_static)).get("Anti-slop diff (pull request)", "")
mutation_step = dict(step_blocks(job_block(validate, "headless"))).get(
    "Diff mutation check (pull request)", ""
)
anti_slop_run = "\n".join(non_comment_lines(anti_slop_step))
mutation_run = "\n".join(non_comment_lines(mutation_step))
check(
    "the anti-slop diff and mutation steps read the pull request and merge-queue base shas from env",
    validate.count("PR_BASE_SHA: ${{ github.event.pull_request.base.sha }}") == 2
    and validate.count("MERGE_BASE_SHA: ${{ github.event.merge_group.base_sha }}") == 2
    and validate.count('base="${PR_BASE_SHA:-${MERGE_BASE_SHA:-}}"') == 2
    and validate.count("if: github.event_name == 'pull_request' || github.event_name == 'merge_group'") == 2
    and 'python3 Tools/line_godot_slop.py --diff --base "$base"' in anti_slop_run
    and "python3 Tools/mutate_diff.py \\" in mutation_run
    and '--base "$base"' in mutation_run
    and "--base ${{ github.event.pull_request.base.sha }}" not in validate
    and "--base ${{ github.event.merge_group.base_sha }}" not in validate,
    f"anti_slop={anti_slop_run[:200]} mutation={mutation_run[:200]}",
)
balance = read_workflow("balance_sim.yml")
check(
    "balance_sim builds its issue text from GITHUB_SHA, not an expression",
    "${GITHUB_SHA}" in balance and "${{ github.sha }}" not in balance,
)
check(
    "health_check's Summarise step reads its step outputs through env",
    "CRITICAL: ${{ steps.verdict.outputs.critical }}" in health_check
    and "EXPECTED_TRAFFIC: ${{ steps.poll.outputs.expect || 'unknown' }}" in health_check
    and "**critical: ${{ steps.verdict" not in health_check,
)
balance_sweep = job_block(balance, "sweep")
balance_alert = job_block(balance, "nightly-alert")
balance_alert_steps = dict(step_blocks(balance_alert))
check(
    "balance_sim keeps issues: write off the sweep job that runs pull-request code",
    "    permissions:" not in balance_sweep
    and all("issues: write" not in line for line in non_comment_lines(balance_sweep))
    and "outputs:\n      repro: ${{ steps.repro.outputs.repro }}" in balance_sweep
    and "id: repro" in balance_sweep
    and "REPRO: ${{ needs.sweep.outputs.repro }}"
    in balance_alert_steps.get("Open or update the failure issue", ""),
    balance_sweep[:300],
)
check(
    "balance_sim reports a failed or timed-out nightly sweep from its own issues: write job",
    "    needs: [sweep]" in balance_alert
    and "if: ${{ always() && github.event_name == 'schedule' && (needs.sweep.result == 'failure'"
    " || needs.sweep.result == 'cancelled') }}" in balance_alert
    and "    permissions:\n      contents: read\n      issues: write\n" in balance_alert
    and "GH_REPO: ${{ github.repository }}"
    in balance_alert_steps.get("Open or update the failure issue", ""),
    balance_alert[:400],
)
health_steps = dict(step_blocks(job_block(health_check, "health")))
health_issue_step = health_steps.get("Open or update the health issue", "")
health_close_step = health_steps.get("Close the health issue when no critical check fires", "")
health_issue_filter = (
    "gh issue list --state open --search 'Telemetry health check firing in:title' "
    "--json number,title --jq '[.[] | select(.title | startswith(\"Telemetry health check firing\"))]"
    "[0].number // \"\"'"
)
check(
    "health_check files one tracking issue for a failed probe, poll or critical finding even when ALERT_WEBHOOK_URL is unset",
    "    permissions:\n      contents: read\n      issues: write\n" in job_block(health_check, "health")
    and "Telemetry health check firing in:title" in health_issue_step
    and health_issue_filter in health_issue_step
    and 'gh issue create --title "Telemetry health check firing: ${subject}"' in health_issue_step
    and 'gh issue comment "$EXISTING" --body "$BODY"' in health_issue_step
    and "${GITHUB_SHA}" in health_issue_step
    and "${{ github.sha }}" not in health_check
    and "GH_REPO: ${{ github.repository }}" in health_issue_step
    and "steps.verdict.outputs.warning" not in health_issue_step,
    health_issue_step[-300:],
)
check(
    "health_check closes the tracking issue once the probe, poll and critical checks are quiet",
    "Telemetry health check firing in:title" in health_close_step
    and health_issue_filter in health_close_step
    and "steps.probe.outcome == 'success'" in health_close_step
    and "steps.poll.outcome == 'success'" in health_close_step
    and "steps.verdict.outputs.critical == '0'" in health_close_step
    and "steps.verdict.outputs.warning" not in health_close_step
    and 'gh issue close "$EXISTING"' in health_close_step,
    health_close_step[-300:],
)
# dependency automation
dependabot_config = (ROOT / ".github" / "dependabot.yml").read_text(encoding="utf-8")
ecosystems = dependabot_config.count("- package-ecosystem:")
check(
    "dependabot sets a 7-day cooldown on every configured ecosystem",
    ecosystems == 3 and dependabot_config.count("default-days: 7") == ecosystems,
)
check(
    "dependabot watches both committed npm lockfiles",
    'directory: "/Server/gateway"' in dependabot_config
    and 'directory: "/Tools/web_smoke"' in dependabot_config,
)
check(
    "dependabot's github-actions entry also scans the composite action directories",
    "directories:" in dependabot_config
    and '- "/.github/actions/*"' in dependabot_config
    and (ROOT / ".github" / "actions" / "setup-godot-project" / "action.yml").is_file(),
)

dependabot_job = job_block(dependabot, "dependabot")
auto_merge_script = next(
    (block for _, block in step_blocks(dependabot_job) if "gh pr merge" in block), ""
)
arm_lines = [line.strip() for line in auto_merge_script.splitlines()]
files_at = next(
    (
        index
        for index, line in enumerate(arm_lines)
        if line.startswith('changed_files="$(gh api') and "pulls/$pr/files" in line
    ),
    -1,
)
guard_at = next(
    (
        index
        for index, line in enumerate(arm_lines)
        if line.startswith("if ") and "grep -q '^Server/gateway/'" in line
    ),
    -1,
)
exit_at = (
    next((index for index in range(guard_at + 1, len(arm_lines)) if arm_lines[index] == "exit 0"), -1)
    if guard_at >= 0
    else -1
)
merge_at = next((index for index, line in enumerate(arm_lines) if "gh pr merge" in line), -1)
check(
    "a Server/gateway/ change exits on the PR's file list before gh pr merge is reached",
    files_at >= 0
    and guard_at > files_at
    and exit_at > guard_at
    and merge_at > exit_at
    and "--paginate" in arm_lines[files_at]
    and "--jq '.[].filename'" in arm_lines[files_at]
    and "deploys the production Worker" in arm_lines[guard_at + 1],
)
check(
    "the auto-merge guard uses the same prefix deploy_gateway pushes on",
    '- "Server/gateway/**"' in gateway_entry and "grep -q '^Server/gateway/'" in dependabot,
)

# repository security posture
check("SECURITY.md exists", (ROOT / "SECURITY.md").is_file())
scorecard_text = read_workflow("scorecard.yml")
check(
    "the Scorecard workflow SHA-pins every action and publishes the result",
    sha_pins(
        scorecard_text,
        "actions/checkout",
        "ossf/scorecard-action",
        "actions/upload-artifact",
        "github/codeql-action/upload-sarif",
    )
    and "publish_results: true" in scorecard_text,
)
check(
    "the Scorecard workflow keeps the top-level token read-only and scopes writes per job",
    "\npermissions:\n  contents: read\n" in scorecard_text
    and scorecard_text.count("security-events: write") == 1
    and scorecard_text.count("id-token: write") == 1,
)
scorecard_alert = job_block(scorecard_text, "alert")
scorecard_alert_issue = dict(step_blocks(scorecard_alert)).get("Open or update the failure issue", "")
check(
    "the Scorecard workflow reports a failed run on one tracking issue",
    "    needs: [analysis]" in scorecard_alert
    and "if: ${{ always() && (needs.analysis.result == 'failure' || needs.analysis.result == 'cancelled') }}" in scorecard_alert
    and "    permissions:\n      contents: read\n      issues: write\n" in scorecard_alert
    and "OpenSSF Scorecard failed in:title" in scorecard_alert_issue
    and 'gh issue create --title "OpenSSF Scorecard failed on ${GITHUB_SHA}"' in scorecard_alert_issue
    and 'gh issue comment "$EXISTING" --body "$BODY"' in scorecard_alert_issue,
    scorecard_alert[:400],
)

# least-privilege permissions: the top-level token is read-only, writes live on the job
sync_alert = job_block(sync, "sync-alert")
sync_alert_issue = dict(step_blocks(sync_alert)).get("Open or update the failure issue", "")
check(
    "sync_localization keeps the token read-only and writes only through the minted app token",
    "\npermissions:\n  contents: read\n" in sync
    and "    permissions:" not in job_block(sync, "sync")
    and "\n  contents: write\n" not in sync.split("jobs:", 1)[0]
    and "actions: write" not in sync,
)
check(
    "sync_localization reports a failed sync on one tracking issue from a read-only-plus-issues job",
    "    needs: [sync]" in sync_alert
    and "if: ${{ always() && (needs.sync.result == 'failure' || needs.sync.result == 'cancelled') }}"
    in sync_alert
    and "    permissions:\n      contents: read\n      issues: write\n" in sync_alert
    and "Sync Localization failed in:title" in sync_alert_issue
    and 'gh issue create --title "Sync Localization failed on ${GITHUB_SHA}"' in sync_alert_issue
    and 'gh issue comment "$EXISTING" --body "$BODY"' in sync_alert_issue
    and "GH_REPO: ${{ github.repository }}" in sync_alert_issue,
    sync_alert[:400],
)
update = read_workflow("update_pr_branches.yml")
check(
    "update_pr_branches keeps the top-level token read-only and scopes pull-requests write to the job",
    "\npermissions:\n  contents: read\n" in update
    and "    permissions:\n      contents: read\n      pull-requests: write\n" in update
    and "\n  pull-requests: write\n" not in update.split("jobs:", 1)[0],
)
update_alert = job_block(update, "update-alert")
update_alert_issue = dict(step_blocks(update_alert)).get("Open or update the failure issue", "")
check(
    "update_pr_branches reports a failed sweep once per head commit",
    "    needs: [update]" in update_alert
    and "if: ${{ always() && (needs.update.result == 'failure' || needs.update.result == 'cancelled') }}"
    in update_alert
    and "    permissions:\n      contents: read\n      issues: write\n" in update_alert
    and "Update PR Branches failed in:title" in update_alert_issue
    and 'MARKER="<!-- update-pr-branches-alert:${GITHUB_SHA} -->"' in update_alert_issue
    and 'gh issue create --title "Update PR Branches failed on ${GITHUB_SHA}"' in update_alert_issue
    and "is already recorded on issue #${EXISTING}" in update_alert_issue,
    update_alert[:400],
)

# ORDER: immutable releases lock a published tag and its assets; only the prerelease flag can move.
publish_steps = dict(step_blocks(publish))
release_step = publish_steps.get("Create or update GitHub release", "")
verify_step = publish_steps.get("Verify the archives (SHA256SUMS and build provenance)", "")
check(
    "publish re-verifies the downloaded archives' checksums and provenance before creating a release",
    "sha256sum -c SHA256SUMS.txt" in verify_step
    and 'gh attestation verify "$archive" --repo "$GITHUB_REPOSITORY"' in verify_step
    and "shopt -s nullglob" in verify_step
    and "archives=(dist/HololiveTheProphecy-*.zip)" in verify_step
    and '[ "${#archives[@]}" -lt 1 ]' in verify_step
    and 'for archive in "${archives[@]}"' in verify_step
    and "GH_TOKEN: ${{ github.token }}" in verify_step
    and "      attestations: read" in publish
    and 0 <= publish.find("- name: Verify the archives (SHA256SUMS and build provenance)")
    < publish.find("- name: Create or update GitHub release"),
    verify_step,
)
release_build = job_block(release, "build")
release_build_steps = dict(step_blocks(release_build))
attest_sbom_step = release_build_steps.get("Attest the release SBOM", "")
sbom_step = release_build_steps.get("Generate the release SBOM (CycloneDX)", "")
check(
    "release_client passes the engine version through env, never inline into the run block",
    "GODOT_VERSION: ${{ needs.version.outputs.godot }}" in sbom_step
    and '${{' not in sbom_step.split("run:", 1)[-1],
    sbom_step,
)
check(
    "release_client generates a CycloneDX SBOM, ships it in dist and attests it with the archives",
    'python3 Tools/make_release_sbom.py --godot-version "$GODOT_VERSION" --out reports/release/sbom.cdx.json'
    in sbom_step
    and "cp reports/release/sbom.cdx.json dist/sbom.cdx.json" in release_build
    and "(cd dist && sha256sum ./*.zip ./sbom.cdx.json > SHA256SUMS.txt)" in release_build
    and "uses: actions/attest@1e69f48acb82d1966a394da916b4c1698aa569d6 # v4.2.2" in attest_sbom_step
    and 'subject-path: "dist/HololiveTheProphecy-*.zip"' in attest_sbom_step
    and "sbom-path: dist/sbom.cdx.json" in attest_sbom_step
    and 'if: ${{ github.event_name != \'pull_request\' || github.event.pull_request.head.repo.full_name == github.repository }}'
    in attest_sbom_step,
    attest_sbom_step,
)
check(
    "release_client publishes the SBOM and verifies its attestation alongside provenance",
    "gh attestation verify \"$archive\" --repo \"$GITHUB_REPOSITORY\" --predicate-type https://cyclonedx.org/bom"
    in verify_step
    and "sbom.cdx.json" in release_step
    and release_step.count("dist/sbom.cdx.json") == 2
    and "EXPECTED=\"$(printf '%s\\n' HololiveTheProphecy-web.zip HololiveTheProphecy-linux-x86_64.zip HololiveTheProphecy-windows-x86_64.zip SHA256SUMS.txt sbom.cdx.json | sort)\""
    in release_step,
    release_step[:400],
)
mismatch_at = release_step.find('if [ "$EXISTING" != "$EXPECTED" ]; then')
mismatch_branch = (
    release_step[mismatch_at:release_step.find("is published with every asset", mismatch_at)]
    if mismatch_at >= 0
    else ""
)
draft_at = release_step.find('if [ "$IS_DRAFT" = "true" ]; then')
draft_branch = (
    release_step[draft_at:mismatch_at] if 0 <= draft_at < mismatch_at else ""
)
check(
    "release_client never rewrites a published release's assets (immutable releases)",
    'IS_DRAFT="$(gh release view "$TAG"' in release_step
    and 'IS_PRERELEASE="$(gh release view "$TAG"' in release_step
    and 'EXISTING="$(gh release view "$TAG"' in release_step
    and mismatch_at >= 0
    and "exit 1" in mismatch_branch
    and "refusing to write over a published release" in mismatch_branch
    and "immutable releases cannot be rewritten" in mismatch_branch
    and "is published with every asset" not in mismatch_branch
    and "--clobber" not in publish
    and 'gh release edit "$TAG" --prerelease=false' in publish,
    mismatch_branch or release_step[-300:],
)
check(
    "release_client refuses a leftover draft release instead of treating it as published",
    draft_at >= 0
    and "exit 1" in draft_branch
    and "draft" in draft_branch
    and "immutable releases cannot be rewritten" not in draft_branch
    and "already published" not in draft_branch,
    draft_branch or release_step[:300],
)
check(
    "release_client scopes the publish job to the protected release environment",
    "    environment: release" in publish and "on the `release` environment" in release,
)
itch_step = publish_steps.get("Push to itch.io (optional)", "")
check(
    "release_client's itch upload pushes the published release's own assets, checked against SHA256SUMS.txt",
    'gh release download "$TAG" --repo "$GITHUB_REPOSITORY" --dir "$assets"' in itch_step
    and 'sha256sum -c SHA256SUMS.txt' in itch_step
    and "if gh release view" not in itch_step
    and "assets=dist" not in itch_step
    and itch_step.count('butler push "$assets/') == 3
    and "GH_TOKEN: ${{ github.token }}" in itch_step,
    itch_step[-300:],
)
nightly_alert = job_block(release, "nightly-alert")
nightly_issue = dict(step_blocks(nightly_alert)).get("Open or update the failure issue", "")
check(
    "release_client's nightly rehearsal reports a failed or cancelled job on one issue",
    "    needs: [version, build, windows-smoke, web-smoke]" in nightly_alert
    and "    if: ${{ always() && github.event_name == 'schedule' && (needs.version.result != 'success' || needs.build.result != 'success' || needs.windows-smoke.result != 'success' || needs.web-smoke.result != 'success') }}"
    in nightly_alert
    and "Nightly release rehearsal failed in:title" in nightly_issue
    and "${GITHUB_SHA}" in nightly_issue
    and "${{ github.sha }}" not in nightly_alert
    and "GH_REPO: ${{ github.repository }}" in nightly_issue
    and 'if [ -n "$EXISTING" ]; then\n'
    '            gh issue comment "$EXISTING" --body "$BODY"\n'
    "          else\n"
    '            gh issue create --title "Nightly release rehearsal failed on ${GITHUB_SHA}" --body "$BODY"\n'
    "          fi" in nightly_issue,
    nightly_alert[:300],
)
release_notes_path = ROOT / ".github" / "release.yml"
release_notes_config = release_notes_path.read_text(encoding="utf-8") if release_notes_path.is_file() else ""
release_notes_lines = [line.strip() for line in non_comment_lines(release_notes_config)]
check(
    "release.yml excludes the bot authors from generated notes and groups PRs by the repository labels",
    release_notes_path.is_file()
    and "--generate-notes" in release_step
    and "changelog:" in release_notes_lines
    and "exclude:" in release_notes_lines
    and "authors:" in release_notes_lines
    and release_notes_lines.count("- dependabot[bot]") == 1
    and release_notes_lines.count("- github-actions[bot]") == 1
    and all(
        f"- title: {title}" in release_notes_lines
        for title in ("Features", "Bug Fixes", "Documentation", "Dependencies", "Other Changes")
    )
    and all(
        f"- {label}" in release_notes_lines
        for label in ("enhancement", "bug", "documentation", "dependencies")
    )
    and '- "*"' in release_notes_lines,
    release_notes_config[:400],
)

# ORDER: the weekly bump pushes and opens its PR with the App token so required checks run on it.
update_tools = read_workflow("update_pinned_tools.yml")
update_tools_job = job_block(update_tools, "update")
update_tools_steps = dict(step_blocks(update_tools_job))
update_check = update_tools_steps.get("Check the bot app credentials", "")
update_checkout = update_tools_steps.get("Checkout", "")
update_bump = update_tools_steps.get("Bump the pins", "")
update_mint = update_tools_steps.get("Mint the bot token", "")
update_open = update_tools_steps.get("Open or update the pull request", "")
update_fail = update_tools_steps.get("Fail when a release lookup failed", "")
check(
    "Update Pinned Tools' credential check fails the run when either bot app secret is unset",
    "APP_ID: ${{ secrets.CI_BOT_APP_ID }}" in update_check
    and "APP_PRIVATE_KEY: ${{ secrets.CI_BOT_APP_PRIVATE_KEY }}" in update_check
    and 'if [ -z "${APP_ID:-}" ] || [ -z "${APP_PRIVATE_KEY:-}" ]; then' in update_check
    and 'echo "::error::CI_BOT_APP_ID or CI_BOT_APP_PRIVATE_KEY is unset' in update_check
    and "exit 1" in update_check
    and "::notice::" not in update_check,
    update_check,
)
check(
    "Update Pinned Tools mints its push token from the CI_BOT_APP_ID app credentials",
    "id: bot_token" in update_mint
    and "uses: actions/create-github-app-token@acaece7d8da19e4b5d04e168913c70a76932682e # v3.5.0"
    in update_mint
    and "app-id: ${{ secrets.CI_BOT_APP_ID }}" in update_mint
    and "private-key: ${{ secrets.CI_BOT_APP_PRIVATE_KEY }}" in update_mint
    and "        if: steps.bump.outputs.moved == 'true'\n" in update_mint
    and "continue-on-error: true" in update_mint
    and sorted(
        line.strip() for line in update_mint.splitlines() if line.strip().startswith("permission-")
    )
    == [
        "permission-contents: write",
        "permission-pull-requests: write",
        "permission-workflows: write",
    ],
    update_mint,
)
check(
    "Update Pinned Tools pushes and opens its pull request with the minted app token",
    "        if: steps.bump.outputs.moved == 'true'\n" in update_open
    and "persist-credentials: false" in update_checkout
    and 'if [ -z "${BOT_TOKEN:-}" ]; then' in update_open
    and 'GH_TOKEN="$BOT_TOKEN" gh auth setup-git' in update_open
    and 'GH_TOKEN="$BOT_TOKEN" git push --force --set-upstream origin "$branch"' in update_open
    and 'GH_TOKEN="$BOT_TOKEN" gh pr create' in update_open
    and "git add .github/workflows/validate_game_data.yml .github/workflows/server_e2e.yml .github/workflows/release_client.yml"
    in update_open
    and 'GH_TOKEN="$BOT_TOKEN" gh pr merge "$pr" --auto --merge' in update_open,
    update_open,
)
supabase_guard = re.search(
    r'if \[ "\$supabase_moved" = "true" \]; then(?P<body>.*?)\n\s+fi\n', update_open, re.S)
check(
    "Update Pinned Tools leaves a Supabase CLI bump for a human instead of arming auto-merge",
    "supabase_moved=false" in update_open
    and 'if [ -n "$(git diff --name-only -- .github/workflows/server_e2e.yml)" ]; then'
    in update_open
    and "leaving this pull request for a human to land." in update_open
    and update_open.index("supabase_moved")
    < update_open.index('gh pr merge "$pr" --auto --merge'),
    update_open[-500:],
)
check(
    "...and the moved Supabase pin ends the run before any auto-merge is armed",
    supabase_guard is not None
    and "exit 0" in supabase_guard.group("body")
    and "--auto --merge" not in supabase_guard.group("body")
    and supabase_guard.start() < update_open.index('gh pr merge "$pr" --auto --merge')
    and 'gh pr merge "$pr" --auto --merge' in update_open,
    (supabase_guard.group("body") if supabase_guard else update_open[-400:]),
)
supabase_moved_set = re.search(
    r'if \[ -n "\$\(git diff --name-only -- \.github/workflows/server_e2e\.yml\)" \]; then'
    r"(?P<body>.*?)\n\s+fi\n",
    update_open,
    re.S,
)
check(
    "Update Pinned Tools sets supabase_moved=true inside the server_e2e.yml diff block before the commit",
    supabase_moved_set is not None
    and "supabase_moved=true" in supabase_moved_set.group("body")
    and update_open.index("supabase_moved=false") < supabase_moved_set.start()
    and supabase_moved_set.start() < update_open.index('git commit -m "$title"'),
    update_open[-500:],
)
check(
    "Update Pinned Tools disarms a previously armed auto-merge before force-pushing",
    'gh pr list --head "$branch" --state open --json autoMergeRequest' in update_open
    and "any(.[]; .autoMergeRequest != null)" in update_open
    and 'GH_TOKEN="$BOT_TOKEN" gh pr merge "$branch" --disable-auto' in update_open
    and update_open.index("--disable-auto")
    < update_open.index('git push --force --set-upstream origin "$branch"'),
    update_open[-500:],
)
disarm_block = (
    '          armed="$(GH_TOKEN="$BOT_TOKEN" gh pr list --head "$branch" --state open --json '
    "autoMergeRequest --jq 'any(.[]; .autoMergeRequest != null)')\"\n"
    '          if [ "$armed" = "true" ]; then\n'
    '            GH_TOKEN="$BOT_TOKEN" gh pr merge "$branch" --disable-auto\n'
    "          fi\n"
)
check(
    "Update Pinned Tools fails the run when the armed check or the disarm itself fails",
    "set -euo pipefail" in update_open
    and disarm_block in update_open
    and "if gh pr merge" not in update_open
    and "set +e" not in update_open
    and "|| true" not in update_open
    and "|| :" not in update_open
    and "2>/dev/null" not in update_open
    and "continue-on-error" not in update_open,
    update_open[-400:],
)
check(
    "Update Pinned Tools fails the run rather than arming auto-merge with GITHUB_TOKEN",
    "elif gh pr merge" not in update_open
    and "::error::the GitHub App token could not arm auto-merge" in update_open
    and "exit 1" in update_open,
    update_open[-400:],
)
check(
    "Update Pinned Tools fails the run when the bump script could not read an upstream release",
    'python3 Tools/bump_pinned_tools.py || status=$?' in update_bump
    and 'echo "status=$status" >> "$GITHUB_OUTPUT"' in update_bump
    and "        if: steps.bump.outputs.status != '0'\n" in update_fail
    and "BUMP_STATUS: ${{ steps.bump.outputs.status }}" in update_fail
    and "exited ${BUMP_STATUS}:" in update_fail
    and "exit 1" in update_fail,
    update_fail,
)
check(
    "Update Pinned Tools computes moved from the workflow-file diff, not unconditionally",
    'if git diff --quiet -- .github/workflows/; then\n'
    '            echo "moved=false" >> "$GITHUB_OUTPUT"\n'
    "          else\n" in update_bump
    and '            echo "moved=true" >> "$GITHUB_OUTPUT"\n'
    "          fi" in update_bump
    and update_bump.count('echo "moved=true" >> "$GITHUB_OUTPUT"') == 1
    and update_bump.count('echo "moved=false" >> "$GITHUB_OUTPUT"') == 1
    and update_bump.index('echo "moved=true"') > update_bump.index('echo "moved=false"'),
    update_bump[-400:],
)
python_tooling = dict(step_blocks(validate_static)).get("Python tooling tests", "")
python_tooling_runs = [
    line.strip() for line in non_comment_lines(python_tooling) if line.strip()
]
check(
    "Update Pinned Tools bumps the pins with the script and opens nothing when no pin moved",
    "python3 Tools/bump_pinned_tools.py" in update_tools_job
    and "Tools/bump_pinned_tools_test.py \\" in python_tooling_runs
    and "Tools/bump_pinned_tools_test.py" in preflight_text,
    f"{python_tooling_runs[-6:]}",
)
check(
    "make_release_sbom_test.py is registered in the CI test list and the preflight gate table",
    "Tools/make_release_sbom_test.py \\" in python_tooling_runs
    and "Tools/make_release_sbom_test.py" in preflight_text,
    f"{python_tooling_runs[-6:]}",
)
pwsh_lint_step = dict(step_blocks(validate_static)).get("PowerShell tooling lint", "")
pwsh_lint_step_runs = [
    line.strip() for line in non_comment_lines(pwsh_lint_step) if line.strip()
]
check(
    "pwsh_lint.py runs as a validate static gate and its suite is registered in CI and preflight",
    "run: python3 Tools/pwsh_lint.py" in pwsh_lint_step_runs
    and "Tools/pwsh_lint_test.py \\" in python_tooling_runs
    and "Invoke-Gate -Name 'PowerShell lint' -FilePath $python.Source -Arguments @('Tools/pwsh_lint.py')"
    in preflight_text
    and "@{ Name = 'PowerShell host rules'; Script = 'Tools/pwsh_lint_test.py' }" in preflight_text,
    pwsh_lint_step_runs[-4:],
)
check(
    "Update Pinned Tools pins its actions, blocks egress and keeps the top-level token read-only",
    sha_pins(
        update_tools,
        "actions/checkout",
        "step-security/harden-runner",
        "actions/create-github-app-token",
    )
    and "\npermissions:\n  contents: read\n" in update_tools
    and "egress-policy: block" in update_tools_job
    and "    permissions:" not in update_tools_job,
)
update_tools_alert_job = job_block(update_tools, "update-alert")
update_tools_alert_issue = dict(step_blocks(update_tools_alert_job)).get(
    "Open or update the failure issue", ""
)
check(
    "Update Pinned Tools reports a failed scheduled bump from its own job, so the bump job holds no write",
    "needs: [update]" in update_tools_alert_job
    and "if: ${{ always() && github.event_name == 'schedule' && (needs.update.result == 'failure'"
    " || needs.update.result == 'cancelled') }}" in update_tools_alert_job
    and "    permissions:\n      contents: read\n      issues: write\n" in update_tools_alert_job
    and "Pinned tool bump failed in:title" in update_tools_alert_issue
    and 'gh issue create --title "Pinned tool bump failed on ${GITHUB_SHA}"'
    in update_tools_alert_issue
    and 'gh issue comment "$EXISTING" --body "$BODY"' in update_tools_alert_issue,
    update_tools_alert_job[:400],
)
deploy_alert_cases = (
    ("deploy_server.yml", "Deploy Server failed"),
    ("deploy_gateway.yml", "Deploy Edge Gateway failed"),
)
for workflow_name, issue_prefix in deploy_alert_cases:
    deploy_alert_job = job_block(read_workflow(workflow_name), "deploy-alert")
    deploy_alert_issue = dict(step_blocks(deploy_alert_job)).get(
        "Open or update the failure issue", ""
    )
    alert_issue_filter = (
        f"gh issue list --state open --search '{issue_prefix} in:title' --json number,title "
        f"--jq '[.[] | select(.title | startswith(\"{issue_prefix} on \"))][0].number // \"\"'"
    )
    check(
        f"{workflow_name}'s deploy-alert job files one issue for a failed or cancelled deploy, with its own issues: write",
        "    needs: [staging, production]" in deploy_alert_job
        and "    if: ${{ always() && (needs.staging.result == 'failure'"
        " || needs.production.result == 'failure' || needs.staging.result == 'cancelled'"
        " || needs.production.result == 'cancelled') }}" in deploy_alert_job
        and "    permissions:\n      contents: read\n      issues: write\n" in deploy_alert_job
        and f"'{issue_prefix} in:title'" in deploy_alert_issue
        and alert_issue_filter in deploy_alert_issue
        and f'gh issue create --title "{issue_prefix} on ${{GITHUB_SHA}}"' in deploy_alert_issue
        and 'gh issue comment "$EXISTING" --body "$BODY"' in deploy_alert_issue
        and "STAGING_RESULT: ${{ needs.staging.result }}" in deploy_alert_issue
        and "PRODUCTION_RESULT: ${{ needs.production.result }}" in deploy_alert_issue
        and "GH_REPO: ${{ github.repository }}" in deploy_alert_issue,
        deploy_alert_job[:400],
    )
deploy_recover_if = (
    "    if: ${{ !cancelled() && github.event_name == 'push' && needs.staging.result == 'success'"
    " && needs.production.result == 'success' && needs.staging.outputs.configured == 'true'"
    " && needs.production.outputs.configured == 'true' }}"
)
deploy_recover_cases = (
    ("deploy_server.yml", "Deploy Server failed"),
    ("deploy_gateway.yml", "Deploy Edge Gateway failed"),
)
for workflow_name, issue_prefix in deploy_recover_cases:
    deploy_recover_job = job_block(read_workflow(workflow_name), "deploy-recover")
    deploy_recover_step = dict(step_blocks(deploy_recover_job)).get("Close the failure issue", "")
    recover_issue_filter = (
        f"gh issue list --state open --search '{issue_prefix} in:title' --json number,title "
        f"--jq '[.[] | select(.title | startswith(\"{issue_prefix} on \"))][0].number // \"\"'"
    )
    recover_conditions = [
        line for line in deploy_recover_job.splitlines() if line.startswith("    if: ")
    ]
    check(
        f"{workflow_name}'s deploy-recover job closes the failure issue only after a clean two-stage push deploy",
        "    needs: [staging, production]" in deploy_recover_job
        and recover_conditions == [deploy_recover_if]
        and "    permissions:\n      contents: read\n      issues: write\n" in deploy_recover_job
        and recover_issue_filter in deploy_recover_step
        and 'gh issue close "$EXISTING"' in deploy_recover_step
        and "gh issue create" not in deploy_recover_step,
        deploy_recover_job[:400],
    )


# self-healing alerts: a clean scheduled run closes the tracking issue its alert job opened
recover_cases = (
    (
        "release_client.yml", "nightly-alert", "nightly-recover", "Nightly release rehearsal failed",
        (
            "if: ${{ !cancelled() && github.event_name == 'schedule' "
            "&& needs.version.result == 'success' && needs.build.result == 'success' "
            "&& needs.windows-smoke.result == 'success' && needs.web-smoke.result == 'success' }}"
        ),
    ),
    (
        "windows_nightly.yml", "nightly-alert", "nightly-recover", "Windows nightly CI failed",
        (
            "if: ${{ !cancelled() && github.event_name == 'schedule' "
            "&& needs.version.result == 'success' && needs.suites.result == 'success' }}"
        ),
    ),
    (
        "balance_sim.yml", "nightly-alert", "nightly-recover", "Nightly balance fuzz failed",
        "if: ${{ !cancelled() && github.event_name == 'schedule' && needs.sweep.result == 'success' }}",
    ),
    (
        "scorecard.yml", "alert", "recover", "OpenSSF Scorecard failed",
        "if: ${{ !cancelled() && needs.analysis.result == 'success' }}",
    ),
    (
        "codeql.yml", "alert", "recover", "CodeQL scan failed",
        (
            "if: ${{ !cancelled() && github.event_name != 'pull_request' "
            "&& github.event_name != 'merge_group' && needs.analyze.result == 'success' }}"
        ),
    ),
    (
        "update_pinned_tools.yml", "update-alert", "update-recover", "Pinned tool bump failed",
        "if: ${{ !cancelled() && github.event_name == 'schedule' && needs.update.result == 'success' }}",
    ),
    (
        "sync_localization.yml", "sync-alert", "sync-recover", "Sync Localization failed",
        "if: ${{ !cancelled() && needs.sync.result == 'success' }}",
    ),
    (
        "triage.yml", "intake-alert", "intake-recover", "Task intake failed",
        "if: ${{ !cancelled() && needs.intake.result == 'success' }}",
    ),
    (
        "update_pr_branches.yml", "update-alert", "update-recover", "Update PR Branches failed",
        "if: ${{ !cancelled() && needs.update.result == 'success' }}",
    ),
)
EVENT_GUARD = re.compile(r"github\.event_name\s*(==|!=)\s*'(\w+)'")
for workflow_name, alert_job, recover_job, issue_prefix, recover_if in recover_cases:
    alert_block = job_block(read_workflow(workflow_name), alert_job)
    recover_block = job_block(read_workflow(workflow_name), recover_job)
    recover_step = dict(step_blocks(recover_block)).get("Close the failure issue", "")
    recover_conditions = [
        line for line in recover_block.splitlines() if line.startswith("    if: ")
    ]
    alert_conditions = [line for line in alert_block.splitlines() if line.startswith("    if: ")]
    alert_needs = next(
        (line.split("[", 1)[1].rstrip("]") for line in alert_block.splitlines()
         if line.strip().startswith("needs: [")), "")
    needed = [name.strip() for name in alert_needs.split(",") if name.strip()]
    check(
        f"{workflow_name}: {recover_job} closes the alert issue once the run succeeds",
        len(recover_conditions) == 1
        and "!cancelled()" in recover_conditions[0]
        and "result == 'success'" in recover_conditions[0]
        and "    permissions:\n      contents: read\n      issues: write\n" in recover_block
        and f"'{issue_prefix} in:title'" in recover_step
        and f'select(.title | startswith("{issue_prefix} on "))' in recover_step
        and 'gh issue close "$EXISTING"' in recover_step
        and "gh issue create" not in recover_step
        and "GH_REPO: ${{ github.repository }}" in recover_step,
        (recover_conditions or [""])[0] or recover_block[:300],
    )
    check(
        f"...and {recover_job} waits for every job {alert_job} watches, on the same events",
        len(recover_conditions) == 1
        and len(alert_conditions) == 1
        and bool(needed)
        and f"needs: [{', '.join(needed)}]" in recover_block
        and recover_conditions[0] == "    " + recover_if
        and set(EVENT_GUARD.findall(alert_conditions[0]))
        == set(EVENT_GUARD.findall(recover_conditions[0])),
        f"alert={(alert_conditions or [''])[0][:200]} recover={(recover_conditions or [''])[0][:200]}",
    )


def trigger_block(text: str) -> str:
    """The workflow's `on:` block, from its triggers to the next top-level key, comments removed."""
    start = text.find("\non:\n")
    if start < 0:
        return ""
    rest = text[start + 4:]
    match = re.search(r"(?m)^[A-Za-z][A-Za-z0-9_-]*:\s*$", rest)
    block = rest[: match.start()] if match else rest
    return "\n".join(non_comment_lines(block))


# gatekeeper: path filters never report, so `changed` decides and the heavy job skips as a pass
gatekeeper_cases = (
    (
        "server_e2e.yml",
        "e2e",
        r"'^(Server/|\.github/workflows/server_e2e\.yml$)'",
    ),
    (
        "balance_sim.yml",
        "sweep",
        (
            r"'^(Data/json/|Skills/|Core/|Tools/simulate_runs\.tscn$|Tools/BattleSimulator\.gd$|"
            r"\.github/actions/setup-godot-project/|\.github/workflows/balance_sim\.yml$)'"
        ),
    ),
    (
        "release_client.yml",
        "build",
        (
            r"'^(Tools/export_presets\.ci\.cfg$|Tools/sanitize_export\.py$|Tools/web_smoke\.cjs$|"
            r"Tools/web_smoke/|Tools/make_release_sbom\.py$|addons/|project\.godot$|"
            r"\.github/actions/setup-godot-project/|\.github/workflows/release_client\.yml$)'"
        ),
    ),
)
gatekeeper_samples = {
    "server_e2e.yml": (
        ("Server/gateway/worker.ts", ".github/workflows/server_e2e.yml"),
        ("Docs/CODEBASE_MAP.md", "Serverless/README.md"),
    ),
    "balance_sim.yml": (
        (
            "Data/json/skills.json",
            "Skills/Cards/strike.gd",
            "Core/Card.gd",
            "Tools/simulate_runs.tscn",
            "Tools/BattleSimulator.gd",
            ".github/actions/setup-godot-project/action.yml",
            ".github/workflows/balance_sim.yml",
        ),
        (
            "Docs/CODEBASE_MAP.md",
            "Tools/simulate_runs.tscn.old",
            "Tools/BattleSimulator.gd.bak",
        ),
    ),
    "release_client.yml": (
        (
            "Tools/export_presets.ci.cfg",
            "Tools/sanitize_export.py",
            "Tools/web_smoke.cjs",
            "Tools/web_smoke/package-lock.json",
            "Tools/make_release_sbom.py",
            "addons/controller_icons/plugin.cfg",
            "project.godot",
            ".github/actions/setup-godot-project/action.yml",
            ".github/workflows/release_client.yml",
        ),
        (
            "Docs/CODEBASE_MAP.md",
            "Tools/export_presets.ci.cfg.bak",
            "Tools/web_smoke_helper.cjs",
            "Tools/web_smoke_old/package.json",
            "Tools/make_release_sbom_test.py",
        ),
    ),
}
for workflow_name, heavy_job, path_regex in gatekeeper_cases:
    gate_text = read_workflow(workflow_name)
    triggers = trigger_block(gate_text)
    pull_trigger = triggers.split("  merge_group:", 1)[0]
    changed_block = job_block(gate_text, "changed")
    heavy_block = job_block(gate_text, heavy_job)
    check(
        f"{workflow_name}: pull_request has no paths filter and merge_group is listed",
        "  pull_request:" in pull_trigger
        and "paths:" not in pull_trigger
        and "  merge_group:" in triggers,
    )
    check(
        f"{workflow_name}: the changed job always runs and fast-paths a non-pull-request event",
        "    outputs:\n      matched: ${{ steps.diff.outputs.matched }}" in changed_block
        and "git diff --no-renames --name-only \"$base\" HEAD" in changed_block
        and path_regex in changed_block
        and "grep -qE " in changed_block
        and ' <<<"$changed"' in changed_block
        and "| grep -qE" not in changed_block
        and '          if [ -z "$base" ]; then\n            echo "matched=true" >> "$GITHUB_OUTPUT"' in changed_block
        and "    if: ${{ github.event" not in changed_block,
    )
    grep_patterns = re.findall(r"grep -qE '([^']+)'", changed_block)
    filter_pattern = re.compile(grep_patterns[0]) if len(grep_patterns) == 1 else None
    must_match, must_not_match = gatekeeper_samples[workflow_name]
    check(
        f"{workflow_name}: the path filter matches every guarded path and rejects unrelated ones",
        filter_pattern is not None
        and all(filter_pattern.search(path) for path in must_match)
        and not any(filter_pattern.search(path) for path in must_not_match),
        f"patterns={grep_patterns}",
    )
    check(
        f"{workflow_name}: {heavy_job} needs the changed job and is fail-closed on a failed path check",
        re.search(r"(?m)^    needs: .*\bchanged\b", heavy_block) is not None
        and "needs.changed.result == 'failure' || needs.changed.outputs.matched == 'true'" in heavy_block
        and "needs.changed.result != 'success'" in heavy_block
        and "the changed-paths job did not succeed" in heavy_block,
    )

# weekly dependency audit: a scheduled sweep over the same three lockfiles validate scans
dependency_audit = read_workflow("dependency_audit.yml")
dependency_audit_job = job_block(dependency_audit, "audit")
dependency_audit_steps = dict(step_blocks(dependency_audit_job))
dependency_audit_triggers = trigger_block(dependency_audit)
dependency_audit_trigger_keys = {
    line.strip()[:-1] for line in dependency_audit_triggers.splitlines() if re.fullmatch(r"  [A-Za-z_]+:\s*", line)
}
check(
    "dependency_audit runs weekly on a schedule and by dispatch, with a read-only workflow token",
    dependency_audit_trigger_keys == {"schedule", "workflow_dispatch"}
    and '- cron: "50 4 * * 1"' in dependency_audit_triggers
    and "\npermissions:\n  contents: read\n" in dependency_audit
    and "    permissions:\n      contents: read\n      issues: write\n" in dependency_audit_job,
    f"triggers={sorted(dependency_audit_trigger_keys)}",
)
update_tools_triggers = trigger_block(update_tools)
update_tools_trigger_keys = {
    line.strip()[:-1] for line in update_tools_triggers.splitlines() if re.fullmatch(r"  [A-Za-z_]+:\s*", line)
}
check(
    "update_pinned_tools runs weekly on a schedule and by dispatch",
    update_tools_trigger_keys == {"schedule", "workflow_dispatch"}
    and '- cron: "0 5 * * 1"' in update_tools_triggers,
    update_tools_triggers,
)
check(
    "dependency_audit reads the osv-scanner pin out of validate_game_data.yml instead of pinning it twice",
    "validate_game_data.yml" in dependency_audit_job
    and "OSV_VERSION" in dependency_audit_job
    and "OSV_SHA256" in dependency_audit_job
    and re.search(r"(?m)^\s*OSV_VERSION=[^\s]", dependency_audit) is None
    and re.search(r"(?m)^\s*OSV_SHA256=[^\s]", dependency_audit) is None,
)
osv_install_step = dependency_audit_steps.get("Install osv-scanner (checksum-verified)", "")
check(
    "dependency_audit verifies the downloaded osv-scanner checksum before running it",
    checksum_verified_before_use(osv_install_step, "OSV_SHA")
    and 'curl -sSfL -o "${download}"' in osv_install_step
    and "https://github.com/google/osv-scanner/releases/download/v${OSV_VERSION}/osv-scanner_linux_amd64"
    in osv_install_step
    and "timeout-minutes: 3" in osv_install_step
    and "timeout-minutes: 5" in dependency_audit_steps.get("Scan the lockfiles", ""),
)
check(
    "dependency_audit scans the shared deno SBOM and both npm lockfiles and gates on the osv exit status",
    "jq -f .github/osv/deno-lock-sbom.jq" in dependency_audit_job
    and "-L reports/deno-sbom.cdx.json" in dependency_audit_job
    and "-L Server/gateway/package-lock.json -L Tools/web_smoke/package-lock.json" in dependency_audit_job
    and 'echo "status=${status}" >> "$GITHUB_OUTPUT"' in dependency_audit_job
    and "the deno.lock conversion produced no component" in dependency_audit_job,
)
audit_issue_step = dependency_audit_steps.get("Open or update the advisory issue", "")
audit_close_step = dependency_audit_steps.get(
    "Close the advisory issue when the lockfiles scan clean", ""
)
audit_issue_filter = (
    "gh issue list --state open --search 'Dependency advisory sweep in:title' --json number,title "
    "--jq '[.[] | select(.title | startswith(\"Dependency advisory sweep\"))][0].number // \"\"'"
)
check(
    "dependency_audit opens or comments on one issue and fails the run when the scan is not clean",
    "Dependency advisory sweep in:title" in audit_issue_step
    and audit_issue_filter in audit_issue_step
    and "gh issue create --title" in audit_issue_step
    and 'gh issue comment "$EXISTING"' in audit_issue_step
    and "exit 1" in audit_issue_step
    and "${GITHUB_SHA}" in audit_issue_step
    and "${{ github.sha }}" not in dependency_audit
    and "if: ${{ !cancelled() && (steps.scan.outcome != 'success'"
    " || steps.scan.outputs.status != '0') }}" in audit_issue_step
    and "steps.scan.outcome ==" not in audit_issue_step
    and "GH_REPO: ${{ github.repository }}" in audit_issue_step,
)
check(
    "dependency_audit closes the advisory issue once the lockfiles scan clean",
    "Dependency advisory sweep in:title" in audit_close_step
    and audit_issue_filter in audit_close_step
    and 'gh issue close "$EXISTING"' in audit_close_step
    and "if: ${{ !cancelled() && steps.scan.outcome == 'success' && steps.scan.outputs.status == '0' }}"
    in audit_close_step,
)
check(
    "dependency_audit pins its actions and blocks egress",
    sha_pins(dependency_audit, "actions/checkout", "step-security/harden-runner")
    and "persist-credentials: false" in dependency_audit
    and "egress-policy: block" in dependency_audit_job,
)

# ensure_main_validated: a failed run is not a pass, one retry, one deduped issue per head
ensure_main = read_workflow("ensure_main_validated.yml")
ensure_main_job = job_block(ensure_main, "ensure")
ensure_main_steps = dict(step_blocks(ensure_main_job))
ensure_check_step = ensure_main_steps.get("Check the main head commit", "")
ensure_issue_step = ensure_main_steps.get("Open or update the failure issue", "")
ensure_close_step = ensure_main_steps.get("Close the failure issue once a head passed", "")
check(
    "ensure_main_validated retries once and only a successful run counts as validated",
    "if printf '%s\\n' \"$runs\" | awk -F '\\t' 'NF && $2 == \"success\" { found=1 } "
    "END { exit !found }'; then" in ensure_check_step
    and '[ "$count" -lt 2 ]' in ensure_check_step
    and 'gh workflow run validate_game_data.yml --repo "$GITHUB_REPOSITORY" --ref main'
    in ensure_check_step
    and 'echo "verdict=failing" >> "$GITHUB_OUTPUT"' in ensure_check_step,
    ensure_check_step[-400:],
)
ensure_issue_filter = (
    "gh issue list --state open --search 'Validate Game Data failed on main in:title' "
    "--json number,title --jq '[.[] | select(.title | startswith(\"Validate Game Data failed on main \"))]"
    "[0].number // \"\"'"
)
check(
    "ensure_main_validated's failure issue body carries the per-head marker and the lookup reads it too",
    'MARKER="<!-- ensure-main-validated:${HEAD_SHA} -->"' in ensure_issue_step
    and 'BODY="${MARKER}"' in ensure_issue_step
    and ensure_issue_filter in ensure_issue_step
    and "--json body,comments" in ensure_issue_step
    and "[.body, (.comments[].body)] | map(select(contains(" in ensure_issue_step
    and 'gh issue create --title "Validate Game Data failed on main ${HEAD_SHA}" --body "$BODY"'
    in ensure_issue_step
    and 'gh issue comment "$EXISTING" --body "$BODY"' in ensure_issue_step,
    ensure_issue_step[-400:],
)
check(
    "ensure_main_validated closes the failure issue once the head passes",
    "if: steps.check.outputs.verdict == 'passed'" in ensure_close_step
    and ensure_issue_filter in ensure_close_step
    and 'gh issue close "$EXISTING"' in ensure_close_step,
)

# deploy gates: the commit carries its own check runs; a failed probe rolls the function back
deploy_server = read_workflow("deploy_server_environment.yml")
deploy_server_entry = read_workflow("deploy_server.yml")
deploy_gateway_job = job_block(gateway, "gateway")
deploy_server_steps = dict(step_blocks(job_block(deploy_server, "supabase")))
deploy_rollback = deploy_server_steps.get("Roll back the Edge Function on a failed probe", "")
check(
    "deploy_server requires the commit's validate and ingest e2e check runs before deploying",
    "checks: read" in deploy_server
    and "require_green validate" in deploy_server
    and 'require_green "Ingest end-to-end (local stack)"' in deploy_server,
)
check(
    "deploy_server rolls the Edge Function back only after a probe of the deployed function failed",
    "steps.deploy_function.outcome == 'success'" in deploy_rollback
    and "steps.probe.outcome == 'failure'" in deploy_rollback
    and "5?? | 000)" in deploy_rollback
    and "401 | 403)" not in deploy_rollback
    and 'git checkout --no-overlay "$parent" -- supabase/functions' in deploy_rollback
    and "supabase functions deploy telemetry-ingest --yes" in deploy_rollback,
)
check(
    "deploy_server's rollback re-probes the restored function and fails when it still does not answer",
    "SUPABASE_PUBLISHABLE_KEY: ${{ vars.SUPABASE_PUBLISHABLE_KEY || secrets.SUPABASE_PUBLISHABLE_KEY }}"
    in deploy_rollback
    and "TARGET_ENVIRONMENT: ${{ inputs.target_environment }}" in deploy_rollback
    and 'if [ "$code" = "405" ]; then' in deploy_rollback
    and "the rollback did not restore service" in deploy_rollback
    and "the rollback was not re-probed" in deploy_rollback
    and 'key="$(trim "${SUPABASE_PUBLISHABLE_KEY:-}")"' in deploy_rollback
    and 'key="$(trim "${SUPABASE_PUBLISHABLE_KEY:-}")"'
    in deploy_server_steps.get("Probe the deployed endpoint", ""),
)
check(
    "deploy_server's probe records the HTTP code the rollback keys on",
    "id: probe" in deploy_server
    and 'echo "http_code=${code}" >> "$GITHUB_OUTPUT"' in deploy_server
    and "PROBE_HTTP_CODE: ${{ steps.probe.outputs.http_code }}" in deploy_rollback,
)
check(
    "both deploy gates read only completed check runs, so an in-progress duplicate cannot refuse a commit",
    deploy_server.count('select(.status == "completed")') == 1
    and gateway.count('select(.status == "completed")') == 1,
)
check(
    "deploy_gateway requires the commit's validate check run before deploying",
    "checks: read" in gateway
    and "awk -F '\\t' -v n='validate'" in gateway,
)
check(
    "balance_sim still replays 200 seeds on the nightly schedule",
    "--seeds 200 --max-turns 50" in balance
    and "if: github.event_name == 'schedule'" in balance,
)
server_e2e = read_workflow("server_e2e.yml")
server_e2e_steps = dict(step_blocks(job_block(server_e2e, "e2e")))
supabase_cli_pin = re.search(
    r"SUPABASE_VERSION=([0-9.]+)\n\s+SUPABASE_SHA256=([0-9a-f]{64})\n", server_e2e
)
check(
    "server_e2e holds the one checksum-pinned Supabase CLI version and its sha256",
    supabase_cli_pin is not None,
    f"pin={supabase_cli_pin.groups() if supabase_cli_pin else None}",
)
deploy_cli_step = deploy_server_steps.get("Setup Supabase CLI", "")
check(
    "deploy_server_environment reads the Supabase CLI pin out of server_e2e instead of pinning it twice",
    "pin_file=../.github/workflows/server_e2e.yml" in deploy_cli_step
    and "grep -oE '^[[:space:]]*SUPABASE_VERSION=[^[:space:]]+$' \"$pin_file\"" in deploy_cli_step
    and "grep -oE '^[[:space:]]*SUPABASE_SHA256=[0-9a-f]{64}$' \"$pin_file\"" in deploy_cli_step
    and 'if [ -z "$SUPABASE_VERSION" ] || [ -z "$SUPABASE_SHA256" ]; then' in deploy_cli_step
    and "exit 1" in deploy_cli_step
    and re.search(r"(?m)^\s*SUPABASE_VERSION=[0-9]", deploy_server) is None
    and re.search(r"(?m)^\s*SUPABASE_SHA256=[0-9a-f]", deploy_server) is None,
    deploy_cli_step[:500],
)
supabase_cli_download = (
    "https://github.com/supabase/cli/releases/download/v${SUPABASE_VERSION}"
    "/supabase_${SUPABASE_VERSION}_linux_amd64.tar.gz"
)
supabase_cli_steps = [
    server_e2e_steps.get("Setup Supabase CLI", ""),
    deploy_server_steps.get("Setup Supabase CLI", ""),
]
check(
    "both Supabase CLI setup steps verify the release checksum before extracting it and put it on PATH",
    all(
        checksum_verified_before_use(step, "SUPABASE_SHA256")
        and supabase_cli_download in step
        and 'echo "${install_dir}" >> "$GITHUB_PATH"' in step
        for step in supabase_cli_steps
    ),
    f"steps={[len(step) for step in supabase_cli_steps]}",
)
supabase_setup_cli = [
    f"{source_name}: {line.strip()}"
    for source_name, source_text in github_yamls
    for line in non_comment_lines(source_text)
    if "supabase/setup-cli" in line
]
check(
    "no workflow or composite action uses supabase/setup-cli, whose transitive oven-sh/setup-bun the Actions allowlist refuses",
    not supabase_setup_cli,
    " | ".join(supabase_setup_cli),
)

def indented_block(text: str, header_pattern: str, indent: int) -> list[str]:
    """Lines inside the block a header line opens, until a line at `indent` or shallower."""
    lines = text.splitlines()
    header = re.compile(header_pattern)
    for index, line in enumerate(lines):
        if not header.match(line):
            continue
        block: list[str] = []
        for rest in lines[index + 1:]:
            if rest.strip() and not rest.lstrip().startswith("#"):
                if len(rest) - len(rest.lstrip()) <= indent:
                    break
            block.append(rest)
        return block
    return []


def top_level_permissions(text: str) -> list[str]:
    """Every entry of a workflow's top-level `permissions:` block, so one extra scope fails the check."""
    return [
        line.strip()
        for line in indented_block(text, r"^permissions:\s*$", 0)
        if line.strip() and not line.lstrip().startswith("#")
    ]


scorecard_concurrency = [
    line.strip() for line in indented_block(scorecard_text, r"^concurrency:\s*$", 0) if line.strip()
]
check(
    "the Scorecard workflow gives every run its own concurrency group so no pending scan is dropped",
    scorecard_concurrency == ["group: scorecard-${{ github.run_id }}", "cancel-in-progress: false"],
    scorecard_concurrency,
)
release_concurrency = [
    line.strip() for line in indented_block(release, r"^concurrency:\s*$", 0) if line.strip()
]
check(
    "release_client gives every non-PR run its own concurrency group and never cancels a release",
    release_concurrency
    == [
        "group: release-client-${{ github.event_name == 'pull_request' && github.ref || github.run_id }}",
        "cancel-in-progress: false",
    ],
    release_concurrency,
)


def declared_call_secrets(text: str) -> set[str]:
    """The secret names a reusable workflow declares under on.workflow_call.secrets."""
    trigger = indented_block(text, r"^  workflow_call:\s*$", 2)
    section = indented_block("\n".join(trigger), r"^    secrets:\s*$", 4)
    return set(re.findall(r"(?m)^      ([A-Z0-9_]+):\s*$", "\n".join(section)))


def passed_secrets(job_text: str) -> dict[str, str]:
    """`NAME -> NAME` for the secrets a calling job passes by name from `secrets.<same name>`."""
    section = indented_block(job_text, r"^    secrets:\s*$", 4)
    return dict(
        re.findall(
            r"(?m)^      ([A-Z0-9_]+):\s*\$\{\{\s*secrets\.([A-Z0-9_]+)\s*\}\}\s*$",
            "\n".join(section),
        )
    )


# staging -> production promotion: a push rehearses on staging and promotes only a passing one
promotion_cases = (
    ("deploy_server.yml", "deploy_server_environment.yml", "supabase", "deploy-server"),
    ("deploy_gateway.yml", "deploy_gateway_environment.yml", "gateway", "deploy-gateway"),
)
for entry_name, environment_name, job_name, lock_prefix in promotion_cases:
    entry = read_workflow(entry_name)
    environment_text = read_workflow(environment_name)
    staging_caller = job_block(entry, "staging")
    production_caller = job_block(entry, "production")
    declared = declared_call_secrets(environment_text)
    referenced = set(re.findall(r"secrets\.([A-Z0-9_]+)", environment_text))
    check(
        f"{entry_name}: a push promotes only a passing, configured rehearsal",
        "    uses: ./.github/workflows/" + environment_name in staging_caller
        and "    uses: ./.github/workflows/" + environment_name in production_caller
        and "      target_environment: staging" in staging_caller
        and "      target_environment: production" in production_caller
        and re.search(r"^    needs: \[staging\]\s*$", production_caller, re.M) is not None
        and "    if: ${{ github.event_name == 'push' || inputs.target_environment == 'staging' }}"
        in staging_caller
        and "    if: ${{ !cancelled() && (github.event_name == 'push' || inputs.target_environment == 'production') && (github.event_name != 'push' || (needs.staging.result == 'success' && needs.staging.outputs.configured == 'true')) }}"
        in production_caller
        and "    permissions:\n      contents: read\n      checks: read" in staging_caller
        and "    permissions:\n      contents: read\n      checks: read" in production_caller,
    )
    check(
        f"{entry_name}: each stage holds its own lock, so a rehearsal cannot evict a push run",
        re.search(r"(?m)^concurrency:", entry) is None
        and f"    concurrency:\n      group: {lock_prefix}-staging\n      cancel-in-progress: false"
        in staging_caller
        and f"    concurrency:\n      group: {lock_prefix}-production\n      cancel-in-progress: false"
        in production_caller,
    )
    check(
        f"{environment_name}: publishes whether the deploy ran, for the promotion gate",
        "    outputs:\n      configured:\n" in environment_text
        and f"        value: ${{{{ jobs.{job_name}.outputs.configured }}}}" in environment_text
        and "    outputs:\n      configured: ${{ steps.config.outputs.configured }}"
        in environment_text,
    )
    check(
        f"{entry_name}: passes each deploy secret by name, never with secrets: inherit",
        bool(declared)
        and declared == referenced
        and "    secrets: inherit" not in staging_caller
        and "    secrets: inherit" not in production_caller
        and passed_secrets(staging_caller) == {name: name for name in declared}
        and passed_secrets(production_caller) == {name: name for name in declared},
        f"declared={sorted(declared)} referenced={sorted(referenced)}",
    )
    check(
        f"{entry_name}: the path filter covers the entry and the reusable workflow it calls",
        f'      - ".github/workflows/{entry_name}"' in entry
        and f'      - ".github/workflows/{environment_name}"' in entry,
    )
    triggers = trigger_block(environment_text)
    check(
        f"{environment_name}: is workflow_call only and binds the environment the caller names",
        "workflow_call:" in triggers
        and "push:" not in triggers
        and "workflow_dispatch:" not in triggers
        and "      target_environment:" in triggers
        and "        required: true" in triggers
        and "        type: string" in triggers
        and "    environment: ${{ inputs.target_environment }}" in environment_text
        and "inputs.target_environment || 'production'" not in environment_text
        and f"  {job_name}:" in environment_text,
    )

check(
    "a staging rehearsal is strict: an unproven probe or a production-default Worker fails it",
    "Guard the staging target" in deploy_server
    and "::error::no publishable key for the staging deployment" in deploy_server
    and "::error::the staging Worker name is the production default" in gateway
    and "::error::no probe endpoint/key for the staging deployment" in gateway
    and "::error::no probe key for the staging deployment" in gateway,
)
check(
    "a failed probe rolls the deployed function or Worker back on every environment",
    "        if: ${{ failure() && steps.config.outputs.configured == 'true' && steps.deploy_function.outcome == 'success' && steps.probe.outcome == 'failure' }}"
    in deploy_rollback
    and "        if: ${{ failure() && steps.config.outputs.configured == 'true' && steps.deploy.outcome == 'success' }}"
    in rollback,
)


def step_run_script(job_text: str, step_name: str) -> str:
    """The dedented `run: |` script of one named step, as YAML hands it to the shell."""
    for name, block in step_blocks(job_text):
        if name != step_name:
            continue
        lines = block.splitlines()
        start = next((i for i, line in enumerate(lines) if re.match(r"^\s+run: \|\s*$", line)), -1)
        if start < 0:
            return ""
        key_indent = len(lines[start]) - len(lines[start].lstrip())
        body: list[str] = []
        for line in lines[start + 1:]:
            if line.strip() == "":
                body.append("")
                continue
            if len(line) - len(line.lstrip()) <= key_indent:
                break
            body.append(line)
        filled = [line for line in body if line.strip()]
        if not filled:
            return ""
        strip = min(len(line) - len(line.lstrip()) for line in filled)
        return "\n".join(line[strip:] if line.strip() else "" for line in body) + "\n"
    return ""


def find_bash() -> str:
    """A POSIX shell to execute a workflow `run:` script with, or "" when the host has none."""
    found = shutil.which("bash")
    if found:
        return found
    for candidate in (
        r"C:\Program Files\Git\bin\bash.exe",
        r"C:\Program Files\Git\usr\bin\bash.exe",
        "/bin/bash",
    ):
        if Path(candidate).is_file():
            return candidate
    return ""


def run_workflow_script(
    script: str, prelude: str, env_extra: dict[str, str], cwd: Path | None = None
) -> tuple[int, str]:
    """Run a workflow `run:` script under bash with stub shell functions; (exit code, call log)."""
    work = Path(tempfile.mkdtemp(prefix="wf-contract-"))
    log = work / "calls.log"
    log.write_text("", encoding="utf-8", newline="\n")
    step = work / "step.sh"
    step.write_text(prelude + "\n" + script, encoding="utf-8", newline="\n")
    env = dict(os.environ)
    env["GITHUB_REPOSITORY"] = "owner/repo"
    env["GITHUB_SHA"] = "abc123"
    env["GITHUB_OUTPUT"] = str(work / "github-output.txt")
    env["CALL_LOG"] = str(log)
    env.update(env_extra)
    proc = subprocess.run(
        [bash_exec, str(step)], check=False, capture_output=True, text=True, env=env, cwd=cwd
    )
    return proc.returncode, log.read_text(encoding="utf-8") + proc.stdout


def gh_check_stub(rows: list[tuple[str, str]]) -> str:
    """A `gh` shell function printing check runs as the gate's `--jq` would."""
    body = "".join(f"{name}\\t{conclusion}\\n" for name, conclusion in rows)
    return f"gh() {{\n  printf '{body}'\n}}\n"


triage_alert = job_block(read_workflow("triage.yml"), "intake-alert")
triage_alert_issue = dict(step_blocks(triage_alert)).get("Open or update the failure issue", "")
check(
    "triage.yml reports a failed intake on one tracking issue",
    "    needs: [intake]" in triage_alert
    and "if: ${{ always() && (needs.intake.result == 'failure' || needs.intake.result == 'cancelled') }}"
    in triage_alert
    and "    permissions:\n      contents: read\n      issues: write\n" in triage_alert
    and "Task intake failed in:title" in triage_alert_issue
    and 'gh issue create --title "Task intake failed on ${GITHUB_SHA}"' in triage_alert_issue
    and 'gh issue comment "$EXISTING" --body "$BODY"' in triage_alert_issue,
    triage_alert[:400],
)

windows_nightly = read_workflow("windows_nightly.yml")
windows_suites = job_block(windows_nightly, "suites")
windows_suites_code = "\n".join(non_comment_lines(windows_suites))
windows_alert = job_block(windows_nightly, "nightly-alert")
windows_alert_issue = dict(step_blocks(windows_alert)).get("Open or update the failure issue", "")
check(
    "windows_nightly runs GDTest and the tooling suites on windows-latest through run_godot.ps1",
    "    runs-on: windows-latest" in windows_suites_code
    and "pwsh -File Tools/run_godot.ps1 --headless --path . --script res://Tools/check_scripts.gd"
    in windows_suites_code
    and "pwsh -File Tools/run_godot.ps1 --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://GDTest -c --ignoreHeadlessMode"
    in windows_suites_code
    and "python $suite" in windows_suites_code
    and 'if ($LASTEXITCODE -ne 0) { throw "suite failed: $suite' in windows_suites_code,
    windows_suites_code[:400],
)
windows_triggers = trigger_block(windows_nightly)
windows_trigger_keys = {
    line.strip()[:-1] for line in windows_triggers.splitlines() if re.fullmatch(r"  [A-Za-z_]+:\s*", line)
}
check(
    "windows_nightly runs nightly on a schedule and by dispatch, with a read-only workflow token",
    windows_trigger_keys == {"schedule", "workflow_dispatch"}
    and '- cron: "20 3 * * *"' in windows_triggers
    and top_level_permissions(windows_nightly) == ["contents: read"],
    windows_triggers,
)
validate_suite_names = set(
    re.findall(
        r"Tools/[A-Za-z0-9_]+_test\.py",
        "\n".join(non_comment_lines(dict(step_blocks(validate_static))["Python tooling tests"])),
    )
)
windows_suite_names = set(
    re.findall(r"Tools/[A-Za-z0-9_]+_test\.py", windows_suites_code)
)
check(
    "windows_nightly runs the exact Python tooling suite list validate runs",
    bool(validate_suite_names) and validate_suite_names == windows_suite_names,
    f"only_in_validate={sorted(validate_suite_names - windows_suite_names)} "
    f"only_in_windows={sorted(windows_suite_names - validate_suite_names)}",
)
check(
    "windows_nightly reports a failed scheduled run on one tracking issue",
    "    needs: [version, suites]" in windows_alert
    and "if: ${{ always() && github.event_name == 'schedule' && (needs.version.result != 'success' || needs.suites.result == 'failure' || needs.suites.result == 'cancelled') }}"
    in windows_alert
    and "    permissions:\n      contents: read\n      issues: write\n" in windows_alert
    and "Windows nightly CI failed in:title" in windows_alert_issue
    and 'gh issue create --title "Windows nightly CI failed on ${GITHUB_SHA}"' in windows_alert_issue
    and 'gh issue comment "$EXISTING" --body "$BODY"' in windows_alert_issue,
    windows_alert[:400],
)

bash_exec = find_bash()
if bash_exec:
    aggregator = step_run_script(
        job_block(validate, "project"), "Require every suite job to have passed"
    )
    aggregator_ok = run_workflow_script(
        aggregator, "", {"HEADLESS_RESULT": "success", "UI_RESULT": "success"}
    )[0]
    aggregator_bad = {
        (head, ui): run_workflow_script(
            aggregator, "", {"HEADLESS_RESULT": head, "UI_RESULT": ui}
        )[0]
        for head, ui in (
            ("failure", "success"),
            ("success", "failure"),
            ("skipped", "success"),
            ("success", "skipped"),
            ("failure", "failure"),
        )
    }
    check(
        "the Scripts and tests aggregator exits 0 only when both suite jobs succeeded",
        aggregator_ok == 0 and all(code != 0 for code in aggregator_bad.values()),
        f"ok={aggregator_ok} bad={aggregator_bad}",
    )
    server_gate = step_run_script(job_block(deploy_server, "supabase"), "Require the commit's required checks")
    gateway_gate = step_run_script(deploy_gateway_job, "Require the commit's required checks")
    rollback_script = step_run_script(
        job_block(deploy_server, "supabase"), "Roll back the Edge Function on a failed probe"
    )
    check(
        "deploy_server's commit-check gate exits 0 on passing or skipped runs and refuses the rest",
        run_workflow_script(
            server_gate,
            gh_check_stub([("validate", "success"), ("Ingest end-to-end (local stack)", "success")]),
            {},
        )[0]
        == 0
        and run_workflow_script(
            server_gate,
            gh_check_stub([("validate", "success"), ("Ingest end-to-end (local stack)", "skipped")]),
            {},
        )[0]
        == 0
        and run_workflow_script(
            server_gate,
            gh_check_stub([("validate", "success"), ("Ingest end-to-end (local stack)", "failure")]),
            {},
        )[0]
        != 0
        and run_workflow_script(server_gate, gh_check_stub([("validate", "success")]), {})[0] != 0
        and run_workflow_script(
            server_gate,
            gh_check_stub([("validate", "failure"), ("Ingest end-to-end (local stack)", "success")]),
            {},
        )[0]
        != 0,
    )
    check(
        "deploy_gateway's commit-check gate exits 0 only on a passing validate run",
        run_workflow_script(gateway_gate, gh_check_stub([("validate", "success")]), {})[0] == 0
        and run_workflow_script(gateway_gate, gh_check_stub([("Scripts and tests", "success")]), {})[0] != 0
        and run_workflow_script(gateway_gate, gh_check_stub([("validate", "failure")]), {})[0] != 0,
    )
    rollback_stubs = (
        'gh() {\n  printf "parentsha\\n"\n}\n'
        'git() {\n  printf "git %s\\n" "$*" >> "$CALL_LOG"\n}\n'
        'supabase() {\n  printf "supabase %s\\n" "$*" >> "$CALL_LOG"\n}\n'
    )
    left_in_place = {
        code: run_workflow_script(rollback_script, rollback_stubs, {"PROBE_HTTP_CODE": code})
        for code in ("401", "403", "429", "200", "")
    }
    rolled_back = {
        code: run_workflow_script(rollback_script, rollback_stubs, {"PROBE_HTTP_CODE": code})
        for code in ("500", "503", "000")
    }
    check(
        "deploy_server's rollback script rolls back only on a 5xx or no answer",
        all(rc == 0 and "supabase functions deploy" not in log for rc, log in left_in_place.values())
        and all(
            rc == 0
            and "supabase functions deploy telemetry-ingest --yes" in log
            and "git checkout --no-overlay" in log
            for rc, log in rolled_back.values()
        ),
        f"left={left_in_place} rolled={rolled_back}",
    )
    rollback_probe_stubs = rollback_stubs + (
        'curl() {\n  printf "%s" "${STUB_HTTP_CODE:-405}"\n  return 0\n}\n'
        "sleep() {\n  :\n}\n"
    )
    rollback_probe_env = {
        "PROBE_HTTP_CODE": "500",
        "SUPABASE_PROJECT_REF": "a" * 20,
        "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_x",
        "TARGET_ENVIRONMENT": "staging",
    }
    rollback_restored = run_workflow_script(
        rollback_script, rollback_probe_stubs, {**rollback_probe_env, "STUB_HTTP_CODE": "405"}
    )
    rollback_broken = run_workflow_script(
        rollback_script, rollback_probe_stubs, {**rollback_probe_env, "STUB_HTTP_CODE": "503"}
    )
    rollback_nokey = run_workflow_script(
        rollback_script,
        rollback_probe_stubs,
        {"PROBE_HTTP_CODE": "500", "SUPABASE_PROJECT_REF": "a" * 20, "TARGET_ENVIRONMENT": "staging"},
    )
    check(
        "deploy_server's rollback re-probes the restored function and fails when it still does not answer",
        rollback_restored[0] == 0
        and "restored telemetry-ingest is live again" in rollback_restored[1]
        and rollback_broken[0] != 0
        and "the rollback did not restore service" in rollback_broken[1]
        and rollback_nokey[0] == 0
        and "the rollback was not re-probed" in rollback_nokey[1],
        f"restored={rollback_restored} broken={rollback_broken} nokey={rollback_nokey}",
    )
    rollback_curl_recording_stubs = rollback_stubs + (
        "curl() {\n"
        '  for a in "$@"; do printf "curl-arg=[%s]\\n" "$a" >> "$CALL_LOG"; done\n'
        '  printf "%s" "${STUB_HTTP_CODE:-405}"\n'
        "  return 0\n"
        "}\n"
        "sleep() {\n  :\n}\n"
    )
    rollback_padded = run_workflow_script(
        rollback_script,
        rollback_curl_recording_stubs,
        {
            **rollback_probe_env,
            "SUPABASE_PUBLISHABLE_KEY": " sb_publishable_x\n",
            "STUB_HTTP_CODE": "405",
        },
    )
    check(
        "deploy_server's rollback re-probe trims a padded publishable key before curl sees it",
        rollback_padded[0] == 0
        and "curl-arg=[apikey: sb_publishable_x]" in rollback_padded[1]
        and "curl-arg=[Authorization: Bearer sb_publishable_x]" in rollback_padded[1]
        and "curl-arg=[https://aaaaaaaaaaaaaaaaaaaa.supabase.co/functions/v1/telemetry-ingest]"
        in rollback_padded[1]
        and "curl-arg=[-X]" not in rollback_padded[1]
        and "curl-arg=[--data]" not in rollback_padded[1],
        rollback_padded[1][-300:],
    )
    gateway_rollback_script = step_run_script(deploy_gateway_job, "Roll back a failed production deploy")
    gateway_rollback_stubs = (
        'npx() {\n  printf "npx %s\\n" "$*" >> "$CALL_LOG"\n}\n'
        "curl() {\n"
        '  for a in "$@"; do printf "curl-arg=[%s]\\n" "$a" >> "$CALL_LOG"; done\n'
        '  printf "%s" "${STUB_HTTP_CODE:-200}"\n'
        "  return 0\n"
        "}\n"
        "sleep() {\n  :\n}\n"
    )
    gateway_rollback_env = {
        "TARGET_ENVIRONMENT": "staging",
        "GATEWAY_PROBE_URL": "https://elsewhere.example/telemetry-ingest",
        "GATEWAY_PROBE_KEY": "sb_publishable_x",
    }
    gateway_restored = run_workflow_script(
        gateway_rollback_script,
        gateway_rollback_stubs,
        {**gateway_rollback_env, "STUB_HTTP_CODE": "200"},
    )
    gateway_broken = run_workflow_script(
        gateway_rollback_script,
        gateway_rollback_stubs,
        {**gateway_rollback_env, "STUB_HTTP_CODE": "503"},
    )
    gateway_unprobeable = run_workflow_script(
        gateway_rollback_script,
        gateway_rollback_stubs,
        {"TARGET_ENVIRONMENT": "staging", "GATEWAY_PROBE_URL": "", "GATEWAY_PROBE_KEY": ""},
    )
    check(
        "the gateway rollback re-probes the Worker with the deploy probe's own request and fails when it does not answer",
        gateway_restored[0] == 0
        and "wrangler rollback --message" in gateway_restored[1]
        and "previous version is live" in gateway_restored[1]
        and "curl-arg=[-X]" in gateway_restored[1]
        and "curl-arg=[POST]" in gateway_restored[1]
        and "curl-arg=[--data]" in gateway_restored[1]
        and "curl-arg=[{}]" in gateway_restored[1]
        and "curl-arg=[apikey: sb_publishable_x]" in gateway_restored[1]
        and "curl-arg=[https://elsewhere.example/telemetry-ingest]" in gateway_restored[1]
        and gateway_broken[0] != 0
        and "the rollback did not restore service" in gateway_broken[1]
        and gateway_unprobeable[0] == 0
        and "no probe endpoint/key" in gateway_unprobeable[1],
        f"restored={gateway_restored} broken={gateway_broken} unprobeable={gateway_unprobeable}",
    )
    verify_script = step_run_script(publish, "Verify the archives (SHA256SUMS and build provenance)")
    verify_prelude = (
        'sha256sum() {\n  printf "sha256sum %s\\n" "$*" >> "$CALL_LOG"\n  return 0\n}\n'
        'gh() {\n  printf "gh %s\\n" "$*" >> "$CALL_LOG"\n  return 0\n}\n'
    )
    release_empty = Path(tempfile.mkdtemp(prefix="wf-contract-release-"))
    (release_empty / "dist").mkdir()
    (release_empty / "dist" / "SHA256SUMS.txt").write_text("", encoding="utf-8")
    verify_no_archive = run_workflow_script(verify_script, verify_prelude, {}, cwd=release_empty)
    release_filled = Path(tempfile.mkdtemp(prefix="wf-contract-release-"))
    (release_filled / "dist").mkdir()
    (release_filled / "dist" / "SHA256SUMS.txt").write_text("", encoding="utf-8")
    (release_filled / "dist" / "HololiveTheProphecy-web.zip").write_text("", encoding="utf-8")
    verify_one_archive = run_workflow_script(verify_script, verify_prelude, {}, cwd=release_filled)
    verify_sha_fail = run_workflow_script(
        verify_script,
        'sha256sum() {\n  printf "sha256sum %s\\n" "$*" >> "$CALL_LOG"\n  return 1\n}\n'
        'gh() {\n  printf "gh %s\\n" "$*" >> "$CALL_LOG"\n  return 0\n}\n',
        {},
        cwd=release_filled,
    )
    verify_attest_fail = run_workflow_script(
        verify_script,
        'sha256sum() {\n  printf "sha256sum %s\\n" "$*" >> "$CALL_LOG"\n  return 0\n}\n'
        'gh() {\n  printf "gh %s\\n" "$*" >> "$CALL_LOG"\n  return 1\n}\n',
        {},
        cwd=release_filled,
    )
    check(
        "publish's archive verification fails on an empty artifact set, a bad checksum or an unattested archive",
        verify_no_archive[0] != 0
        and "no HololiveTheProphecy-*.zip archive in dist" in verify_no_archive[1]
        and verify_one_archive[0] == 0
        and "gh attestation verify dist/HololiveTheProphecy-web.zip --repo owner/repo"
        in verify_one_archive[1]
        and verify_sha_fail[0] != 0
        and verify_attest_fail[0] != 0,
        f"empty={verify_no_archive} filled={verify_one_archive}"
        f" shafail={verify_sha_fail[0]} attestfail={verify_attest_fail[0]}",
    )
    guard_script = step_run_script(job_block(deploy_server, "supabase"), "Guard the staging target")
    pooler_url = (
        "postgresql://postgres.{ref}:pw@aws-1-us-west-2.pooler.supabase.com:5432/postgres"
    )
    guard_match = run_workflow_script(
        guard_script,
        "",
        {
            "SUPABASE_DB_URL": pooler_url.format(ref="a" * 20),
            "SUPABASE_PROJECT_REF": "a" * 20,
        },
    )
    guard_mismatch = run_workflow_script(
        guard_script,
        "",
        {
            "SUPABASE_DB_URL": pooler_url.format(ref="b" * 20),
            "SUPABASE_PROJECT_REF": "a" * 20,
        },
    )
    check(
        "deploy_server's staging guard refuses a database URL that names another project",
        guard_match[0] == 0 and guard_mismatch[0] != 0,
        f"match={guard_match} mismatch={guard_mismatch}",
    )
    guard_empty = run_workflow_script(
        guard_script,
        "",
        {"SUPABASE_DB_URL": "", "SUPABASE_PROJECT_REF": "a" * 20},
    )
    guard_unparsed = run_workflow_script(
        guard_script,
        "",
        {
            "SUPABASE_DB_URL": "postgresql://postgres:pw@db.example.com:5432/postgres",
            "SUPABASE_PROJECT_REF": "a" * 20,
        },
    )
    check(
        "deploy_server's staging guard refuses a missing or unreadable database URL",
        guard_empty[0] != 0 and guard_unparsed[0] != 0,
        f"empty={guard_empty} unparsed={guard_unparsed}",
    )
    server_job = job_block(deploy_server, "supabase")
    server_probe = step_run_script(server_job, "Probe the deployed endpoint")
    server_probe_nokey = run_workflow_script(
        server_probe,
        "",
        {
            "TARGET_ENVIRONMENT": "staging",
            "SUPABASE_PUBLISHABLE_KEY": "",
            "SUPABASE_PROJECT_REF": "a" * 20,
        },
    )
    check(
        "a staging deploy without a publishable key fails the probe instead of promoting",
        server_probe_nokey[0] != 0
        and "no publishable key for the staging deployment" in server_probe_nokey[1],
        server_probe_nokey[1][-400:],
    )
    curl_stub = (
        'curl() {\n  printf "%s" "${STUB_HTTP_CODE}"\n  return 0\n}\n'
        "sleep() {\n  :\n}\n"
    )
    gateway_probe = step_run_script(deploy_gateway_job, "Probe the deployed gateway")
    gateway_direct = step_run_script(deploy_gateway_job, "Assert a direct hit is refused")
    gateway_validate = step_run_script(deploy_gateway_job, "Validate the rendered values")
    gateway_config = step_run_script(deploy_gateway_job, "Check configuration")
    probe_no_url = run_workflow_script(
        gateway_probe,
        curl_stub,
        {
            "TARGET_ENVIRONMENT": "staging",
            "GATEWAY_PROBE_URL": "",
            "GATEWAY_PROBE_KEY": "sb_publishable_x",
            "STUB_HTTP_CODE": "200",
        },
    )
    probe_no_key = run_workflow_script(
        gateway_probe,
        curl_stub,
        {
            "TARGET_ENVIRONMENT": "staging",
            "GATEWAY_PROBE_URL": "https://elsewhere.example/telemetry-ingest",
            "GATEWAY_PROBE_KEY": "",
            "STUB_HTTP_CODE": "200",
        },
    )
    direct_no_key = run_workflow_script(
        gateway_direct,
        curl_stub,
        {
            "TARGET_ENVIRONMENT": "staging",
            "SUPABASE_INGEST_URL": "https://aaa.supabase.co/functions/v1/telemetry-ingest",
            "GATEWAY_PROBE_KEY": "",
            "SUPABASE_PROJECT_REF": "a" * 20,
            "STUB_HTTP_CODE": "200",
        },
    )
    worker_default = run_workflow_script(
        gateway_validate, "", {"TARGET_ENVIRONMENT": "staging", "GATEWAY_NAME": ""}
    )
    worker_padded = run_workflow_script(
        gateway_validate,
        "",
        {"TARGET_ENVIRONMENT": "staging", "GATEWAY_NAME": " telemetry-ingest-gateway "},
    )
    worker_staging = run_workflow_script(
        gateway_validate,
        "",
        {"TARGET_ENVIRONMENT": "staging", "GATEWAY_NAME": "telemetry-ingest-gateway-staging"},
    )
    production_probe = run_workflow_script(
        gateway_probe,
        curl_stub,
        {
            "TARGET_ENVIRONMENT": "staging",
            "GATEWAY_PROBE_URL": project_godot_telemetry("endpoint") + "/",
            "GATEWAY_PROBE_KEY": "sb_publishable_x",
            "STUB_HTTP_CODE": "200",
        },
    )
    check(
        "a staging gateway deploy without its probe pair or a non-default Worker name fails",
        probe_no_url[0] != 0
        and "no probe endpoint/key for the staging deployment" in probe_no_url[1]
        and probe_no_key[0] != 0
        and "no probe endpoint/key for the staging deployment" in probe_no_key[1]
        and direct_no_key[0] != 0
        and "no probe key for the staging deployment" in direct_no_key[1]
        and worker_default[0] != 0
        and "staging Worker name is the production default" in worker_default[1]
        and worker_padded[0] != 0
        and worker_staging[0] == 0,
    )
    check(
        "a staging probe pointed at the production endpoint fails instead of probing live",
        bool(project_godot_telemetry("endpoint"))
        and production_probe[0] != 0
        and "is the production endpoint" in production_probe[1],
        production_probe[1][-300:],
    )
    curl_recording_stub = (
        "curl() {\n"
        '  for a in "$@"; do printf "curl-arg=[%s]\\n" "$a" >> "$CALL_LOG"; done\n'
        '  printf "%s" "${STUB_HTTP_CODE}"\n'
        "  return 0\n"
        "}\n"
        "sleep() {\n  :\n}\n"
    )
    probe_padded = run_workflow_script(
        gateway_probe,
        curl_recording_stub,
        {
            "TARGET_ENVIRONMENT": "staging",
            "GATEWAY_PROBE_URL": "\n https://elsewhere.example/telemetry-ingest\n",
            "GATEWAY_PROBE_KEY": " sb_publishable_x\n",
            "STUB_HTTP_CODE": "200",
        },
    )
    check(
        "a probe URL or key carrying a newline or a pad is trimmed before curl sees it",
        probe_padded[0] == 0
        and "curl-arg=[https://elsewhere.example/telemetry-ingest]" in probe_padded[1]
        and "curl-arg=[apikey: sb_publishable_x]" in probe_padded[1]
        and "curl-arg=[Authorization: Bearer sb_publishable_x]" in probe_padded[1],
        probe_padded[1][-300:],
    )
    gateway_config_push = run_workflow_script(
        gateway_config,
        "",
        {
            "GITHUB_EVENT_NAME": "push",
            "TARGET_ENVIRONMENT": "staging",
            "CLOUDFLARE_API_TOKEN": "",
            "CLOUDFLARE_ACCOUNT_ID": "",
            "SUPABASE_PROJECT_REF": "",
        },
    )
    gateway_config_dispatch = run_workflow_script(
        gateway_config,
        "",
        {
            "GITHUB_EVENT_NAME": "workflow_dispatch",
            "TARGET_ENVIRONMENT": "staging",
            "CLOUDFLARE_API_TOKEN": "",
            "CLOUDFLARE_ACCOUNT_ID": "",
            "SUPABASE_PROJECT_REF": "",
        },
    )
    check(
        "an unconfigured staging gateway fails a push and skips a dispatch",
        gateway_config_push[0] != 0
        and "staging environment is not configured" in gateway_config_push[1]
        and gateway_config_dispatch[0] == 0,
    )
    probe_staging = run_workflow_script(
        gateway_probe,
        curl_stub,
        {
            "TARGET_ENVIRONMENT": "staging",
            "GATEWAY_PROBE_URL": "https://elsewhere.example/telemetry-ingest",
            "GATEWAY_PROBE_KEY": "sb_publishable_x",
            "STUB_HTTP_CODE": "503",
        },
    )
    direct_staging = {
        code: run_workflow_script(
            gateway_direct,
            curl_stub,
            {
                "TARGET_ENVIRONMENT": "staging",
                "SUPABASE_INGEST_URL": "https://aaa.supabase.co/functions/v1/telemetry-ingest",
                "GATEWAY_PROBE_KEY": "sb_publishable_x",
                "SUPABASE_PROJECT_REF": "a" * 20,
                "STUB_HTTP_CODE": code,
            },
        )
        for code in ("000", "429", "503")
    }
    check(
        "a staging gateway probe or direct-hit that cannot complete fails instead of warning",
        probe_staging[0] != 0
        and "answered HTTP 503" in probe_staging[1]
        and all(
            rc != 0 and "could not run on staging" in log
            for rc, log in direct_staging.values()
        ),
        f"probe={probe_staging} direct={ {c: r for c, r in direct_staging.items()} }",
    )
    config_staging = step_run_script(server_job, "Check configuration")
    config_push = run_workflow_script(
        config_staging,
        "",
        {
            "GITHUB_EVENT_NAME": "push",
            "TARGET_ENVIRONMENT": "staging",
            "SUPABASE_PROJECT_REF": "",
            "SUPABASE_ACCESS_TOKEN": "",
            "SUPABASE_DB_PASSWORD": "",
            "SUPABASE_DB_URL": "",
        },
    )
    config_dispatch = run_workflow_script(
        config_staging,
        "",
        {
            "GITHUB_EVENT_NAME": "workflow_dispatch",
            "TARGET_ENVIRONMENT": "staging",
            "SUPABASE_PROJECT_REF": "",
            "SUPABASE_ACCESS_TOKEN": "",
            "SUPABASE_DB_PASSWORD": "",
            "SUPABASE_DB_URL": "",
        },
    )
    check(
        "an unconfigured staging environment fails a push instead of a green silent skip",
        config_push[0] != 0
        and "staging environment is not configured" in config_push[1]
        and config_dispatch[0] == 0,
        f"push={config_push} dispatch={config_dispatch}",
    )
    fresh_review_script = step_run_script(review, "Fresh review (second model)")
    fresh_review_stubs = (
        'git() {\n  echo "git $*" >> "$CALL_LOG"\n  return 0\n}\n'
        'python3() {\n  echo "python3 $*" >> "$CALL_LOG"\n  return "${STUB_PY_EXIT:-0}"\n}\n'
    )
    fresh_review_env = {
        "GITHUB_EVENT_NAME": "pull_request",
        "PR_DRAFT": "false",
        "VALIDATE_RESULT": "success",
        "FRESH_REVIEW_API_KEY": "test-key",
        "PR_BASE": "abc123",
        "GITHUB_EVENT_PATH": str(ROOT / "event.json"),
    }
    fresh_review_work = Path(tempfile.mkdtemp(prefix="wf-contract-fresh-"))
    fresh_review_human = run_workflow_script(
        fresh_review_script,
        fresh_review_stubs,
        {**fresh_review_env, "PR_AUTHOR": "octocat", "STUB_PY_EXIT": "1"},
        cwd=fresh_review_work,
    )
    fresh_review_bot = run_workflow_script(
        fresh_review_script,
        fresh_review_stubs,
        {**fresh_review_env, "PR_AUTHOR": "dependabot[bot]"},
        cwd=fresh_review_work,
    )
    check(
        "a human pull request still reaches fresh_review.py --fail-closed and passes its exit code through",
        "python3 Tools/fresh_review.py --review review.md" in fresh_review_human[1]
        and "--fail-closed" in fresh_review_human[1]
        and fresh_review_human[0] == 1,
        fresh_review_human[1][-300:],
    )
    check(
        "a Dependabot-authored pull request is skipped before the model runs",
        fresh_review_bot[0] == 0
        and "--skip-reason" in fresh_review_bot[1]
        and "--review review.md" not in fresh_review_bot[1],
        fresh_review_bot[1][-300:],
    )
    ensure_issue_script = step_run_script(ensure_main_job, "Open or update the failure issue")
    ensure_issue_stubs = (
        "gh() {\n"
        '  printf "gh %s\\n" "$*" >> "$CALL_LOG"\n'
        '  case "$1 $2" in\n'
        '    "issue list") printf "%s\\n" "${STUB_EXISTING:-}" ;;\n'
        '    "issue view") printf "%s\\n" "${STUB_SEEN:-0}" ;;\n'
        "  esac\n"
        "  return 0\n"
        "}\n"
    )
    ensure_issue_env = {
        "HEAD_SHA": "abc123",
        "RUN_COUNT": "2",
        "GITHUB_SERVER_URL": "https://github.example",
        "GITHUB_RUN_ID": "99",
    }
    ensure_seen = run_workflow_script(
        ensure_issue_script,
        ensure_issue_stubs,
        {**ensure_issue_env, "STUB_EXISTING": "42", "STUB_SEEN": "1"},
    )
    ensure_comment = run_workflow_script(
        ensure_issue_script,
        ensure_issue_stubs,
        {**ensure_issue_env, "STUB_EXISTING": "42", "STUB_SEEN": "0"},
    )
    ensure_create = run_workflow_script(
        ensure_issue_script, ensure_issue_stubs, {**ensure_issue_env, "STUB_EXISTING": ""}
    )
    check(
        "ensure_main_validated's issue step comments once per head and creates the issue carrying the marker",
        ensure_seen[0] == 0
        and "already recorded on issue #42" in ensure_seen[1]
        and "gh issue comment" not in ensure_seen[1]
        and ensure_comment[0] == 0
        and "gh issue comment 42 --body" in ensure_comment[1]
        and "<!-- ensure-main-validated:abc123 -->" in ensure_comment[1]
        and ensure_create[0] == 0
        and "gh issue create --title Validate Game Data failed on main abc123" in ensure_create[1]
        and "<!-- ensure-main-validated:abc123 -->" in ensure_create[1],
        f"seen={ensure_seen} comment={ensure_comment} create={ensure_create}",
    )

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
