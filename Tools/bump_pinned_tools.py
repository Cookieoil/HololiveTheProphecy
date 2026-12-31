#!/usr/bin/env python3
"""Bump the version and sha256 pins of the checksum-verified CI tools to their latest release.

    python Tools/bump_pinned_tools.py [--root .] [--min-age-days 7] [--now 2026-01-01T00:00:00Z]

Why this exists: `.github/workflows/validate_game_data.yml` pins gitleaks, actionlint, zizmor,
ruff and osv-scanner by exact version and published sha256, and Dependabot sees none of them -
they are shell variables, not actions or lockfiles, so a security scanner would silently age out.
The weekly `.github/workflows/update_pinned_tools.yml` runs this script: it asks each upstream
repository for its latest release, refuses a release younger than the cooldown, downloads the
Linux asset the workflow runs, hashes it, and rewrites the two pin lines together. A pin whose
lines are not found exactly once fails the run rather than being half-rewritten, and the pull
request the workflow opens runs the same validate workflow that re-verifies every checksum.

The Edge Function's own dependency (`index.ts` + `deno.lock`) and the deploy CLI pins are not
touched here: merging a `Server/` path deploys production, so those bumps stay a human decision.

Exit codes: 0 when every pin is current or was bumped, 1 when a pin could not be read or
rewritten, 2 for a bad command line.
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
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
    """One checksum-pinned binary: its upstream repository and the asset the workflow runs."""

    name: str
    repo: str
    prefix: str
    asset: str


PINS: tuple[Pin, ...] = (
    Pin("gitleaks", "gitleaks/gitleaks", "GITLEAKS", "gitleaks_{version}_linux_x64.tar.gz"),
    Pin("actionlint", "rhysd/actionlint", "ACTIONLINT", "actionlint_{version}_linux_amd64.tar.gz"),
    Pin("zizmor", "zizmorcore/zizmor", "ZIZMOR", "zizmor-x86_64-unknown-linux-gnu.tar.gz"),
    Pin("ruff", "astral-sh/ruff", "RUFF", "ruff-x86_64-unknown-linux-musl.tar.gz"),
    Pin("osv-scanner", "google/osv-scanner", "OSV", "osv-scanner_linux_amd64"),
)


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


def decide(
    current_version: str,
    release: dict,
    asset_template: str,
    now: dt.datetime,
    min_age_days: int,
    fetch_asset,
) -> tuple[str | None, str | None, str]:
    """(new_version, new_sha256, note) for a bump, or (None, None, reason) when refused."""
    tag = str(release.get("tag_name", ""))
    parsed = parse_version(tag)
    current = parse_version(current_version)
    if parsed is None or current is None:
        return None, None, f"unreadable release tag {tag!r} or pinned version {current_version!r}"
    if parsed <= current:
        return None, None, f"release {tag} is not newer than the pinned {current_version}"
    published = parse_timestamp(str(release.get("published_at", "")))
    if published is None:
        return None, None, f"release {tag} has no readable published_at, so its age is unknown"
    age_days = (now - published).total_seconds() / 86400.0
    if age_days < min_age_days:
        return (
            None,
            None,
            f"release {tag} is {age_days:.1f} day(s) old, inside the {min_age_days}-day cooldown",
        )
    version = ".".join(str(part) for part in parsed)
    asset = pick_asset(release, asset_template, version)
    if asset is None:
        return None, None, f"release {tag} has no asset named {asset_template.format(version=version)}"
    download = str(asset.get("browser_download_url", ""))
    if not download:
        return None, None, f"release {tag} asset {asset.get('name')} has no browser_download_url"
    digest = hashlib.sha256(fetch_asset(download)).hexdigest()
    return version, digest, f"release {tag} is {age_days:.1f} day(s) old"


def current_pin(text: str, prefix: str) -> tuple[str, str] | None:
    """(version, sha256) as the workflow currently pins them, or None when either is missing."""
    version = re.search(rf"(?m)^[ \t]*{re.escape(prefix)}_VERSION=([^\s]+)$", text)
    sha256 = re.search(rf"(?m)^[ \t]*{re.escape(prefix)}_SHA256=([0-9a-f]{{64}})$", text)
    if version is None or sha256 is None:
        return None
    return version.group(1), sha256.group(1)


def rewrite_pin(text: str, prefix: str, version: str, sha256: str) -> str:
    """The workflow text with the prefix's VERSION and SHA256 lines rewritten together."""
    version_pattern = re.compile(rf"(?m)^([ \t]*){re.escape(prefix)}_VERSION=[^\s]+$")
    sha_pattern = re.compile(rf"(?m)^([ \t]*){re.escape(prefix)}_SHA256=[0-9a-f]{{64}}$")
    if len(version_pattern.findall(text)) != 1 or len(sha_pattern.findall(text)) != 1:
        raise ValueError(f"expected one {prefix}_VERSION and one {prefix}_SHA256 line in {WORKFLOW}")
    rewritten = version_pattern.sub(rf"\g<1>{prefix}_VERSION={version}", text)
    return sha_pattern.sub(rf"\g<1>{prefix}_SHA256={sha256}", rewritten)


def plan_updates(
    text: str,
    now: dt.datetime,
    min_age_days: int,
    fetch_release,
    fetch_asset,
    pins: tuple[Pin, ...] = PINS,
) -> tuple[str, list[str], list[str]]:
    """(rewritten workflow text, bump summary, notes) for every pin with an eligible release."""
    updates: list[tuple[Pin, str, str, str]] = []
    notes: list[str] = []
    for pin in pins:
        pinned = current_pin(text, pin.prefix)
        if pinned is None:
            raise ValueError(f"{WORKFLOW} has no single {pin.prefix}_VERSION / {pin.prefix}_SHA256 pair")
        current_version = pinned[0]
        try:
            release = fetch_release(pin.repo)
        except (urllib.error.URLError, TimeoutError, OSError, ValueError) as error:
            notes.append(f"{pin.name}: release lookup failed ({error}); pin left at {current_version}")
            continue
        new_version, new_sha256, note = decide(
            current_version, release, pin.asset, now, min_age_days, fetch_asset
        )
        if new_version is None or new_sha256 is None:
            notes.append(f"{pin.name}: {note}; pin left at {current_version}")
            continue
        updates.append((pin, current_version, new_version, new_sha256))
        notes.append(f"{pin.name}: {current_version} -> {new_version}: {note}")
    for pin, _, new_version, new_sha256 in updates:
        text = rewrite_pin(text, pin.prefix, new_version, new_sha256)
    changes = [
        f"{pin.name} {current_version} -> {new_version} ({new_sha256})"
        for pin, current_version, new_version, new_sha256 in updates
    ]
    return text, changes, notes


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


def fetch_release(repo: str) -> dict:
    """The latest published release of one GitHub repository."""
    body = http_get(f"{GITHUB_API}/repos/{repo}/releases/latest", True)
    data = json.loads(body.decode("utf-8"))
    if not isinstance(data, dict):
        raise ValueError(f"the latest release of {repo} is not a JSON object")
    return data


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
    workflow_path = pathlib.Path(args.root) / WORKFLOW
    if not workflow_path.is_file():
        print(f"FAIL: {workflow_path} does not exist")
        return 1
    text = workflow_path.read_text(encoding="utf-8")
    try:
        rewritten, changes, notes = plan_updates(
            text, now, args.min_age_days, fetch_release, fetch_asset
        )
    except ValueError as error:
        print(f"FAIL: {error}")
        return 1
    for note in notes:
        print(note)
    if rewritten != text:
        workflow_path.write_text(rewritten, encoding="utf-8")
        print("Bumping: " + "; ".join(changes))
    else:
        print("No pinned tool has a newer release outside the cooldown.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
