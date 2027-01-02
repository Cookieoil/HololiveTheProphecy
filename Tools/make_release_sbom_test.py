#!/usr/bin/env python3
"""Regression suite for Tools/make_release_sbom.py - the client release SBOM.

    python Tools/make_release_sbom_test.py

Why this exists: the SBOM is signed and published beside the release archives, so a wrong engine
version, a dev addon reported as shipped, or a non-deterministic document is an attestation about
something other than what a player downloads. The suite writes its own fixture tree, never opens a
socket, and pins both the mapping (project.godot / plugin.cfg -> components) and both refusal
directions (missing source, excluded addon).
"""

from __future__ import annotations

import contextlib
import io
import json
import pathlib
import re
import shutil
import tempfile

import make_release_sbom as sbom

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
WORK = pathlib.Path(tempfile.mkdtemp(prefix="make-release-sbom-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def write(path: pathlib.Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def fixture(name: str, godot: str = "") -> pathlib.Path:
    root = WORK / name
    features = godot or 'PackedStringArray("4.8", "GL Compatibility")'
    write(
        root / "project.godot",
        "[application]\n"
        'config/name="Hololive: The Prophecy"\n'
        'config/version="0.1.0"\n'
        f"config/features={features}\n",
    )
    write(
        root / "addons" / "controller_icons" / "plugin.cfg",
        '[plugin]\nname="Controller Icons"\nauthor="rsubtil"\nversion="3.1.8"\n',
    )
    write(
        root / "addons" / "godotsteam" / "godotsteam.gdextension",
        '[configuration]\ncompatibility_minimum = "4.4"\n',
    )
    write(
        root / "addons" / "godotsteam" / "README.md",
        "# GodotSteam (GDExtension)\n\nBuilt from godotsteam (v4.24, branch `godot4`).\n",
    )
    write(root / "addons" / "gdUnit4" / "plugin.cfg", '[plugin]\nname="gdUnit4"\nversion="6.0.0"\n')
    write(
        root / "addons" / "clean_export" / "plugin.cfg",
        '[plugin]\nname="Clean Export"\nversion="1.0"\n',
    )
    return root


check(
    "project_info reads the name, version and engine version from project.godot",
    sbom.project_info(fixture("project")) == ("Hololive: The Prophecy", "0.1.0", "4.8"),
)
try:
    sbom.project_info(WORK / "missing-project")
except sbom.SbomError:
    check("project_info refuses a root with no project.godot", True)
else:
    check("project_info refuses a root with no project.godot", False, "no SbomError")

bad_features = fixture("bad-features", godot='"GL Compatibility"')
try:
    sbom.project_info(bad_features)
except sbom.SbomError:
    check("project_info refuses a project.godot with no engine version", True)
else:
    check("project_info refuses a project.godot with no engine version", False, "no SbomError")

# REGRESSION: `config/tags` carries its own PackedStringArray, so an unanchored search reads it.
tagged = WORK / "tagged-features"
write(
    tagged / "project.godot",
    "[application]\n"
    'config/name="Hololive: The Prophecy"\n'
    'config/version="0.1.0"\n'
    'config/tags=PackedStringArray("2.5d")\n'
    'config/features=PackedStringArray("4.8.1", "GL Compatibility")\n',
)
check(
    "project_info reads the engine version from config/features, never from config/tags",
    sbom.project_info(tagged) == ("Hololive: The Prophecy", "0.1.0", "4.8.1"),
)
check(
    "build_sbom attests the engine version the export installed when the caller supplies it",
    sbom.build_sbom(fixture("engine-arg"), "4.8.2")["components"][0]["version"] == "4.8.2",
)
try:
    sbom.build_sbom(fixture("engine-blank"), "  ")
except sbom.SbomError:
    check("a blank --godot-version fails instead of falling back to the feature tag", True)
else:
    check("a blank --godot-version fails instead of falling back to the feature tag", False)

addonless = WORK / "no-addons"
write(
    addonless / "project.godot",
    "[application]\n"
    'config/name="Hololive: The Prophecy"\n'
    'config/version="0.1.0"\n'
    'config/features=PackedStringArray("4.8", "GL Compatibility")\n',
)
try:
    sbom.build_sbom(addonless)
except sbom.SbomError:
    check("a root with no addons/ directory fails instead of attesting an engine-only SBOM", True)
else:
    check("a root with no addons/ directory fails instead of attesting an engine-only SBOM", False)

unversioned = fixture("unversioned-addon")
write(unversioned / "addons" / "mystery" / "plugin.cfg", '[plugin]\nname="Mystery"\n')
try:
    sbom.build_sbom(unversioned)
except sbom.SbomError:
    check("a shipped addon with no resolvable version fails the run", True)
else:
    check("a shipped addon with no resolvable version fails the run", False)

unreadable = fixture("unreadable-addon")
(unreadable / "addons" / "mystery" / "plugin.cfg").mkdir(parents=True)
write(unreadable / "addons" / "mystery" / "README.md", "# Mystery (v1.2)\n")
try:
    sbom.build_sbom(unreadable)
except sbom.SbomError:
    check("a shipped addon with an unreadable plugin.cfg fails instead of using fallbacks", True)
else:
    check("a shipped addon with an unreadable plugin.cfg fails instead of using fallbacks", False)

document = sbom.build_sbom(fixture("document"))
names = {component["name"] for component in document["components"]}
check(
    "build_sbom writes a CycloneDX 1.5 document for the application component",
    document["bomFormat"] == "CycloneDX"
    and document["specVersion"] == "1.5"
    and document["version"] == 1
    and document["metadata"]["component"]["name"] == "Hololive: The Prophecy"
    and document["metadata"]["component"]["version"] == "0.1.0"
    and document["metadata"]["component"]["purl"] == "pkg:generic/hololive-the-prophecy@0.1.0",
    f"{document['metadata']}",
)
serial_number = document.get("serialNumber", "")
check(
    "the document carries the urn:uuid serialNumber actions/attest requires",
    isinstance(serial_number, str)
    and re.fullmatch(
        r"urn:uuid:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", serial_number
    )
    is not None,
    f"{serial_number!r}",
)
same_tree = sbom.build_sbom(fixture("serial-same"))
extra_addons = fixture("serial-extra")
write(
    extra_addons / "addons" / "extra_addon" / "plugin.cfg",
    '[plugin]\nname="Extra Addon"\nversion="1.0"\n',
)
check(
    "the serialNumber repeats for an identical component set and changes when one moves",
    same_tree["serialNumber"] == serial_number
    and sbom.build_sbom(extra_addons)["serialNumber"] != serial_number,
    f"{same_tree['serialNumber']} vs {serial_number}",
)
engine = next(
    (component for component in document["components"] if component["name"] == "Godot Engine"),
    {},
)
check(
    "the Godot Engine component carries the export templates' engine version and its MIT license",
    engine.get("version") == "4.8"
    and engine.get("type") == "framework"
    and engine.get("purl") == "pkg:generic/godot-engine@4.8"
    and engine.get("licenses") == [{"license": {"id": "MIT"}}],
    f"{engine}",
)
controller = next(
    (component for component in document["components"] if component["name"] == "Controller Icons"),
    {},
)
check(
    "a shipped addon's plugin.cfg becomes a versioned library component",
    controller.get("version") == "3.1.8"
    and controller.get("purl") == "pkg:generic/controller-icons@3.1.8"
    and controller.get("author") == "rsubtil",
    f"{controller}",
)
steam = next(
    (component for component in document["components"] if component["name"] == "godotsteam"),
    {},
)
check(
    "a GDExtension with no plugin.cfg takes its version from its README",
    steam.get("version") == "4.24" and steam.get("purl") == "pkg:generic/godotsteam@4.24",
    f"{steam}",
)
check(
    "the scrubber's excluded addons are never reported as shipped components",
    "gdUnit4" not in names
    and "Clean Export" not in names
    and names == {"Godot Engine", "Controller Icons", "godotsteam"},
    f"{sorted(names)}",
)

check(
    "components are sorted deterministically",
    document["components"]
    == sorted(
        document["components"],
        key=lambda component: (
            str(component.get("type", "")),
            str(component.get("name", "")),
            str(component.get("version", "")),
        ),
    ),
)

out = WORK / "dist" / "sbom.cdx.json"
with contextlib.redirect_stdout(io.StringIO()):
    status = sbom.main(["--root", str(fixture("cli")), "--out", str(out)])
first_bytes = out.read_bytes() if out.is_file() else b""
with contextlib.redirect_stdout(io.StringIO()):
    again = sbom.main(["--root", str(fixture("cli")), "--out", str(out)])
check(
    "the CLI writes a stable, parseable SBOM with a trailing newline",
    status == 0
    and again == 0
    and first_bytes.endswith(b"\n")
    and out.read_bytes() == first_bytes
    and json.loads(first_bytes.decode("utf-8"))["bomFormat"] == "CycloneDX",
    f"status={status} again={again} bytes={len(first_bytes)}",
)

with contextlib.redirect_stdout(io.StringIO()) as output:
    missing_status = sbom.main(["--root", str(WORK / "nowhere"), "--out", str(out)])
check(
    "the CLI exits 1 and names the failure when project.godot cannot be read",
    missing_status == 1 and "FAIL:" in output.getvalue(),
    output.getvalue()[-200:],
)

real = sbom.build_sbom(REPO_ROOT)
real_names = {component["name"] for component in real["components"]}
check(
    "the real repository's SBOM carries the engine and the shipped addons but no dev tools",
    any(component["name"] == "Godot Engine" for component in real["components"])
    and "Controller Icons" in real_names
    and "Dialogue Manager" in real_names
    and "godotsteam" in real_names
    and not real_names & {"gdUnit4", "Clean Export", "GodotSize", "Kanban Tasks"},
    f"{sorted(real_names)}",
)
check(
    "every real component is attested with a version and a purl that names it",
    all(
        component.get("version") and component.get("purl", "").endswith("@" + component["version"])
        for component in real["components"]
    ),
    f"{[(component['name'], component.get('version')) for component in real['components']]}",
)

shutil.rmtree(WORK, ignore_errors=True)
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)

