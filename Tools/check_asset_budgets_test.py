#!/usr/bin/env python3
"""Regression suite for Tools/check_asset_budgets.py - the shipped-asset budget gate.

    python Tools/check_asset_budgets_test.py

Why this exists: the gate is the only thing between a 4096 px portrait or an authoring .psd
and the pack a player downloads, so both ways it can be wrong are pinned: a budget that is
too lax passes the asset it exists to stop, and one that is too eager reddens a legal tree
and teaches the reader to ignore it. The PNG header reader is pinned separately because a
dimension misread silently turns the texture-edge check into a no-op.
"""

from __future__ import annotations

import pathlib
import shutil
import struct
import tempfile

import check_asset_budgets as budgets

WORK = pathlib.Path(tempfile.mkdtemp(prefix="asset-budgets-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def png_header(width: int, height: int) -> bytes:
    header = bytearray(budgets.PNG_SIGNATURE)
    header += struct.pack(">I", 13) + b"IHDR" + struct.pack(">II", width, height)
    header += bytes(8)
    return bytes(header)


def jpeg_header(width: int, height: int) -> bytes:
    app0 = b"\xff\xe0" + struct.pack(">H", 16) + b"JFIF\x00" + bytes(9)
    sof = b"\xff\xc0" + struct.pack(">HBHHB", 11, 8, height, width, 1) + b"\x01\x11\x00"
    return b"\xff\xd8" + app0 + sof


def jpeg_with_metadata(width: int, height: int) -> bytes:
    app1 = b"\xff\xe1" + struct.pack(">H", 65535) + bytes(65533)
    return b"\xff\xd8" + app1 + app1 + jpeg_header(width, height)[2:]


def webp_header(width: int, height: int) -> bytes:
    body = b"VP8X" + struct.pack("<I", 10) + bytes(4)
    body += (width - 1).to_bytes(3, "little") + (height - 1).to_bytes(3, "little")
    return (b"RIFF" + struct.pack("<I", 4 + len(body)) + b"WEBP" + body).ljust(30, b"\x00")


def fixture(name: str, files: dict[str, bytes]) -> pathlib.Path:
    root = WORK / name
    for relative, data in files.items():
        path = root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    return root


# header parsing
check("png dimensions read the IHDR width and height",
      budgets.png_dimensions(png_header(1000, 1520)) == (1000, 1520),
      str(budgets.png_dimensions(png_header(1000, 1520))))
check("a non-PNG header reads as None rather than a bogus size",
      budgets.png_dimensions(b"not a png at all, just filler bytes") is None)
check("jpeg dimensions read the SOF segment",
      budgets.jpeg_dimensions(jpeg_header(3000, 1000)) == (3000, 1000),
      str(budgets.jpeg_dimensions(jpeg_header(3000, 1000))))
check("a non-JPEG header reads as None rather than a bogus size",
      budgets.jpeg_dimensions(b"not a jpeg at all") is None)
check("a JPEG whose SOF sits past 64 KB of metadata still reads its size",
      budgets.jpeg_dimensions(jpeg_with_metadata(3000, 1000)) == (3000, 1000),
      str(budgets.jpeg_dimensions(jpeg_with_metadata(3000, 1000))))
check("webp dimensions read the VP8X canvas",
      budgets.webp_dimensions(webp_header(3000, 1000)) == (3000, 1000),
      str(budgets.webp_dimensions(webp_header(3000, 1000))))
check("a non-WebP header reads as None rather than a bogus size",
      budgets.webp_dimensions(b"not a webp at all") is None)

# a clean tree passes
clean = fixture("clean", {
    "Scenes/Textures/unit.png": png_header(512, 512),
    "Data/Audio/theme.ogg": b"OggS" + b"\x00" * 1024,
    "Data/Fonts/body.ttf": b"\x00" * 1024,
    "Core/Card.gd": b"extends RefCounted\n",
    "Data/xlsx/workbook.png": png_header(4096, 4096),
})
violations, summary = budgets.check_root(clean)
check("a clean shipped tree has no violations", violations == [], str(violations))
expected_clean = len(png_header(512, 512)) + 1028 + 1024 + len(b"extends RefCounted\n")
check("excluded authoring data is not counted in the payload",
      summary["total_bytes"] == expected_clean, str(summary))

# per-file size ceiling
oversized = fixture("oversized", {
    "Scenes/Textures/huge.png": png_header(512, 512) + b"\x00" * budgets.MAX_FILE_BYTES[".png"],
})
violations, _ = budgets.check_root(oversized)
check("an oversized PNG is named with its measured size",
      any("Scenes/Textures/huge.png" in v and "exceeds the" in v for v in violations),
      str(violations))

# texture edge ceiling and the allowlist
wide = fixture("wide", {"Scenes/Textures/portrait.png": png_header(3000, 1000)})
violations, _ = budgets.check_root(wide)
check("a texture over the edge budget fails",
      any("3000x1000" in v and str(budgets.MAX_TEXTURE_EDGE) in v for v in violations),
      str(violations))
wide_jpeg = fixture("wide-jpeg", {"Scenes/Textures/portrait.jpg": jpeg_header(3000, 1000)})
violations, _ = budgets.check_root(wide_jpeg)
check("an oversized JPEG texture fails the edge budget",
      any("3000x1000" in v for v in violations), str(violations))
wide_webp = fixture("wide-webp", {"Scenes/Textures/portrait.webp": webp_header(3000, 1000)})
violations, _ = budgets.check_root(wide_webp)
check("an oversized WebP texture fails the edge budget",
      any("3000x1000" in v for v in violations), str(violations))
heavy_jpeg = fixture("heavy-jpeg", {"Scenes/Textures/heavy.jpg": jpeg_with_metadata(3000, 1000)})
violations, _ = budgets.check_root(heavy_jpeg)
check("a JPEG with more than 64 KB of metadata is measured, not called unreadable",
      any("3000x1000" in v for v in violations) and not any("unreadable" in v for v in violations),
      str(violations))
original_allowlist = budgets.TEXTURE_EDGE_ALLOWLIST
budgets.TEXTURE_EDGE_ALLOWLIST = frozenset({"Scenes/Textures/portrait.png"})
try:
    allowed_violations, _ = budgets.check_root(wide)
finally:
    budgets.TEXTURE_EDGE_ALLOWLIST = original_allowlist
check("an allowlisted path passes the edge check",
      allowed_violations == [], str(allowed_violations))
budgets.TEXTURE_EDGE_ALLOWLIST = frozenset({"Scenes/Textures/other.png"})
try:
    still_bad, _ = budgets.check_root(wide)
finally:
    budgets.TEXTURE_EDGE_ALLOWLIST = original_allowlist
check("an allowlist entry only excuses the path it names",
      any("3000x1000" in v for v in still_bad), str(still_bad))

# banned authoring source
authoring = fixture("authoring", {"Scenes/Art/source.psd": b"8BPS" + b"\x00" * 64})
violations, _ = budgets.check_root(authoring)
check("an authoring source in a shipped directory fails",
      any("source.psd" in v and "authoring source" in v for v in violations),
      str(violations))
unmeasured = fixture("unmeasured", {"Scenes/Textures/raw.tga": b"\x00" * 64})
violations, _ = budgets.check_root(unmeasured)
check("an unbudgeted raster format fails instead of bypassing the size and edge checks",
      any("raw.tga" in v and "budgeted texture format" in v for v in violations), str(violations))

# unreadable png header
broken = fixture("broken", {"Scenes/Textures/broken.png": b"not a png header at all!!"})
violations, _ = budgets.check_root(broken)
check("an unreadable PNG header fails instead of skipping the edge check",
      any("broken.png" in v and "header is unreadable" in v for v in violations),
      str(violations))

# total payload ceiling: a per-file-legal .ogg over a temporary 1 KB total ceiling
empty = fixture("empty", {"README.md": b"no shipped directories here\n"})
violations, _ = budgets.check_root(empty)
check("a tree with no shipped directory fails instead of passing on nothing",
      any("no shipped directory" in v for v in violations), str(violations))

root = WORK / "payload"
(root / "Data").mkdir(parents=True)
(root / "Data" / "big.ogg").write_bytes(b"\x00" * 2048)
original_total_budget = budgets.MAX_TOTAL_BYTES
budgets.MAX_TOTAL_BYTES = 1024
try:
    violations, _ = budgets.check_root(root)
finally:
    budgets.MAX_TOTAL_BYTES = original_total_budget
check("the total payload rule fires past its ceiling",
      any("shipped assets total" in v for v in violations), str(violations))
check("a per-file-legal asset stays quiet when only the total budget is exceeded",
      not any("big.ogg" in v for v in violations), str(violations))

# CLI exit codes
code = budgets.main(["--root", str(clean)])
check("CLI exits 0 on a clean tree", code == 0, str(code))
code = budgets.main(["--root", str(oversized)])
check("CLI exits 1 on a violation", code == 1, str(code))
code = budgets.main(["--root", str(WORK / "missing-root")])
check("CLI exits 2 on a missing root", code == 2, str(code))

# the real repository is inside its budgets
repo_root = pathlib.Path(__file__).resolve().parent.parent
real_violations, _ = budgets.check_root(repo_root)
check("this checkout passes its own asset budgets", real_violations == [], str(real_violations))


# summary
shutil.rmtree(WORK, ignore_errors=True)
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
