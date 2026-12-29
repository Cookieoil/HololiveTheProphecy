#!/usr/bin/env python3
"""Asset budget gate: shipped files stay inside size, texture-edge and total-payload budgets.

    python Tools/check_asset_budgets.py
    python Tools/check_asset_budgets.py --root .
    python Tools/check_asset_budgets.py --json

Why this exists: every other gate reads code, data or pixels, so nothing noticed an
uncompressed texture, a 4096 px portrait, a 20 MB audio track or an authoring .psd dropped
into `Scenes/`. Those ship straight into the pack a player downloads, and the first reader
to notice is the player waiting on the download.

Budgets are deliberately static and deterministic: no engine, no GPU, no wall clock, so the
answer is the same on every machine. Runtime node/memory/draw-call budgets live in
`Tools/SnapshotRunner.gd` where the engine measures them for real.

The shipped directories are the ones the export plugin does not exclude; `Data/xlsx/` is
authoring data and `*.import`/`*.uid` are editor sidecars, never runtime payload. A texture
over `MAX_TEXTURE_EDGE` px fails unless its repository-relative path is listed in
`TEXTURE_EDGE_ALLOWLIST` - an allowlist entry is a decision someone has to make on purpose.

Exit codes: 0 every shipped asset is inside budget, 1 at least one budget is exceeded, 2 the
root is not a directory.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import struct
import sys

# Every directory the export plugin ships to players (inverse of clean_export EXCLUDED_DIRS).
SHIPPED_DIRS = ("Core", "Managers", "Scenes", "Skills", "Shaders", "Data")
# Authoring data and engine sidecars: present in the repository, never in the shipped pack.
EXCLUDED_DIRS = ("Data/xlsx",)
IGNORED_SUFFIXES = (".import", ".uid")

# Per-file ceilings, measured against this checkout: largest png 1.46 MB, ogg 1.53 MB, ttf 1.95 MB.
MAX_FILE_BYTES = {
    ".png": 2 * 1024 * 1024,
    ".webp": 1 * 1024 * 1024,
    ".jpg": 1 * 1024 * 1024,
    ".jpeg": 1 * 1024 * 1024,
    ".svg": 256 * 1024,
    ".ogg": 3 * 1024 * 1024,
    ".mp3": 3 * 1024 * 1024,
    ".wav": 1 * 1024 * 1024,
    ".ttf": 3 * 1024 * 1024,
    ".otf": 3 * 1024 * 1024,
}
# Largest shipped texture today is 1000x1520 px; 2048 is the ceiling for new art.
MAX_TEXTURE_EDGE = 2048
# Repo-relative paths allowed over MAX_TEXTURE_EDGE; empty, so a new entry needs a reason.
TEXTURE_EDGE_ALLOWLIST: frozenset[str] = frozenset()
# Raster textures whose edge is measured; an .svg is vector and bounded by MAX_FILE_BYTES.
TEXTURE_SUFFIXES = (".png", ".jpg", ".jpeg", ".webp")
# Authoring sources that belong in SpineSource/ or an art tool, never in a shipped directory.
BANNED_SOURCE_SUFFIXES = (".psd", ".aseprite", ".ase", ".kra", ".xcf", ".blend", ".clip", ".sai")
# Raster formats Godot imports that the gate cannot measure: convert to png, jpg or webp.
UNMEASURED_RASTER_SUFFIXES = (".bmp", ".tga", ".exr", ".hdr", ".dds")
# Total shipped payload today is ~9 MB; 48 MB leaves real headroom without being a rubber stamp.
MAX_TOTAL_BYTES = 48 * 1024 * 1024

PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
JPEG_START = b"\xff\xd8"
JPEG_SOF_MARKERS = (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF)
# PNG and WebP dims sit in the first bytes; a JPEG's SOF can follow any amount of metadata.
TEXTURE_HEADER_BYTES = 65536


def png_dimensions(data: bytes) -> tuple[int, int] | None:
    """Width and height from a PNG IHDR header, or None when the bytes are not a PNG."""
    if len(data) < 24 or data[:8] != PNG_SIGNATURE:
        return None
    width, height = struct.unpack(">II", data[16:24])
    return int(width), int(height)


def jpeg_dimensions(data: bytes) -> tuple[int, int] | None:
    """Width and height from a JPEG start-of-frame segment, or None when unreadable."""
    if len(data) < 4 or data[:2] != JPEG_START:
        return None
    index = 2
    while index + 9 <= len(data):
        if data[index] != 0xFF:
            index += 1
            continue
        marker = data[index + 1]
        if marker in JPEG_SOF_MARKERS:
            height, width = struct.unpack(">HH", data[index + 5:index + 9])
            return int(width), int(height)
        if marker == 0x01 or 0xD0 <= marker <= 0xD9:
            index += 2
            continue
        if index + 4 > len(data):
            return None
        length = struct.unpack(">H", data[index + 2:index + 4])[0]
        if length < 2:
            return None
        index += 2 + length
    return None


def webp_dimensions(data: bytes) -> tuple[int, int] | None:
    """Width and height from a WebP RIFF chunk header, or None when unreadable."""
    if len(data) < 30 or data[:4] != b"RIFF" or data[8:12] != b"WEBP":
        return None
    chunk = data[12:16]
    if chunk == b"VP8X":
        width = int.from_bytes(data[24:27], "little") + 1
        height = int.from_bytes(data[27:30], "little") + 1
        return width, height
    if chunk == b"VP8 ":
        width = int.from_bytes(data[26:28], "little") & 0x3FFF
        height = int.from_bytes(data[28:30], "little") & 0x3FFF
        return width, height
    if chunk == b"VP8L":
        bits = int.from_bytes(data[21:25], "little")
        return (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
    return None


def image_dimensions(path: pathlib.Path) -> tuple[int, int] | None:
    """Width and height of a raster texture, read from its header only; None when unreadable."""
    suffix = path.suffix.lower()
    with path.open("rb") as handle:
        head = handle.read(TEXTURE_HEADER_BYTES)
        if suffix in (".jpg", ".jpeg"):
            head += handle.read()
    if suffix == ".png":
        return png_dimensions(head)
    if suffix in (".jpg", ".jpeg"):
        return jpeg_dimensions(head)
    if suffix == ".webp":
        return webp_dimensions(head)
    return None



def _excluded(relative: str) -> bool:
    for prefix in EXCLUDED_DIRS:
        if relative == prefix or relative.startswith(prefix + "/"):
            return True
    return False


def _shipped_files(root: pathlib.Path) -> list[pathlib.Path]:
    found: list[pathlib.Path] = []
    for directory in SHIPPED_DIRS:
        base = root / directory
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*")):
            if not path.is_file():
                continue
            if path.suffix.lower() in IGNORED_SUFFIXES:
                continue
            relative = path.relative_to(root).as_posix()
            if _excluded(relative):
                continue
            found.append(path)
    return found


def _file_violations(root: pathlib.Path, path: pathlib.Path) -> list[str]:
    relative = path.relative_to(root).as_posix()
    suffix = path.suffix.lower()
    problems: list[str] = []
    if suffix in BANNED_SOURCE_SUFFIXES:
        return [f"{relative}: authoring source ({suffix}) is not allowed in a shipped directory"]
    if suffix in UNMEASURED_RASTER_SUFFIXES:
        problems.append(
            f"{relative}: {suffix[1:]} is not a budgeted texture format; ship png, jpg or webp"
        )
    size = path.stat().st_size
    limit = MAX_FILE_BYTES.get(suffix)
    if limit is not None and size > limit:
        problems.append(
            f"{relative}: {size / 1048576:.2f} MB exceeds the {limit / 1048576:.2f} MB {suffix} budget"
        )
    if suffix in TEXTURE_SUFFIXES:
        dimensions = image_dimensions(path)
        if dimensions is None:
            problems.append(f"{relative}: {suffix[1:].upper()} header is unreadable")
        elif max(dimensions) > MAX_TEXTURE_EDGE and relative not in TEXTURE_EDGE_ALLOWLIST:
            problems.append(
                f"{relative}: {dimensions[0]}x{dimensions[1]} exceeds the {MAX_TEXTURE_EDGE}px texture edge budget"
            )
    return problems


def _is_asset(suffix: str) -> bool:
    return suffix in MAX_FILE_BYTES or suffix in BANNED_SOURCE_SUFFIXES


def check_root(root: pathlib.Path) -> tuple[list[str], dict[str, object]]:
    """Every budget violation under the shipped directories, plus the measured summary."""
    violations: list[str] = []
    total_bytes = 0
    asset_files = 0
    largest = ("", 0)
    for path in _shipped_files(root):
        size = path.stat().st_size
        total_bytes += size
        if _is_asset(path.suffix.lower()):
            asset_files += 1
        if size > largest[1]:
            largest = (path.relative_to(root).as_posix(), size)
        violations.extend(_file_violations(root, path))
    if total_bytes > MAX_TOTAL_BYTES:
        violations.append(
            f"shipped assets total {total_bytes / 1048576:.2f} MB exceeds the "
            f"{MAX_TOTAL_BYTES / 1048576:.1f} MB budget"
        )
    if not any((root / directory).is_dir() for directory in SHIPPED_DIRS):
        violations.append(
            "no shipped directory exists under the root - the gate would pass on nothing"
        )
    summary: dict[str, object] = {
        "total_bytes": total_bytes,
        "total_mb": round(total_bytes / 1048576, 2),
        "total_budget_mb": round(MAX_TOTAL_BYTES / 1048576, 1),
        "asset_files": asset_files,
        "largest": {"path": largest[0], "bytes": largest[1]},
        "violations": violations,
    }
    return violations, summary


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Fail when a shipped asset or the total payload exceeds its budget."
    )
    parser.add_argument("--root", default=".", help="Repository root to scan (default: .).")
    parser.add_argument("--json", action="store_true", help="Print the summary as JSON.")
    args = parser.parse_args(argv)
    root = pathlib.Path(args.root).resolve()
    if not root.is_dir():
        print(f"asset-budget: not a directory: {root}", file=sys.stderr)
        return 2
    violations, summary = check_root(root)
    if args.json:
        print(json.dumps(summary, indent=2))
        return 1 if violations else 0
    if violations:
        for problem in violations:
            print(f"asset-budget: FAIL {problem}")
        print(f"asset-budget: {len(violations)} violation(s); fix the asset, not the budget.")
        return 1
    print(
        f"asset-budget: PASS - {summary['total_mb']} MB shipped assets across "
        f"{summary['asset_files']} asset files (budget {summary['total_budget_mb']} MB)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
