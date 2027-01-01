#!/usr/bin/env python3
"""Write the CycloneDX SBOM for the client release archives.

    python Tools/make_release_sbom.py --out dist/sbom.cdx.json

Why this exists: release_client.yml attests the archives with SLSA build provenance and binds this
SBOM to what they ship - the engine build (--godot-version, else project.godot's feature tag) and
the addons that survive Tools/sanitize_export.py's scrub, read from plugin.cfg, README.md or its
EXCLUDED_DIRS. The `serialNumber` is a deterministic urn:uuid actions/attest refuses without.

Exit codes: 0 written, 1 a source file was missing or unreadable, 2 bad command line.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import uuid

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
PACKAGE_SLUG = "hololive-the-prophecy"
FEATURE_VERSION = re.compile(r"^config/features=PackedStringArray\(([^)]*)\)", re.M)
DOTTED_VERSION = re.compile(r"[0-9]+\.[0-9]+(?:\.[0-9]+)?")
QUOTED_VALUE = re.compile(r'^([A-Za-z0-9_/]+)\s*=\s*"([^"]*)"', re.M)
README_VERSION = re.compile(r"\(v([0-9]+(?:\.[0-9]+)+)")


class SbomError(RuntimeError):
    """A source file the SBOM needs is missing or unreadable."""


def _excluded_dirs() -> frozenset[str]:
    """The addon directories sanitize_export.py strips from the export."""
    from sanitize_export import EXCLUDED_DIRS

    return frozenset(EXCLUDED_DIRS)


def project_info(root: pathlib.Path) -> tuple[str, str, str]:
    """(name, version, godot_version) from project.godot's [application] section."""
    path = root / "project.godot"
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as error:
        raise SbomError(f"cannot read {path}: {error}") from error
    parts = text.split("[application]", 1)
    if len(parts) != 2:
        raise SbomError(f"{path} has no [application] section")
    body = parts[1].split("\n[", 1)[0]
    name = re.search(r'^config/name="([^"]*)"', body, re.M)
    version = re.search(r'^config/version="([^"]*)"', body, re.M)
    features = FEATURE_VERSION.search(body)
    godot = DOTTED_VERSION.search(features.group(1)) if features else None
    if name is None or version is None or godot is None:
        raise SbomError("project.godot is missing config/name, config/version or config/features")
    return name.group(1), version.group(1), godot.group(0)


def _plugin_values(path: pathlib.Path) -> dict[str, str]:
    """The `key="value"` pairs of a plugin.cfg, keyed by their first occurrence."""
    try:
        text = path.read_text(encoding="utf-8")
    except OSError:
        return {}
    values: dict[str, str] = {}
    for key, value in QUOTED_VALUE.findall(text):
        values.setdefault(key, value)
    return values

def _addon_component(directory: pathlib.Path) -> dict:
    """One shipped addon as a CycloneDX library component."""
    cfg = _plugin_values(directory / "plugin.cfg")
    name = cfg.get("name") or directory.name
    version = cfg.get("version") or ""
    if not version:
        readme = directory / "README.md"
        if readme.is_file():
            match = README_VERSION.search(readme.read_text(encoding="utf-8", errors="replace"))
            if match:
                version = match.group(1)
    if not version:
        raise SbomError(f"{directory} has no version in plugin.cfg or README.md")
    slug = directory.name.replace("_", "-").lower()
    component: dict = {"type": "library", "name": name, "version": version}
    component["bom-ref"] = f"{slug}@{version}"
    component["purl"] = f"pkg:generic/{slug}@{version}"
    if cfg.get("author"):
        component["authors"] = [{"name": cfg["author"]}]
    if cfg.get("description"):
        component["description"] = cfg["description"]
    return component


def shipped_addons(root: pathlib.Path) -> list[dict]:
    """The addon directories a scrubbed export still carries, in directory-name order."""
    addons_dir = root / "addons"
    if not addons_dir.is_dir():
        raise SbomError(f"{addons_dir} is missing, so the SBOM cannot name the shipped addons")
    excluded = _excluded_dirs()
    components = []
    for directory in sorted(path for path in addons_dir.iterdir() if path.is_dir()):
        if f"addons/{directory.name}/" in excluded:
            continue
        components.append(_addon_component(directory))
    return components


def build_sbom(root: pathlib.Path, godot_version: str = "") -> dict:
    """The CycloneDX 1.5 document for the client release built from `root`."""
    name, version, project_version = project_info(root)
    godot_version = godot_version or project_version
    engine = {
        "type": "framework",
        "bom-ref": f"godot-engine@{godot_version}",
        "name": "Godot Engine",
        "version": godot_version,
        "purl": f"pkg:generic/godot-engine@{godot_version}",
        "licenses": [{"license": {"id": "MIT"}}],
    }
    components = [engine, *shipped_addons(root)]
    components.sort(
        key=lambda component: (
            str(component.get("type", "")),
            str(component.get("name", "")),
            str(component.get("version", "")),
        )
    )
    serial = uuid.uuid5(uuid.NAMESPACE_URL, json.dumps([name, version, components]))
    return {
        "bomFormat": "CycloneDX",
        "specVersion": "1.5",
        "serialNumber": f"urn:uuid:{serial}",
        "version": 1,
        "metadata": {
            "component": {
                "type": "application",
                "bom-ref": f"{PACKAGE_SLUG}@{version}",
                "name": name,
                "version": version,
                "purl": f"pkg:generic/{PACKAGE_SLUG}@{version}",
            }
        },
        "components": components,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", default=str(REPO_ROOT))
    parser.add_argument("--out", required=True)
    parser.add_argument("--godot-version", default="", help="the engine build the export installs")
    args = parser.parse_args(argv)
    try:
        document = build_sbom(pathlib.Path(args.root), args.godot_version)
    except SbomError as error:
        print(f"FAIL: {error}")
        return 1
    out = pathlib.Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes((json.dumps(document, indent=2, ensure_ascii=False) + "\n").encode("utf-8"))
    print(f"Wrote CycloneDX SBOM ({len(document['components'])} component(s)) to {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

