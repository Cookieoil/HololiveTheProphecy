#!/usr/bin/env python3
"""Regression suite for Tools/bump_pinned_tools.py - the weekly checksum-pin bump.

    python Tools/bump_pinned_tools_test.py

Why this exists: the script is what keeps gitleaks, actionlint, zizmor, ruff and osv-scanner
from silently ageing out, and it rewrites files CI then trusts by checksum. Every way it can be
wrong is pinned here offline (the suite never opens a socket): a release inside the cooldown, a
version that is not newer, a tag with no matching asset, a fetch failure, and a pin whose two
lines cannot be found exactly once - the rewrite must refuse rather than half-apply. A newest
tag inside the cooldown must not hide an older release that cleared it, a failed lookup must
not be reported as "all current", and the run must exit non-zero so CI goes red on it.
"""

from __future__ import annotations

import contextlib
import datetime as dt
import hashlib
import http.client
import io
import pathlib
import re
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
decision = bump.decide(asset_release, "alpha-{version}.tar.gz", NOW, lambda url: payload)
check(
    "decide picks the matching asset and hashes it",
    decision.version == "1.1.0"
    and decision.sha256 == expected_sha
    and "14.0 day(s) old" in decision.note,
    f"{decision}",
)
decision = bump.decide(
    release("v1.1.0", "2026-11-01T00:00:00Z", "something-else.tar.gz"),
    "alpha-{version}.tar.gz",
    NOW,
    lambda url: payload,
)
check(
    "decide refuses a release with no matching asset",
    decision.version is None and "no asset named" in decision.note,
    f"{decision}",
)
decision = bump.decide(
    {"tag_name": "nightly", "published_at": "2026-11-01T00:00:00Z", "assets": []},
    "alpha-{version}.tar.gz",
    NOW,
    lambda url: payload,
)
check(
    "decide refuses an unreadable tag",
    decision.version is None and "unreadable" in decision.note,
    f"{decision}",
)

pick = bump.pick_release(
    [
        release("v1.3.0", "2026-11-13T00:00:00Z", "alpha-1.3.0.tar.gz"),
        release("v1.2.0", "2026-11-04T00:00:00Z", "alpha-1.2.0.tar.gz"),
        release("v1.1.0", "2026-10-20T00:00:00Z", "alpha-1.1.0.tar.gz"),
    ],
    "1.0.0",
    NOW,
    7,
)
check(
    "pick_release takes the highest release past the cooldown when the newest tag is still young",
    (pick.release or {}).get("tag_name") == "v1.2.0" and pick.unreadable == (),
    f"{pick}",
)
pick = bump.pick_release(
    [
        dict(release("v1.4.0", "2026-11-01T00:00:00Z", "alpha-1.4.0.tar.gz"), prerelease=True),
        dict(release("v1.5.0", "2026-11-01T00:00:00Z", "alpha-1.5.0.tar.gz"), draft=True),
        release("v1.1.0", "2026-11-01T00:00:00Z", "alpha-1.1.0.tar.gz"),
    ],
    "1.0.0",
    NOW,
    7,
)
check(
    "pick_release ignores drafts and prereleases",
    (pick.release or {}).get("tag_name") == "v1.1.0" and pick.unreadable == (),
    f"{pick}",
)
pick = bump.pick_release(
    [release("v1.1.0", "2026-11-14T00:00:00Z", "alpha-1.1.0.tar.gz")], "1.0.0", NOW, 7
)
check(
    "pick_release names the cooldown when every newer release is inside it",
    pick.release is None and "cooldown" in pick.reason and pick.unreadable == (),
    pick.reason,
)
pick = bump.pick_release(
    [release("v1.0.0", "2026-11-01T00:00:00Z", "alpha-1.0.0.tar.gz")], "1.0.0", NOW, 7
)
check(
    "pick_release reports when no stable release is newer than the pinned version",
    pick.release is None and "no stable release is newer" in pick.reason and pick.unreadable == (),
    pick.reason,
)
pick = bump.pick_release(
    [release("tool-2.0.0", "2026-11-01T00:00:00Z", "alpha-2.0.0.tar.gz")], "1.0.0", NOW, 7
)
check(
    "pick_release names a release whose tag cannot be read instead of dropping it",
    pick.release is None and pick.unreadable != () and "tool-2.0.0" in pick.reason,
    f"{pick}",
)
pick = bump.pick_release(
    [release("v1.1.0", "yesterday", "alpha-1.1.0.tar.gz")], "1.0.0", NOW, 7
)
check(
    "pick_release names a release whose date cannot be read instead of dropping it",
    pick.release is None
    and any("published_at" in item for item in pick.unreadable)
    and "published_at" in pick.reason,
    f"{pick}",
)
pick = bump.pick_release([], "1.0.0", NOW, 7)
check(
    "pick_release treats an empty release list as a lookup failure, not a current pin",
    pick.release is None and "empty" in pick.reason and pick.unreadable != (),
    f"{pick}",
)

single_pin = workflow_text({"ALPHA": ("1.0.0", SHA_A)})
duplicated_pin = single_pin + single_pin
check(
    "current_pin refuses a pin whose lines appear more than once",
    bump.current_pin(single_pin, "ALPHA") == ("1.0.0", SHA_A)
    and bump.current_pin(duplicated_pin, "ALPHA") is None,
)
try:
    bump.plan_updates(
        duplicated_pin, NOW, 7, lambda repo: by_repo[repo], lambda url: payload, pins=(ALPHA,)
    )
except ValueError:
    check("plan_updates refuses a duplicated pin pair even when no bump is due", True)
else:
    check("plan_updates refuses a duplicated pin pair even when no bump is due", False, "no ValueError")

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
    "acme/alpha": [release("v1.1.0", "2026-11-01T00:00:00Z", "alpha-1.1.0.tar.gz")],
    "acme/beta": [release("v2.1.0", "2026-11-14T00:00:00Z", "beta-2.1.0.tar.gz")],
}
new_text, changes, notes, failures = bump.plan_updates(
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
    and any("beta" in note and "cooldown" in note for note in notes)
    and failures == [],
    f"{changes} {notes} {failures}",
)


def failing_release(repo: str) -> list[dict]:
    if repo == "acme/alpha":
        raise urllib.error.URLError("rate limited")
    return by_repo[repo]


new_text, changes, notes, failures = bump.plan_updates(
    text, NOW, 7, failing_release, lambda url: payload, pins=(ALPHA, BETA)
)
check(
    "plan_updates reports a failed release lookup in failures and still evaluates the other pins",
    "          ALPHA_VERSION=1.0.0\n" in new_text
    and "          BETA_VERSION=2.0.0\n" in new_text
    and any("alpha" in note and "lookup failed" in note for note in notes)
    and any("alpha" in failure and "lookup failed" in failure for failure in failures)
    and len(changes) == 0,
    f"{changes} {notes} {failures}",
)

renamed = {
    "acme/alpha": by_repo["acme/alpha"],
    "acme/beta": [release("v2.1.0", "2026-11-01T00:00:00Z", "beta-2.1.0-renamed.tar.gz")],
}
new_text, changes, notes, failures = bump.plan_updates(
    text, NOW, 7, lambda repo: renamed[repo], lambda url: payload, pins=(ALPHA, BETA)
)
check(
    "plan_updates records a newer release with a renamed asset as a failure and still bumps the other pin",
    "          ALPHA_VERSION=1.1.0\n" in new_text
    and "          BETA_VERSION=2.0.0\n" in new_text
    and len(changes) == 1
    and any("beta" in failure and "no asset named" in failure for failure in failures),
    f"{changes} {failures}",
)

unreadable_tags = {
    "acme/alpha": [release("tool-2.0.0", "2026-11-01T00:00:00Z", "alpha-2.0.0.tar.gz")],
    "acme/beta": by_repo["acme/beta"],
}
new_text, changes, notes, failures = bump.plan_updates(
    text, NOW, 7, lambda repo: unreadable_tags[repo], lambda url: payload, pins=(ALPHA, BETA)
)
check(
    "plan_updates records an unreadable release tag as a failure instead of reporting the pin current",
    "          ALPHA_VERSION=1.0.0\n" in new_text
    and len(changes) == 0
    and any("alpha" in failure and "not a readable version" in failure for failure in failures),
    f"{changes} {failures}",
)

empty_releases = {"acme/alpha": [], "acme/beta": by_repo["acme/beta"]}
new_text, changes, notes, failures = bump.plan_updates(
    text, NOW, 7, lambda repo: empty_releases[repo], lambda url: payload, pins=(ALPHA, BETA)
)
check(
    "plan_updates records an empty release list as a lookup failure instead of reporting the pin current",
    "          ALPHA_VERSION=1.0.0\n" in new_text
    and "          BETA_VERSION=2.0.0\n" in new_text
    and len(changes) == 0
    and any("alpha" in failure and "release list is empty" in failure for failure in failures),
    f"{changes} {failures}",
)

two_eligible = {
    "acme/alpha": [
        release("v1.1.0", "2026-11-01T00:00:00Z", "alpha-1.1.0.tar.gz", "https://example.test/alpha")
    ],
    "acme/beta": [
        release("v2.1.0", "2026-11-01T00:00:00Z", "beta-2.1.0.tar.gz", "https://example.test/beta")
    ],
}


def truncated_asset(url: str) -> bytes:
    if url.endswith("/beta"):
        raise http.client.IncompleteRead(b"partial")
    return payload


new_text, changes, notes, failures = bump.plan_updates(
    text, NOW, 7, lambda repo: two_eligible[repo], truncated_asset, pins=(ALPHA, BETA)
)
check(
    "plan_updates turns a truncated download into that pin's failure and still writes the other bump",
    "          ALPHA_VERSION=1.1.0\n" in new_text
    and "          BETA_VERSION=2.0.0\n" in new_text
    and len(changes) == 1
    and any("beta" in failure and "asset download failed" in failure for failure in failures),
    f"{changes} {failures}",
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


def real_pin_fixture(name: str) -> pathlib.Path:
    root = WORK / name
    workflow = root / bump.WORKFLOW
    workflow.parent.mkdir(parents=True, exist_ok=True)
    prefix_versions = {pin.prefix: ("1.0.0", SHA_A) for pin in bump.PINS}
    workflow.write_text(workflow_text(prefix_versions), encoding="utf-8")
    return root


offline_fetch = bump.fetch_releases


def unreachable(repo: str) -> list[dict]:
    raise urllib.error.URLError("403 rate limited")


bump.fetch_releases = unreachable
lookup_failure_output = io.StringIO()
with contextlib.redirect_stdout(lookup_failure_output):
    lookup_failure_status = bump.main(["--root", str(real_pin_fixture("lookup-failure")), "--now", "2026-11-15T00:00:00Z"])
bump.fetch_releases = offline_fetch
check(
    "CLI exits 1 and does not claim the pins are current when a release lookup fails",
    lookup_failure_status == 1
    and "No pinned tool has a newer release" not in lookup_failure_output.getvalue()
    and "::error::" in lookup_failure_output.getvalue(),
    lookup_failure_output.getvalue()[-200:],
)

bump.fetch_releases = lambda repo: [release("v1.0.0", "2026-10-01T00:00:00Z", "alpha-1.0.0.tar.gz")]
current_output = io.StringIO()
with contextlib.redirect_stdout(current_output):
    current_status = bump.main(["--root", str(real_pin_fixture("all-current")), "--now", "2026-11-15T00:00:00Z"])
bump.fetch_releases = offline_fetch
check(
    "CLI exits 0 and says so when every lookup succeeded and no release is newer",
    current_status == 0
    and "No pinned tool has a newer release outside the cooldown." in current_output.getvalue(),
    current_output.getvalue()[-200:],
)

bump.fetch_releases = lambda repo: [release("v9.9.9", "2026-10-01T00:00:00Z", "something-else.tar.gz")]
renamed_output = io.StringIO()
with contextlib.redirect_stdout(renamed_output):
    renamed_status = bump.main(
        ["--root", str(real_pin_fixture("renamed-asset")), "--now", "2026-11-15T00:00:00Z"]
    )
bump.fetch_releases = offline_fetch
check(
    "CLI exits 1 when a newer release has no matching asset and does not claim the pins are current",
    renamed_status == 1
    and "No pinned tool has a newer release" not in renamed_output.getvalue()
    and "::error::" in renamed_output.getvalue()
    and "has no asset named" in renamed_output.getvalue(),
    renamed_output.getvalue()[-200:],
)

workflow_prefixes = set(re.findall(r"(?m)^\s*([A-Z0-9]+)_SHA256=[0-9a-f]{64}$", real_text))
check(
    "PINS covers every checksum-pinned tool in the real workflow",
    {pin.prefix for pin in bump.PINS} == workflow_prefixes,
    f"pins={sorted(pin.prefix for pin in bump.PINS)} workflow={sorted(workflow_prefixes)}",
)


def every_pin_release(published: str, version: str = "1.1.0"):
    def fetch(repo: str) -> list[dict]:
        pin = next(item for item in bump.PINS if item.repo == repo)
        return [release(f"v{version}", published, pin.asset.format(version=version))]

    return fetch


offline_asset = bump.fetch_asset
bump.fetch_asset = lambda url: payload
bump.fetch_releases = every_pin_release("2026-11-01T00:00:00Z")
bump_output = io.StringIO()
with contextlib.redirect_stdout(bump_output):
    bump_status = bump.main(
        ["--root", str(real_pin_fixture("cli-bump")), "--now", "2026-11-15T00:00:00Z"]
    )
bump.fetch_releases = offline_fetch
bumped_text = (WORK / "cli-bump" / bump.WORKFLOW).read_text(encoding="utf-8")
check(
    "CLI writes a successful bump to the workflow file and reports it",
    bump_status == 0
    and "GITLEAKS_VERSION=1.1.0" in bumped_text
    and f"GITLEAKS_SHA256={expected_sha}" in bumped_text
    and "Bumping:" in bump_output.getvalue(),
    f"{bump_status} {bump_output.getvalue()[-200:]}",
)

bump.fetch_releases = every_pin_release("2026-11-09T00:00:00Z")
inside_root = real_pin_fixture("cli-cooldown-inside")
inside_output = io.StringIO()
with contextlib.redirect_stdout(inside_output):
    inside_status = bump.main(["--root", str(inside_root), "--now", "2026-11-15T00:00:00Z"])
bump.fetch_releases = offline_fetch
inside_text = (inside_root / bump.WORKFLOW).read_text(encoding="utf-8")
check(
    "CLI keeps the default 7-day cooldown: a 6-day-old release leaves the pin unchanged",
    inside_status == 0
    and "GITLEAKS_VERSION=1.0.0" in inside_text
    and f"GITLEAKS_SHA256={SHA_A}" in inside_text
    and "No pinned tool has a newer release outside the cooldown." in inside_output.getvalue(),
    inside_output.getvalue()[-200:],
)

bump.fetch_releases = every_pin_release("2026-11-07T00:00:00Z")
past_root = real_pin_fixture("cli-cooldown-past")
past_output = io.StringIO()
with contextlib.redirect_stdout(past_output):
    past_status = bump.main(["--root", str(past_root), "--now", "2026-11-15T00:00:00Z"])
bump.fetch_releases = offline_fetch
past_text = (past_root / bump.WORKFLOW).read_text(encoding="utf-8")
check(
    "CLI bumps with the default 7-day cooldown once a release is 8 days old",
    past_status == 0
    and "GITLEAKS_VERSION=1.1.0" in past_text
    and f"GITLEAKS_SHA256={expected_sha}" in past_text,
    past_output.getvalue()[-200:],
)


def one_lookup_fails(repo: str) -> list[dict]:
    if repo == bump.PINS[0].repo:
        raise urllib.error.URLError("rate limited")
    return every_pin_release("2026-11-01T00:00:00Z")(repo)


bump.fetch_releases = one_lookup_fails
mixed_root = real_pin_fixture("cli-mixed")
mixed_output = io.StringIO()
with contextlib.redirect_stdout(mixed_output):
    mixed_status = bump.main(["--root", str(mixed_root), "--now", "2026-11-15T00:00:00Z"])
bump.fetch_releases = offline_fetch
bump.fetch_asset = offline_asset
mixed_text = (mixed_root / bump.WORKFLOW).read_text(encoding="utf-8")
check(
    "CLI exits 1 on a failed lookup while still writing the bump that resolved",
    mixed_status == 1
    and "GITLEAKS_VERSION=1.0.0" in mixed_text
    and "ACTIONLINT_VERSION=1.1.0" in mixed_text
    and "::error::" in mixed_output.getvalue(),
    mixed_output.getvalue()[-200:],
)

shutil.rmtree(WORK, ignore_errors=True)
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
