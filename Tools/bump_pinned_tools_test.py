#!/usr/bin/env python3
"""Regression suite for Tools/bump_pinned_tools.py - the weekly checksum-pin bump.

    python Tools/bump_pinned_tools_test.py

Why this exists: the script is what keeps gitleaks, actionlint, zizmor, ruff and osv-scanner
from silently ageing out, and it rewrites files CI then trusts by checksum. Every way it can be
wrong is pinned here offline (the suite never opens a socket): a release inside the cooldown, a
version that is not newer, a tag with no matching asset, a fetch failure, and a pin whose two
lines cannot be found exactly once - the rewrite must refuse rather than half-apply.
"""

from __future__ import annotations

import datetime as dt
import hashlib
import pathlib
import shutil
import tempfile
import urllib.error

import bump_pinned_tools as bump

WORK = pathlib.Path(tempfile.mkdtemp(prefix="bump-pinned-tools-test-"))
results: list[tuple[str, bool, str]] = []
NOW = dt.datetime(2026, 11, 15, 0, 0, tzinfo=dt.timezone.utc)


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def release(tag: str, published: str, asset_name: str, url: str = "https://example.test/a") -> dict:
    return {
        "tag_name": tag,
        "published_at": published,
        "assets": [{"name": asset_name, "browser_download_url": url}],
    }


def workflow_text(entries: dict[str, tuple[str, str]]) -> str:
    lines = ["jobs:", "  validate-static:", "    steps:", "      - run: |", "          set -euo pipefail"]
    for prefix, (version, sha) in entries.items():
        lines.append(f"          {prefix}_VERSION={version}")
        lines.append(f"          {prefix}_SHA256={sha}")
    return "\n".join(lines) + "\n"


SHA_A = "a" * 64
SHA_B = "b" * 64
ALPHA = bump.Pin("alpha", "acme/alpha", "ALPHA", "alpha-{version}.tar.gz")
BETA = bump.Pin("beta", "acme/beta", "BETA", "beta-{version}.tar.gz")


check("parse_version reads a v-prefixed tag", bump.parse_version("v1.34.0") == (1, 34, 0))
check("parse_version reads a bare tag", bump.parse_version("0.17.6") == (0, 17, 6))
check("parse_version refuses a non-version tag", bump.parse_version("nightly") is None)
check("parse_version refuses an empty string", bump.parse_version("") is None)

check(
    "parse_timestamp reads a Z timestamp as UTC",
    bump.parse_timestamp("2026-11-01T10:00:00Z") == dt.datetime(2026, 11, 1, 10, 0, tzinfo=dt.timezone.utc),
)
check("parse_timestamp refuses a naive timestamp", bump.parse_timestamp("2026-11-01T10:00:00") is None)
check("parse_timestamp refuses garbage", bump.parse_timestamp("yesterday") is None)

asset_release = release("v1.1.0", "2026-11-01T00:00:00Z", "alpha-1.1.0.tar.gz")
check(
    "pick_asset returns the exact download target",
    (bump.pick_asset(asset_release, "alpha-{version}.tar.gz", "1.1.0") or {}).get("name")
    == "alpha-1.1.0.tar.gz",
)
check(
    "pick_asset refuses a differently named asset",
    bump.pick_asset(asset_release, "alpha-{version}.tar.gz", "1.2.0") is None,
)

payload = b"alpha-linux-binary"
expected_sha = hashlib.sha256(payload).hexdigest()
version, sha, note = bump.decide(
    "1.0.0", asset_release, "alpha-{version}.tar.gz", NOW, 7, lambda url: payload
)
check(
    "decide bumps to a newer release older than the cooldown and hashes its asset",
    version == "1.1.0" and sha == expected_sha and "14.0 day(s) old" in note,
    f"{version} {sha} {note}",
)
version, sha, note = bump.decide(
    "1.0.0",
    release("v1.1.0", "2026-11-14T00:00:00Z", "alpha-1.1.0.tar.gz"),
    "alpha-{version}.tar.gz",
    NOW,
    7,
    lambda url: payload,
)
check("decide refuses a release inside the cooldown", version is None and sha is None and "cooldown" in note, note)
version, sha, note = bump.decide(
    "1.1.0", asset_release, "alpha-{version}.tar.gz", NOW, 7, lambda url: payload
)
check("decide refuses a version that is not newer", version is None and "not newer" in note, note)
version, sha, note = bump.decide(
    "1.0.0",
    release("v1.1.0", "2026-11-01T00:00:00Z", "something-else.tar.gz"),
    "alpha-{version}.tar.gz",
    NOW,
    7,
    lambda url: payload,
)
check("decide refuses a release with no matching asset", version is None and "no asset named" in note, note)
version, sha, note = bump.decide(
    "1.0.0",
    {"tag_name": "nightly", "published_at": "2026-11-01T00:00:00Z", "assets": []},
    "alpha-{version}.tar.gz",
    NOW,
    7,
    lambda url: payload,
)
check("decide refuses an unreadable tag", version is None and "unreadable" in note, note)

text = workflow_text({"ALPHA": ("1.0.0", SHA_A), "BETA": ("2.0.0", SHA_B)})
rewritten = bump.rewrite_pin(text, "ALPHA", "1.1.0", "c" * 64)
check(
    "rewrite_pin rewrites the version and sha256 lines together and keeps the indentation",
    "          ALPHA_VERSION=1.1.0\n" in rewritten and f"          ALPHA_SHA256={'c' * 64}\n" in rewritten,
)
check(
    "rewrite_pin leaves the other pins untouched",
    "          BETA_VERSION=2.0.0\n" in rewritten and f"          BETA_SHA256={SHA_B}\n" in rewritten,
)
for bad_name, bad_text in (
    ("missing version line", workflow_text({"ALPHA": ("1.0.0", SHA_A)}).replace("ALPHA_VERSION=1.0.0", "OTHER=1")),
    ("duplicated sha line", workflow_text({"ALPHA": ("1.0.0", SHA_A)}) + f"          ALPHA_SHA256={SHA_A}\n"),
):
    try:
        bump.rewrite_pin(bad_text, "ALPHA", "1.1.0", "c" * 64)
    except ValueError:
        check(f"rewrite_pin refuses a {bad_name}", True)
    else:
        check(f"rewrite_pin refuses a {bad_name}", False, "no ValueError raised")

by_repo = {
    "acme/alpha": release("v1.1.0", "2026-11-01T00:00:00Z", "alpha-1.1.0.tar.gz"),
    "acme/beta": release("v2.1.0", "2026-11-14T00:00:00Z", "beta-2.1.0.tar.gz"),
}
new_text, changes, notes = bump.plan_updates(
    text, NOW, 7, lambda repo: by_repo[repo], lambda url: payload, pins=(ALPHA, BETA)
)
check(
    "plan_updates bumps the eligible pin and leaves the one inside the cooldown",
    "          ALPHA_VERSION=1.1.0\n" in new_text
    and f"          ALPHA_SHA256={expected_sha}\n" in new_text
    and "          BETA_VERSION=2.0.0\n" in new_text
    and f"          BETA_SHA256={SHA_B}\n" in new_text
    and len(changes) == 1
    and "alpha 1.0.0 -> 1.1.0" in changes[0]
    and any("beta" in note and "cooldown" in note for note in notes),
    f"{changes} {notes}",
)


def failing_release(repo: str) -> dict:
    if repo == "acme/alpha":
        raise urllib.error.URLError("rate limited")
    return by_repo[repo]


new_text, changes, notes = bump.plan_updates(
    text, NOW, 7, failing_release, lambda url: payload, pins=(ALPHA, BETA)
)
check(
    "plan_updates reports a failed release lookup and still evaluates the other pins",
    "          ALPHA_VERSION=1.0.0\n" in new_text
    and "          BETA_VERSION=2.0.0\n" in new_text
    and any("alpha" in note and "lookup failed" in note for note in notes)
    and len(changes) == 0,
    f"{changes} {notes}",
)

real_root = pathlib.Path(__file__).resolve().parent.parent
real_text = (real_root / bump.WORKFLOW).read_text(encoding="utf-8")
missing = [pin.name for pin in bump.PINS if bump.current_pin(real_text, pin.prefix) is None]
check(
    "every Pin in the script has its VERSION and SHA256 lines in the real workflow",
    missing == [],
    str(missing),
)

fixture_root = WORK / "missing-pin"
fixture_workflow = fixture_root / bump.WORKFLOW
fixture_workflow.parent.mkdir(parents=True, exist_ok=True)
fixture_workflow.write_text(workflow_text({"ALPHA": ("1.0.0", SHA_A)}), encoding="utf-8")
check(
    "CLI exits 1 on a workflow whose pin lines are missing (before any network call)",
    bump.main(["--root", str(fixture_root)]) == 1,
)
check("CLI exits 2 on an unreadable --now", bump.main(["--now", "yesterday"]) == 2)
check("CLI exits 1 on a missing root", bump.main(["--root", str(WORK / "nowhere")]) == 1)

shutil.rmtree(WORK, ignore_errors=True)
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
