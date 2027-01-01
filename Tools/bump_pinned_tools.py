#!/usr/bin/env python3
"""Bump the version and sha256 pins of the checksum-verified CI tools to their latest release.

    python Tools/bump_pinned_tools.py [--root .] [--min-age-days 7] [--now 2026-01-01T00:00:00Z]

Why this exists: `.github/workflows/validate_game_data.yml` pins gitleaks, actionlint, zizmor,
ruff, osv-scanner and squawk by exact version and published sha256 - shell variables Dependabot
cannot see, so a scanner would silently age out. Weekly, update_pinned_tools.yml reads each
upstream repository's releases, takes the highest past the cooldown (a young latest tag never
hides an older cleared one), downloads and hashes the workflow's Linux asset and rewrites both
pin lines. A pin not found exactly once refuses rather than half-applies, and the opening pull
request re-verifies every checksum in the same validate workflow.

It also moves the Deno download pin in validate_game_data.yml, the Supabase CLI pin in
server_e2e.yml (read by deploy_server_environment.yml, so the pull request rehearses it on the
local stack before update_pinned_tools.yml leaves it for a human instead of arming auto-merge)
and the butler uploader pin in release_client.yml. The Edge Function's own dependency (`index.ts`
+ `deno.lock`) is not touched here: regenerating it needs `deno cache`, and merging a `Server/`
path deploys production, so that bump stays a human decision.

Exit codes: 0 when every pin's releases were read and each is current or was bumped, 1 when a
pin could not be read or rewritten, an upstream release or asset could not be fetched, or a
newer release exists that cannot be used - a renamed asset, no download URL, an unreadable tag
or date (the bumps that did resolve are still written), 2 for a bad command line.
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import http.client
import json
import os
import pathlib
import re
import urllib.error
import urllib.request
from dataclasses import dataclass

WORKFLOW = ".github/workflows/validate_game_data.yml"
GITHUB_API = "https://api.github.com"
TIMEOUT_SECONDS = 60


@dataclass(frozen=True)
class Pin:
    """One checksum-pinned binary: its upstream repository, the asset and the workflow file."""

    name: str
    repo: str
    prefix: str
    asset: str
    file: str = WORKFLOW


PINS: tuple[Pin, ...] = (
    Pin("gitleaks", "gitleaks/gitleaks", "GITLEAKS", "gitleaks_{version}_linux_x64.tar.gz"),
    Pin("actionlint", "rhysd/actionlint", "ACTIONLINT", "actionlint_{version}_linux_amd64.tar.gz"),
    Pin("zizmor", "zizmorcore/zizmor", "ZIZMOR", "zizmor-x86_64-unknown-linux-gnu.tar.gz"),
    Pin("ruff", "astral-sh/ruff", "RUFF", "ruff-x86_64-unknown-linux-musl.tar.gz"),
    Pin("osv-scanner", "google/osv-scanner", "OSV", "osv-scanner_linux_amd64"),
    Pin("squawk", "sbdchd/squawk", "SQUAWK", "squawk-linux-x64"),
    Pin("deno", "denoland/deno", "DENO", "deno-x86_64-unknown-linux-gnu.zip"),
    Pin(
        "supabase",
        "supabase/cli",
        "SUPABASE",
        "supabase_{version}_linux_amd64.tar.gz",
        ".github/workflows/server_e2e.yml",
    ),
    Pin(
        "butler",
        "itchio/butler",
        "BUTLER",
        "butler-linux-amd64.zip",
        ".github/workflows/release_client.yml",
    ),
)


def pin_files(pins: tuple[Pin, ...] = PINS) -> tuple[str, ...]:
    """Every workflow file a pin lives in, in declaration order and without duplicates."""
    return tuple(dict.fromkeys(pin.file for pin in pins))


def parse_version(text: str) -> tuple[int, ...] | None:
    """The dotted numeric version tuple of a tag or pin, or None when it is not one."""
    match = re.fullmatch(r"v?([0-9]+(?:\.[0-9]+)*)", text.strip())
    if match is None:
        return None
    return tuple(int(part) for part in match.group(1).split("."))


def parse_timestamp(text: str) -> dt.datetime | None:
    """A timezone-aware UTC datetime from a release `published_at`, or None when unreadable."""
    value = text.strip()
    if value.endswith("Z"):
        value = value[:-1] + "+00:00"
    if not value:
        return None
    try:
        stamp = dt.datetime.fromisoformat(value)
    except ValueError:
        return None
    if stamp.tzinfo is None:
        return None
    return stamp.astimezone(dt.timezone.utc)


def pick_asset(release: dict, asset_template: str, version: str) -> dict | None:
    """The release asset whose name is exactly the workflow's download target."""
    wanted = asset_template.format(version=version)
    assets = release.get("assets", [])
    if not isinstance(assets, list):
        return None
    for asset in assets:
        if isinstance(asset, dict) and asset.get("name") == wanted:
            return asset
    return None


@dataclass(frozen=True)
class Decision:
    """A bump for one eligible release, or the reason there is none."""

    version: str | None
    sha256: str | None
    note: str


@dataclass(frozen=True)
class Pick:
    """The release chosen for a pin, the reason when none was, and the releases left unjudged."""

    release: dict | None
    reason: str
    unreadable: tuple[str, ...] = ()


def decide(
    release: dict,
    asset_template: str,
    now: dt.datetime,
    fetch_asset,
) -> Decision:
    """The bump for a release `pick_release` selected: asset, download URL and sha256, or why not.

    The newer-version, readable-date and cooldown rules live only in `pick_release`, so this
    function does not repeat them: it names the version, picks the asset the workflow runs,
    refuses one with no download URL, and hashes the published bytes.
    """
    tag = str(release.get("tag_name", ""))
    parsed = parse_version(tag)
    if parsed is None:
        return Decision(None, None, f"unreadable release tag {tag!r}")
    version = ".".join(str(part) for part in parsed)
    published = parse_timestamp(str(release.get("published_at", "")))
    age_note = (
        f"release {tag} has no readable published_at, so its age is unknown"
        if published is None
        else f"release {tag} is {(now - published).total_seconds() / 86400.0:.1f} day(s) old"
    )
    asset = pick_asset(release, asset_template, version)
    if asset is None:
        return Decision(
            None,
            None,
            f"{age_note}; it has no asset named {asset_template.format(version=version)}",
        )
    download = str(asset.get("browser_download_url", ""))
    if not download:
        return Decision(
            None,
            None,
            f"{age_note}; asset {asset.get('name')} has no browser_download_url",
        )
    digest = hashlib.sha256(fetch_asset(download)).hexdigest()
    return Decision(version, digest, age_note)


def pick_release(
    releases: list[dict],
    current_version: str,
    now: dt.datetime,
    min_age_days: int,
) -> Pick:
    """The highest stable release past the cooldown, and every release it could not judge.

    Drafts and prereleases are ignored, and the cooldown is judged on each release's own
    `published_at`: judging only the newest tag would stall a fast-releasing tool forever,
    because every Monday its latest release is still younger than the cooldown. A stable release
    whose tag or date cannot be read is named in `unreadable` rather than dropped in silence - it
    may be the newest release, and dropping it is how a pin stops moving unseen.
    """
    current = parse_version(current_version)
    if current is None:
        reason = f"the pinned version {current_version!r} is not a readable version"
        return Pick(None, reason, (reason,))
    if not releases:
        reason = "the repository's release list is empty"
        return Pick(None, reason, (reason,))
    best: tuple[tuple[int, ...], dict] | None = None
    cooldown: list[str] = []
    unreadable: list[str] = []
    for release in releases:
        if bool(release.get("draft", False)) or bool(release.get("prerelease", False)):
            continue
        tag = str(release.get("tag_name", ""))
        parsed = parse_version(tag)
        if parsed is None:
            unreadable.append(f"tag {tag!r} is not a readable version")
            continue
        if parsed <= current:
            continue
        published = parse_timestamp(str(release.get("published_at", "")))
        if published is None:
            unreadable.append(f"release {tag} has no readable published_at, so its age is unknown")
            continue
        age_days = (now - published).total_seconds() / 86400.0
        if age_days < min_age_days:
            cooldown.append(
                f"release {tag} is {age_days:.1f} day(s) old, inside the {min_age_days}-day cooldown"
            )
            continue
        if best is None or parsed > best[0]:
            best = (parsed, release)
    if best is not None:
        return Pick(best[1], "", tuple(unreadable))
    reasons = [*unreadable, *cooldown]
    if reasons:
        return Pick(None, "; ".join(reasons), tuple(unreadable))
    return Pick(None, f"no stable release is newer than the pinned {current_version}", ())


def current_pin(text: str, prefix: str, source: str = WORKFLOW) -> tuple[str, str] | None:
    """(version, sha256) as the workflow currently pins them, or None when either is not unique."""
    version = re.findall(rf"(?m)^[ \t]*{re.escape(prefix)}_VERSION=([^\s]+)$", text)
    sha256 = re.findall(rf"(?m)^[ \t]*{re.escape(prefix)}_SHA256=([0-9a-f]{{64}})$", text)
    if len(version) != 1 or len(sha256) != 1:
        return None
    return version[0], sha256[0]


def rewrite_pin(text: str, prefix: str, version: str, sha256: str, source: str = WORKFLOW) -> str:
    """The workflow text with the prefix's VERSION and SHA256 lines rewritten together."""
    version_pattern = re.compile(rf"(?m)^([ \t]*){re.escape(prefix)}_VERSION=[^\s]+$")
    sha_pattern = re.compile(rf"(?m)^([ \t]*){re.escape(prefix)}_SHA256=[0-9a-f]{{64}}$")
    if len(version_pattern.findall(text)) != 1 or len(sha_pattern.findall(text)) != 1:
        raise ValueError(f"expected one {prefix}_VERSION and one {prefix}_SHA256 line in {source}")
    rewritten = version_pattern.sub(rf"\g<1>{prefix}_VERSION={version}", text)
    return sha_pattern.sub(rf"\g<1>{prefix}_SHA256={sha256}", rewritten)


def plan_updates(
    text: str | dict[str, str],
    now: dt.datetime,
    min_age_days: int,
    fetch_releases,
    fetch_asset,
    pins: tuple[Pin, ...] = PINS,
) -> tuple[str | dict[str, str], list[str], list[str], list[str]]:
    """(workflow text or file map, bump summary, notes, lookup failures) for eligible pins.

    A release list that could not be fetched, and a newer release that cannot be used - a renamed
    or missing asset, no download URL, a release whose tag or date cannot be read - are named in
    `failures` as well as in `notes`: the other pins still bump, and the caller turns a failure
    into a non-zero exit, because a scanner ageing out unnoticed is the failure this script exists
    to prevent.
    """
    single = isinstance(text, str)
    texts: dict[str, str] = {WORKFLOW: text} if isinstance(text, str) else dict(text)
    updates: list[tuple[Pin, str, str, str]] = []
    notes: list[str] = []
    failures: list[str] = []
    for pin in pins:
        source_text = texts.get(pin.file)
        if source_text is None:
            failures.append(f"{pin.name}: {pin.file} was not supplied for the pin rewrite")
            notes.append(f"{pin.name}: {pin.file} was not supplied; pin left untouched")
            continue
        pinned = current_pin(source_text, pin.prefix, pin.file)
        if pinned is None:
            raise ValueError(f"{pin.file} has no single {pin.prefix}_VERSION / {pin.prefix}_SHA256 pair")
        current_version = pinned[0]
        try:
            releases = fetch_releases(pin.repo)
        except (
            urllib.error.URLError,
            http.client.HTTPException,
            TimeoutError,
            OSError,
            ValueError,
        ) as error:
            failures.append(f"{pin.name}: release lookup failed ({error})")
            notes.append(f"{pin.name}: release lookup failed ({error}); pin left at {current_version}")
            continue
        pick = pick_release(releases, current_version, now, min_age_days)
        if pick.unreadable:
            failures.append(
                f"{pin.name}: {'; '.join(pick.unreadable)} - cannot tell whether a newer release exists"
            )
        if pick.release is None:
            notes.append(f"{pin.name}: {pick.reason}; pin left at {current_version}")
            continue
        try:
            decision = decide(pick.release, pin.asset, now, fetch_asset)
        except (
            urllib.error.URLError,
            http.client.HTTPException,
            TimeoutError,
            OSError,
            ValueError,
        ) as error:
            failures.append(f"{pin.name}: asset download failed ({error})")
            notes.append(f"{pin.name}: asset download failed ({error}); pin left at {current_version}")
            continue
        if decision.version is None or decision.sha256 is None:
            notes.append(f"{pin.name}: {decision.note}; pin left at {current_version}")
            failures.append(f"{pin.name}: {decision.note} - the newer release cannot be pinned")
            continue
        updates.append((pin, current_version, decision.version, decision.sha256))
        notes.append(f"{pin.name}: {current_version} -> {decision.version}: {decision.note}")
    for pin, _, new_version, new_sha256 in updates:
        texts[pin.file] = rewrite_pin(
            texts[pin.file], pin.prefix, new_version, new_sha256, pin.file
        )
    changes = [
        f"{pin.name} {current_version} -> {new_version} ({new_sha256})"
        for pin, current_version, new_version, new_sha256 in updates
    ]
    return (texts[WORKFLOW] if single else texts), changes, notes, failures


def http_get(url: str, with_token: bool) -> bytes:
    """The body of one GET, authenticating with GH_TOKEN when the caller asked for it."""
    headers = {"User-Agent": "HololiveTheProphecy-update-pinned-tools"}
    if with_token:
        headers["Accept"] = "application/vnd.github+json"
        token = os.environ.get("GH_TOKEN", "")
        if token:
            headers["Authorization"] = f"Bearer {token}"
    request = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(request, timeout=TIMEOUT_SECONDS) as response:
        return response.read()


def fetch_releases(repo: str) -> list[dict]:
    """One page (100, newest first) of a GitHub repository's releases, drafts included.

    `/releases/latest` is deliberately not used: it names one tag, so a tool that ships every
    few days is always inside the cooldown there and would never bump at all.
    """
    body = http_get(f"{GITHUB_API}/repos/{repo}/releases?per_page=100", True)
    data = json.loads(body.decode("utf-8"))
    if not isinstance(data, list):
        raise ValueError(f"the release list of {repo} is not a JSON array")
    return [item for item in data if isinstance(item, dict)]


def fetch_asset(url: str) -> bytes:
    """The published asset bytes the workflow runs."""
    return http_get(url, False)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", default=str(pathlib.Path(__file__).resolve().parent.parent))
    parser.add_argument("--min-age-days", type=int, default=7)
    parser.add_argument("--now", default="", help="UTC timestamp to judge the cooldown against")
    args = parser.parse_args(argv)
    now = dt.datetime.now(dt.timezone.utc) if not args.now else parse_timestamp(args.now)
    if now is None:
        print(f"FAIL: --now {args.now!r} is not an ISO-8601 timestamp with a timezone")
        return 2
    files = pin_files()
    texts: dict[str, str] = {}
    for relative in files:
        path = pathlib.Path(args.root) / relative
        if not path.is_file():
            print(f"FAIL: {path} does not exist")
            return 1
        texts[relative] = path.read_text(encoding="utf-8")
    try:
        rewritten, changes, notes, failures = plan_updates(
            texts, now, args.min_age_days, fetch_releases, fetch_asset
        )
    except ValueError as error:
        print(f"FAIL: {error}")
        return 1
    rewritten_map = rewritten if isinstance(rewritten, dict) else {WORKFLOW: rewritten}
    for note in notes:
        print(note)
    changed = [relative for relative in files if rewritten_map[relative] != texts[relative]]
    for relative in changed:
        (pathlib.Path(args.root) / relative).write_text(rewritten_map[relative], encoding="utf-8")
    if changed:
        print("Bumping: " + "; ".join(changes))
    elif not failures:
        print("No pinned tool has a newer release outside the cooldown.")
    for failure in failures:
        print(f"::error::{failure}")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
