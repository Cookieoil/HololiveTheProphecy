#!/usr/bin/env python3
"""Regression suite for Tools/sanitize_export.py - the export scrubber and auditor.

    python Tools/sanitize_export_test.py

Why this exists: the scrubber edits a finished binary pack that the game and wiki builders
both load, so a wrong offset, hash or metadata rewrite produces a pack that either crashes
on boot or silently keeps the leak it was meant to remove. Every unit is pinned first, then
a synthetic pack is scrubbed and audited end to end (standalone and embedded), and the
repository's own shipped scripts and catalogs are checked against the real rules.

Standard library only, like every other suite in Tools/.
"""

from __future__ import annotations

import contextlib
import io
import os
import pathlib
import re
import shutil
import stat
import struct
import tempfile
import zipfile

import localization
import sanitize_export as se

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
WORK = pathlib.Path(tempfile.mkdtemp(prefix="sanitize-export-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def ecfg(entries: list[tuple[str, bytes]]) -> bytes:
    body = bytearray(b"ECFG" + struct.pack("<I", len(entries)))
    for key, value in entries:
        key_bytes = key.encode("utf-8")
        body += struct.pack("<I", len(key_bytes)) + key_bytes
        body += struct.pack("<I", len(value)) + value
    return bytes(body)


def class_cache(paths: list[str]) -> str:
    blocks = []
    for index, path in enumerate(paths):
        blocks.append(
            '{\n"base": &"RefCounted",\n'
            f'"class": &"C{index}",\n"icon": "",\n"is_abstract": false,\n'
            f'"is_tool": false,\n"language": &"GDScript",\n"path": "{path}"\n}}'
        )
    return "list=[" + ", ".join(blocks) + "]\n"


def uid_cache(paths: list[str]) -> bytes:
    out = bytearray(struct.pack("<I", len(paths)))
    for index, path in enumerate(paths, start=1):
        raw = path.encode("utf-8")
        out += struct.pack("<QI", index, len(raw)) + raw
    return bytes(out)


def pack_with(entries: list[se.PckEntry]) -> se.Pck:
    return se.Pck(4, 4, 8, 0, se.PACK_REL_FILEBASE, entries)


def zip_fixture(
    path: pathlib.Path,
    members: list[tuple[str, bytes]],
    executable: tuple[str, ...] = (),
    stored: tuple[str, ...] = (),
) -> None:
    with zipfile.ZipFile(path, "w") as archive:
        for name, data in members:
            info = zipfile.ZipInfo(name, date_time=(2025, 1, 1, 0, 0, 0))
            info.external_attr = (0o100755 if name in executable else 0o100644) << 16
            info.compress_type = zipfile.ZIP_STORED if name in stored else zipfile.ZIP_DEFLATED
            archive.writestr(info, data)


def embedded_pack_bytes(prefix_bytes: bytes, pack_bytes: bytes) -> bytes:
    pad = (8 - (len(pack_bytes) + 12) % 8) % 8
    body = pack_bytes + b"\x00" * pad
    return prefix_bytes + body + struct.pack("<Q", len(body)) + b"GDPC"


def pe_embedded_bytes(pack_bytes: bytes, file_alignment: int = 0) -> bytes:
    """A minimal PE whose ``pck`` section header matches the embedded pack size, like Godot writes."""
    pad = (8 - (len(pack_bytes) + 12) % 8) % 8
    body = pack_bytes + b"\x00" * pad
    optional = bytearray()
    if file_alignment:
        optional = bytearray(0xF0)
        struct.pack_into("<H", optional, 0, 0x20B)
        struct.pack_into("<I", optional, 32, 0x1000)
        struct.pack_into("<I", optional, 36, file_alignment)
    prefix = bytearray(b"MZ" + b"\x00" * (0x40 - 2))
    struct.pack_into("<I", prefix, 0x3C, 0x40)
    prefix += b"PE\x00\x00" + struct.pack("<HHIIIHH", 0x8664, 1, 0, 0, 0, len(optional), 0)
    prefix += optional
    section = bytearray(40)
    section[:8] = b"pck\x00\x00\x00\x00\x00"
    struct.pack_into("<IIII", section, 8, 8, 0x1000, len(body) + 12, len(prefix) + 40)
    prefix += section
    return bytes(prefix) + body + struct.pack("<Q", len(body)) + b"GDPC"


# exclusion rules
for relative in (
    "Tools/export_xlsx_to_json.gd",
    "GDTest/CardTest.gd",
    "Trash/thing.png",
    "addons/gdUnit4/plugin.gd",
    "addons/clean_export/export_plugin.gd",
    "Data/xlsx/game_data.xlsx.import",
    "Data/Localization/ui_strings.json",
    "Data/Audio/Debug/README.md",
    "addons/kanban_tasks/data/board.gd",
    "addons/graph.mmd",
    ".githooks/pre-commit",
    ".vscode/settings.json",
    ".ruff_cache/tool.py",
    ".venv/Lib/site.py",
):
    check(f"{relative} is excluded", se.is_excluded(relative))
for relative in (
    "Core/Card.gd",
    "addons/dialogue_manager/dialogue_manager.gd",
    "addons/controller_icons/ControllerIcons.gd",
    "Data/json/features.json",
    "Data/Localization/en.po",
    "Shaders/ColorblindFilter.gdshader",
):
    check(f"{relative} ships", not se.is_excluded(relative))

plugin_source = (REPO_ROOT / "addons/clean_export/export_plugin.gd").read_text(encoding="utf-8")


def plugin_constant(name: str) -> list[str]:
    block = re.search(rf"const {name}[^=]*=\s*\[(.*?)\]", plugin_source, re.S)
    return re.findall(r'"([^"]*)"', block.group(1)) if block else []


plugin_dirs = plugin_constant("EXCLUDED_DIRS")
plugin_files = plugin_constant("EXCLUDED_FILES")
plugin_suffixes = plugin_constant("EXCLUDED_SUFFIXES")
check(
    "export plugin exclusion dirs match the scrubber",
    tuple(plugin_dirs) == se.EXCLUDED_DIRS,
    str(plugin_dirs),
)
check(
    "export plugin exclusion files match the scrubber",
    set(plugin_files) == se.EXCLUDED_FILES and len(plugin_files) == len(se.EXCLUDED_FILES),
    str(plugin_files),
)
check(
    "export plugin exclusion suffixes match the scrubber",
    tuple(plugin_suffixes) == se.EXCLUDED_SUFFIXES,
    str(plugin_suffixes),
)



# text sanitizers
shader_input = (
    'shader_type canvas_item;\n'
    '// top comment\n'
    'uniform vec3 tint : source_color = vec3(1.0);\n'
    '/* block\n'
    '   comment */\n'
    'const string url = "http://keep//me";\n'
    'void fragment() {\n'
    '    COLOR = vec4(tint, 1.0); // trailing comment\n'
    '}\n'
)
shader_out = se.sanitize_shader(shader_input)
check("shader line comments are removed", "top comment" not in shader_out and "trailing" not in shader_out, shader_out)
check("shader block comments are removed", "block" not in shader_out, shader_out)
check("shader code survives", "uniform vec3 tint" in shader_out and "COLOR = vec4" in shader_out, shader_out)
check("shader string literals keep slashes", '"http://keep//me"' in shader_out, shader_out)
check("shader scanner ignores slashes inside strings", not se.shader_has_comment('shader_type canvas_item;\nconst string url = "http://keep//me";\n'))
check("shader scanner sees line comments", se.shader_has_comment("shader_type canvas_item; // note\n"))
check("shader scanner sees block comments", se.shader_has_comment("shader_type canvas_item;\n/* note */\n"))
inline_shader = se.sanitize_shader("shader_type canvas_item;\nfloat/*note*/x = 1.0;\n")
check("inline block comments leave a token boundary", "float x = 1.0;" in inline_shader, inline_shader)

po_input = (
    "# Hololive: The Prophecy localization catalog.\n"
    "# Generated by Tools/extract_localization.py\n"
    'msgid ""\nmsgstr ""\n"Language: en\\n"\n\n'
    "#. Skill striker_1.\n"
    "#: Data/json/skills.json\n"
    "#, fuzzy\n"
    'msgctxt "skill.striker_1.desc"\n'
    'msgid "Deal [Value] damage."\n'
    'msgstr "Deal [Value] damage!"\n\n'
    'msgctxt "skill.healer_1.name"\n'
    'msgid "Soothing Light"\n'
    'msgstr ""\n'
)
po_out = se.sanitize_po(po_input)
check("catalog generator header is removed", "extract_localization" not in po_out, po_out)
check("catalog translator notes are removed", "#." not in po_out and "#:" not in po_out, po_out)
check("catalog fuzzy flag survives", "#, fuzzy" in po_out, po_out)
check("catalog entries survive", "Deal [Value] damage!" in po_out and "Soothing Light" in po_out, po_out)
before_entries = localization.skeleton(localization.parse_po(po_input))
after_entries = localization.skeleton(localization.parse_po(po_out))
check("catalog keeps the same key/source skeleton", before_entries == after_entries, str(after_entries))
check("catalog keeps the fuzzy marking", "fuzzy" in localization.parse_po(po_out)[0]["flags"], str(localization.parse_po(po_out)))
check("catalog hygiene is idempotent", se.sanitize_po(po_out) == po_out, se.sanitize_po(po_out))

features_input = (REPO_ROOT / "Data/json/features.json").read_text(encoding="utf-8")
features_out = se.sanitize_features_json(features_input)
check("feature description prose is replaced", '"description": "-"' in features_out, features_out[:200])
check("feature rollout numbers survive", '"rollout_percent": 25' in features_out, features_out[:400])
check("feature canary prose is replaced", '"canary": "-"' in features_out, features_out[:400])
check("feature output has no internal marker", se.SUSPICIOUS.search(features_out) is None, str(se.SUSPICIOUS.search(features_out)))
check("feature output is valid JSON", isinstance(__import__("json").loads(features_out), dict))
check("feature hygiene is idempotent", se.sanitize_features_json(features_out) == features_out)
try:
    se.sanitize_features_json("{not json")
    malformed_features_raised = False
except se.PckError:
    malformed_features_raised = True
check("malformed feature flags raise a pack error", malformed_features_raised)

resource_input = "; header comment mentioning Tools/gen_ui_theme.gd\n[gd_resource format=3]\n\n[node name=\"A\" type=\"Node\"]\n"
resource_out = se.sanitize_text_resource(resource_input)
check("text resource comments are removed", "gen_ui_theme" not in resource_out and "[gd_resource" in resource_out, resource_out)

# metadata units
binary_in = ecfg([
    ("application/config/name", b"\x00" * 4),
    ("editor_plugins/enabled", b"\x00" * 4),
    ("file_customization/folder_colors", b"\x00" * 4),
    ("debug/gdscript/warnings/directory_rules", b"\x00" * 4),
])
binary_out, removed_keys = se.sanitize_project_binary(binary_in)
check(
    "project.binary drops editor keys",
    sorted(removed_keys) == [
        "debug/gdscript/warnings/directory_rules",
        "editor_plugins/enabled",
        "file_customization/folder_colors",
    ],
    str(removed_keys),
)
check("project.binary keeps runtime keys", se.project_binary_keys(binary_out) == ["application/config/name"], str(se.project_binary_keys(binary_out)))
check("project.binary hygiene is idempotent", se.sanitize_project_binary(binary_out) == (binary_out, []))
truncated_binary_raised = False
try:
    se.sanitize_project_binary(binary_in[:10])
except se.PckError:
    truncated_binary_raised = True
check("truncated project.binary raises a pack error", truncated_binary_raised)
truncated_keys_raised = False
try:
    se.project_binary_keys(b"ECFG\x01\x00\x00\x00\x05\x00\x00\x00ab")
except se.PckError:
    truncated_keys_raised = True
check("truncated project.binary key list raises a pack error", truncated_keys_raised)

cache_text = class_cache(["res://Core/Card.gd", "res://GDTest/LeakTest.gd"])
cache_out, cache_removed = se.sanitize_class_cache(cache_text, {"Core/Card.gd.remap", "Core/Card.gdc"})
check("class cache drops unexported classes", cache_removed == 1 and "GDTest" not in cache_out and "Core/Card.gd" in cache_out, cache_out)
check("class cache hygiene is idempotent", se.sanitize_class_cache(cache_out, {"Core/Card.gd.remap", "Core/Card.gdc"}) == (cache_out, 0))

uids_in = uid_cache(["res://Core/Card.gd", "res://Tools/leak.gd", "res://Data/Audio/ding.ogg"])
uids_out, uids_removed = se.sanitize_uid_cache(uids_in, {"Core/Card.gd.remap", "Core/Card.gdc", "Data/Audio/ding.ogg.import"})
check("uid cache drops unexported paths", uids_removed == 1 and b"Tools/leak.gd" not in uids_out and b"Core/Card.gd" in uids_out, str(uids_removed))
try:
    se.sanitize_uid_cache(b"\x01\x00\x00\x00" + b"\x00" * 5, set())
    truncated_uid_raised = False
except se.PckError:
    truncated_uid_raised = True
check("truncated UID cache raises a pack error", truncated_uid_raised)
try:
    se.sanitize_uid_cache(
        uids_in + b"\x00",
        {"Core/Card.gd.remap", "Core/Card.gdc", "Data/Audio/ding.ogg.import"},
    )
    trailing_uid_raised = False
except se.PckError:
    trailing_uid_raised = True
check("UID cache with trailing bytes raises a pack error", trailing_uid_raised)

ext_in = "res://bin/spine.gdextension\nres://addons/gdUnit4/plugin.gd\n"
ext_out, ext_removed = se.sanitize_extension_list(ext_in, {"bin/spine.gdextension"})
check("extension list drops excluded entries", ext_removed == 1 and "gdUnit4" not in ext_out and "spine" in ext_out, ext_out)


# synthetic pack
synthetic_entries = [
    se.PckEntry("Core/Card.gd.remap", b'[remap]\n\npath="res://Core/Card.gdc"\n'),
    se.PckEntry("Core/Card.gdc", b"GDSC\x00\x00\x00\x00"),
    se.PckEntry("Tools/leak.gd", b"extends RefCounted\n# leak\n"),
    se.PckEntry("GDTest/LeakTest.gd", b"extends GdUnitTestSuite\n"),
    se.PckEntry("Trash/old.png.import", b'[remap]\npath="res://.godot/imported/old.png-abc.ctex"\n'),
    se.PckEntry("Scenes/Thing.tscn.remap", b'[remap]\n\npath="res://.godot/exported/133/export-abc-Thing.scn"\n'),
    se.PckEntry(".godot/exported/133/export-abc-Thing.scn", b"RSRC"),
    se.PckEntry(".godot/exported/133/export-def-Leak.scn", b"RSRC"),
    se.PckEntry("Data/Audio/ding.ogg.import", b'[remap]\npath="res://.godot/imported/ding.ogg-abc.oggvorbisstr"\n'),
    se.PckEntry(".godot/imported/ding.ogg-abc.oggvorbisstr", b"OggS"),
    se.PckEntry(".godot/imported/leak.png-abc.ctex", b"CTEX"),
    se.PckEntry("Data/Localization/en.po", b'# Generated by Tools/extract_localization.py\nmsgctxt "k"\nmsgid "Hello"\nmsgstr "Hello!"\n'),
    se.PckEntry("Data/Localization/ui_strings.json", b'{"_comment": "Tools/extract_localization.py"}'),
    se.PckEntry("Data/json/features.json", b'{"flags": {"x": {"enabled": true, "rollout_percent": 100, "description": "Tools/ prose."}}}'),
    se.PckEntry("Shaders/A.gdshader", b'shader_type canvas_item;\n// comment\nvoid fragment() {}\n'),
    se.PckEntry(".godot/global_script_class_cache.cfg", class_cache(["res://Core/Card.gd", "res://GDTest/LeakTest.gd"]).encode("utf-8")),
    se.PckEntry(".godot/uid_cache.bin", uid_cache(["res://Core/Card.gd", "res://Tools/leak.gd", "res://Data/Audio/ding.ogg", "res://Scenes/Thing.tscn"])),
    se.PckEntry(".godot/extension_list.cfg", b"res://bin/spine.gdextension\n"),
    se.PckEntry("bin/spine.gdextension", b"[configuration]\n"),
    se.PckEntry("project.binary", binary_in),
]
raw_pack = se.build_pck(pack_with(synthetic_entries))
rebuilt = se.parse_pck(raw_pack)
check("pck round-trip keeps the version", rebuilt.version == 4 and rebuilt.ver_major == 4, f"{rebuilt.version}")
check("pck round-trip keeps every entry", {e.path for e in rebuilt.entries} == {e.path for e in synthetic_entries})
check("pck round-trip keeps every byte", all(next(b.data for b in rebuilt.entries if b.path == a.path) == a.data for a in synthetic_entries))
file_base = struct.unpack_from("<Q", raw_pack, 24)[0]
dir_offset = struct.unpack_from("<Q", raw_pack, 32)[0]
check("pck header offsets are 16-byte aligned", file_base % 16 == 0 and dir_offset % 16 == 0, f"{file_base}/{dir_offset}")
sanitize_source = (REPO_ROOT / "Tools" / "sanitize_export.py").read_text(encoding="utf-8")
check(
    "build_pck computes the PCK md5 checksum with usedforsecurity=False",
    "hashlib.md5(entry.data, usedforsecurity=False)" in sanitize_source,
)
for label, corrupt in (
    ("pack header", raw_pack[:30]),
    ("pack directory", raw_pack[:dir_offset + 2]),
    ("pack directory record", raw_pack[:-2]),
):
    corrupt_raised = False
    try:
        se.parse_pck(corrupt)
    except se.PckError:
        corrupt_raised = True
    check(f"truncated {label} raises a pack error", corrupt_raised)



# scrub pipeline
pre_leaks = se.audit_pack(rebuilt)
check("audit catches excluded paths", any("Tools/leak.gd" in leak for leak in pre_leaks), str(pre_leaks[:3]))
check("audit catches raw GDScript", any("raw GDScript" in leak for leak in pre_leaks), str(pre_leaks[:3]))
check("audit catches shader comments", any("shader still carries comments" in leak for leak in pre_leaks), str(pre_leaks[:3]))
check("audit catches catalog comments", any("catalog comment line" in leak for leak in pre_leaks), str(pre_leaks[:3]))
check("audit catches editor project settings", any("editor_plugins/enabled" in leak for leak in pre_leaks), str(pre_leaks[:3]))
check("audit catches debug warning settings", any("debug/gdscript/warnings/directory_rules" in leak for leak in pre_leaks), str(pre_leaks[:3]))
check("audit catches cached test classes", any("GDTest/LeakTest.gd" in leak for leak in pre_leaks), str(pre_leaks[:3]))
check("audit catches orphaned engine files", any("orphaned engine cache entry" in leak for leak in pre_leaks), str(pre_leaks[:3]))

sample_pck = WORK / "sample.pck"
sample_pck.write_bytes(raw_pack)
scrub_notes = se.scrub_path(sample_pck)
clean_pack = se.parse_pck(sample_pck.read_bytes())
clean_paths = {entry.path for entry in clean_pack.entries}
clean_data = {entry.path: entry.data for entry in clean_pack.entries}
check("scrub reports what it did", bool(scrub_notes) and "excluded file(s) removed" in scrub_notes[0], str(scrub_notes))
check("scrub removes excluded directories", "Tools/leak.gd" not in clean_paths and "GDTest/LeakTest.gd" not in clean_paths)
check("scrub removes authoring-only data", "Data/Localization/ui_strings.json" not in clean_paths)
check("scrub prunes orphaned engine files", ".godot/exported/133/export-def-Leak.scn" not in clean_paths and ".godot/imported/leak.png-abc.ctex" not in clean_paths)
check("scrub keeps referenced engine files", ".godot/exported/133/export-abc-Thing.scn" in clean_paths and ".godot/imported/ding.ogg-abc.oggvorbisstr" in clean_paths)
check("scrub sanitizes the shader", b"//" not in clean_data["Shaders/A.gdshader"], str(clean_data["Shaders/A.gdshader"]))
check("scrub sanitizes the catalog", b"extract_localization" not in clean_data["Data/Localization/en.po"], str(clean_data["Data/Localization/en.po"]))
check("scrub sanitizes the feature flags", b"Tools/ prose" not in clean_data["Data/json/features.json"], str(clean_data["Data/json/features.json"]))
check("scrub cleans the class cache", b"GDTest" not in clean_data[".godot/global_script_class_cache.cfg"] and b"Core/Card.gd" in clean_data[".godot/global_script_class_cache.cfg"], str(clean_data[".godot/global_script_class_cache.cfg"]))
check("scrub cleans the uid cache", b"Tools/leak.gd" not in clean_data[".godot/uid_cache.bin"] and b"Core/Card.gd" in clean_data[".godot/uid_cache.bin"])
check("scrub cleans project.binary", se.project_binary_keys(clean_data["project.binary"]) == ["application/config/name"], str(se.project_binary_keys(clean_data["project.binary"])))
check("scrubbed pack audits clean", se.audit_pack(clean_pack) == [], str(se.audit_pack(clean_pack)))
check("scrubbing twice reports already clean", "already clean" in se.scrub_path(sample_pck)[0], str(se.scrub_path(sample_pck)))
check("pack scrub leaves no temp file", not (WORK / "sample.pck.scrub.tmp").exists())
truncated_pack_file = WORK / "truncated.pck"
truncated_pack_file.write_bytes(raw_pack[:30])
truncated_pack_output = io.StringIO()
with contextlib.redirect_stdout(truncated_pack_output):
    truncated_pack_code = se.run("audit", truncated_pack_file)
check(
    "truncated pack exits as a clean failure",
    truncated_pack_code == 1 and "truncated pack header" in truncated_pack_output.getvalue(),
    truncated_pack_output.getvalue(),
)

unscrubbed_flag_pack = pack_with([
    se.PckEntry(
        "Data/json/features.json",
        b'{"flags": {"x": {"enabled": true, "rollout_percent": 100, "description": "plain notes"}}}',
    ),
])
flag_leaks = se.audit_pack(unscrubbed_flag_pack)
check("audit catches unscrubbed flag prose without markers", any("description is not" in leak for leak in flag_leaks), str(flag_leaks))
canary_flag_pack = pack_with([
    se.PckEntry(
        "Data/json/features.json",
        b'{"flags": {"x": {"enabled": true, "rollout_percent": 25, "description": "-", "canary": "plain reason"}}}',
    ),
])
check("audit catches unscrubbed canary prose", any("canary is not" in leak for leak in se.audit_pack(canary_flag_pack)), str(se.audit_pack(canary_flag_pack)))
url_shader_pack = pack_with([
    se.PckEntry("Shaders/Url.gdshader", b'shader_type canvas_item;\nconst string url = "http://keep//me";\n'),
    se.PckEntry("Data/json/features.json", b'{"flags": {"x": {"enabled": true, "rollout_percent": 100, "description": "-"}}}'),
])
check("audit ignores slashes inside shader string literals", se.audit_pack(url_shader_pack) == [], str(se.audit_pack(url_shader_pack)))

# embedded pack
exe_path = WORK / "game.exe"
prefix = b"MZ" + b"\x00" * 190
inner = se.build_pck(pack_with([
    se.PckEntry("Core/Card.gdc", b"GDSC\x00\x00\x00\x00"),
    se.PckEntry("Tools/leak.gd", b"extends RefCounted\n"),
]))
embed_pad = (8 - (len(inner) + 12) % 8) % 8
embedded_body = inner + b"\x00" * embed_pad
exe_path.write_bytes(prefix + embedded_body + struct.pack("<Q", len(embedded_body)) + b"GDPC")
se.scrub_path(exe_path)
exe_data = exe_path.read_bytes()
check("embedded scrub keeps the executable prefix", exe_data.startswith(prefix))
check("embedded scrub keeps a valid trailer", exe_data[-4:] == b"GDPC")
trailer_size = struct.unpack_from("<Q", exe_data, len(exe_data) - 12)[0]
check("embedded trailer size matches the pack", trailer_size == len(exe_data) - 12 - len(prefix), str(trailer_size))
check("embedded scrub cleans the pack", se.audit_pack(se.parse_pck(exe_data, len(prefix))) == [], str(se.audit_pack(se.parse_pck(exe_data, len(prefix)))))
check("embedded executable resolves to itself", se.resolve_pack_targets(exe_path) == [exe_path], str(se.resolve_pack_targets(exe_path)))

mode_path = WORK / "game-linux.x86_64"
mode_path.write_bytes(prefix + embedded_body + struct.pack("<Q", len(embedded_body)) + b"GDPC")
if os.name == "posix":
    os.chmod(mode_path, 0o755)
mode_before = stat.S_IMODE(mode_path.stat().st_mode)
se.scrub_path(mode_path)
mode_after = stat.S_IMODE(mode_path.stat().st_mode)
check("scrub preserves the executable bit", mode_after == mode_before, f"{mode_before:o} -> {mode_after:o}")

leaky_root = WORK / "leaky-root"
(leaky_root / "Core").mkdir(parents=True)
(leaky_root / "Core" / "Leak.gd").write_text('const P: String = "GDTest/x.gd"\n', encoding="utf-8")
original_root = se.REPO_ROOT
se.REPO_ROOT = leaky_root
try:
    with contextlib.redirect_stdout(io.StringIO()):
        embedded_audit_code = se.run("audit", exe_path)
finally:
    se.REPO_ROOT = original_root
check("embedded executables get the source audit", embedded_audit_code == 1, str(embedded_audit_code))

pe_inner = se.build_pck(pack_with([
    se.PckEntry("Core/Card.gdc", b"GDSC\x00\x00\x00\x00"),
    se.PckEntry("Tools/leak.gd", b"extends RefCounted\n"),
]))
pe_original = pe_embedded_bytes(pe_inner)
pe_path = WORK / "embedded-pe.exe"
pe_path.write_bytes(pe_original)
se.scrub_path(pe_path)
pe_after = pe_path.read_bytes()
pe_rawsize, pe_rawptr = struct.unpack_from("<II", pe_after, 0x40 + 24 + 16)
check("scrubbed PE keeps the DOS and PE headers", pe_after[:0x44] == pe_original[:0x44])
check("scrubbed PE pck section no longer overruns EOF", pe_rawptr + pe_rawsize == len(pe_after), f"{pe_rawsize} at {pe_rawptr} vs {len(pe_after)}")
check("scrubbed PE pck section audits clean", se.audit_pack(se.parse_pck(pe_after, pe_rawptr)) == [], str(se.audit_pack(se.parse_pck(pe_after, pe_rawptr))))

aligned_inner = se.build_pck(pack_with([
    se.PckEntry("Core/Card.gdc", b"GDSC\x00\x00\x00\x00"),
    se.PckEntry("Tools/leak.gd", b"extends RefCounted\n"),
]))
aligned_path = WORK / "embedded-aligned.exe"
aligned_path.write_bytes(pe_embedded_bytes(aligned_inner, file_alignment=512))
se.scrub_path(aligned_path)
aligned_after = aligned_path.read_bytes()
aligned_optional_size = struct.unpack_from("<H", aligned_after, 0x40 + 20)[0]
aligned_header = 0x40 + 24 + aligned_optional_size
aligned_size, aligned_ptr = struct.unpack_from("<II", aligned_after, aligned_header + 16)
check(
    "scrubbed PE SizeOfRawData is FileAlignment-aligned and ends at EOF",
    aligned_size % 512 == 0 and aligned_ptr + aligned_size == len(aligned_after),
    f"{aligned_size} at {aligned_ptr} vs {len(aligned_after)}",
)
check(
    "scrubbed aligned PE pack audits clean",
    se.audit_pack(se.parse_pck(aligned_after, aligned_ptr)) == [],
    str(se.audit_pack(se.parse_pck(aligned_after, aligned_ptr))),
)

# target resolution
web_html = WORK / "index.html"
web_pck = WORK / "index.pck"
web_pck.write_bytes(raw_pack)
web_html.write_text("<html></html>", encoding="utf-8")
check("web html resolves to its sibling pck", se.resolve_pack_targets(web_html) == [web_pck], str(se.resolve_pack_targets(web_html)))
check("pck path resolves to itself", se.resolve_pack_targets(web_pck) == [web_pck])
check("missing export path yields no target", se.resolve_pack_targets(WORK / "missing.html") == [])

# archive exports
apk_path = WORK / "game.apk"
zip_fixture(
    apk_path,
    [
        ("AndroidManifest.xml", b"manifest"),
        ("classes.dex", b"dex"),
        ("resources.arsc", b"arsc"),
        ("assets/Core/Card.gdc", b"GDSC\x00\x00\x00\x00"),
        ("assets/project.binary", binary_in),
        (
            "assets/.godot/global_script_class_cache.cfg",
            class_cache(["res://Core/Card.gd", "res://GDTest/LeakTest.gd"]).encode("utf-8"),
        ),
        ("assets/.godot/uid_cache.bin", uid_cache(["res://Core/Card.gd", "res://Tools/leak.gd"])),
        (
            "assets/Data/json/features.json",
            b'{"flags": {"x": {"enabled": true, "rollout_percent": 100, "description": "Tools/ prose."}}}',
        ),
        ("assets/Shaders/A.gdshader", b"shader_type canvas_item;\n// comment\nvoid fragment() {}\n"),
        ("assets/Tools/leak.gd", b"extends RefCounted\n"),
    ],
    stored=("resources.arsc",),
)
check("apk resolves to itself", se.resolve_pack_targets(apk_path) == [apk_path], str(se.resolve_pack_targets(apk_path)))
apk_pre = se.audit_path(apk_path)
check("apk audit catches excluded assets", any("assets/Tools/leak.gd" in leak for leak in apk_pre), str(apk_pre[:3]))
check("apk audit catches metadata leaks", any("assets/project.binary" in leak for leak in apk_pre), str(apk_pre[:3]))
check("apk audit catches cached test classes", any("GDTest/LeakTest.gd" in leak for leak in apk_pre), str(apk_pre[:3]))
apk_note = se.scrub_path(apk_path)[0]
check("apk scrub requires a re-sign step", "scrubbed (" in apk_note and "re-sign" in apk_note, apk_note)
with zipfile.ZipFile(apk_path) as archive:
    apk_names = set(archive.namelist())
    apk_entries = {name: archive.read(name) for name in apk_names}
    apk_arsc_type = archive.getinfo("resources.arsc").compress_type
check("apk scrub drops excluded assets", "assets/Tools/leak.gd" not in apk_names)
check(
    "apk scrub keeps non-game entries",
    apk_entries.get("AndroidManifest.xml") == b"manifest" and apk_entries.get("classes.dex") == b"dex",
    str(sorted(apk_names)),
)
check("apk scrub keeps stored compression", apk_arsc_type == zipfile.ZIP_STORED, str(apk_arsc_type))
check(
    "apk scrub cleans project settings",
    se.project_binary_keys(apk_entries["assets/project.binary"]) == ["application/config/name"],
    str(se.project_binary_keys(apk_entries["assets/project.binary"])),
)
check(
    "apk scrub cleans feature prose",
    b"Tools/ prose" not in apk_entries["assets/Data/json/features.json"],
    str(apk_entries["assets/Data/json/features.json"]),
)
check(
    "apk scrub cleans the shader",
    b"//" not in apk_entries["assets/Shaders/A.gdshader"],
    str(apk_entries["assets/Shaders/A.gdshader"]),
)
check("apk scrubbed audits clean", se.audit_path(apk_path) == [], str(se.audit_path(apk_path)))
check("apk scrubbing twice reports already clean", "already clean" in se.scrub_path(apk_path)[0], str(se.scrub_path(apk_path)))

aab_path = WORK / "game.aab"
zip_fixture(
    aab_path,
    [
        ("BundleConfig.pb", b"bundle"),
        ("base/manifest/AndroidManifest.xml", b"manifest"),
        ("base/dex/classes.dex", b"dex"),
        (
            "base/assets/.godot/global_script_class_cache.cfg",
            class_cache(["res://Core/Card.gd", "res://GDTest/LeakTest.gd"]).encode("utf-8"),
        ),
        ("base/assets/project.binary", binary_in),
        ("base/assets/Tools/leak.gd", b"extends RefCounted\n"),
    ],
)
aab_pre = se.audit_path(aab_path)
check("aab audit catches excluded assets", any("base/assets/Tools/leak.gd" in leak for leak in aab_pre), str(aab_pre[:3]))
check("aab audit catches editor settings", any("base/assets/project.binary" in leak for leak in aab_pre), str(aab_pre[:3]))
se.scrub_path(aab_path)
with zipfile.ZipFile(aab_path) as archive:
    aab_names = set(archive.namelist())
    aab_manifest = archive.read("base/manifest/AndroidManifest.xml")
check("aab scrub drops excluded assets", "base/assets/Tools/leak.gd" not in aab_names)
check(
    "aab scrub keeps non-asset entries",
    aab_manifest == b"manifest" and "base/dex/classes.dex" in aab_names,
    str(sorted(aab_names)),
)
check("aab scrubbed audits clean", se.audit_path(aab_path) == [], str(se.audit_path(aab_path)))



mac_zip = WORK / "Game.zip"
zip_fixture(
    mac_zip,
    [
        ("Game.app/Contents/Info.plist", b"plist"),
        ("Game.app/Contents/MacOS/Game", b"#!/bin/sh\n"),
        ("Game.app/Contents/Resources/Game.pck", raw_pack),
    ],
    executable=("Game.app/Contents/MacOS/Game",),
)
check("mac zip resolves to itself", se.resolve_pack_targets(mac_zip) == [mac_zip], str(se.resolve_pack_targets(mac_zip)))
mac_pre = se.audit_path(mac_zip)
check(
    "mac zip audit names the leaking pack",
    any("Game.app/Contents/Resources/Game.pck" in leak and "GDTest/LeakTest.gd" in leak for leak in mac_pre),
    str(mac_pre[:3]),
)
se.scrub_path(mac_zip)
with zipfile.ZipFile(mac_zip) as archive:
    mac_names = set(archive.namelist())
    mac_mode = archive.getinfo("Game.app/Contents/MacOS/Game").external_attr >> 16
    mac_pck_data = archive.read("Game.app/Contents/Resources/Game.pck")
    mac_plist = archive.read("Game.app/Contents/Info.plist")
check(
    "mac zip scrub cleans the pck member",
    se.audit_pack(se.parse_pck(mac_pck_data)) == [],
    str(se.audit_pack(se.parse_pck(mac_pck_data))),
)
check(
    "mac zip scrub keeps bundle entries and executable bit",
    mac_mode == 0o100755 and mac_plist == b"plist" and len(mac_names) == 3,
    f"{mac_mode:o} {sorted(mac_names)}",
)
check("mac zip scrubbed audits clean", se.audit_path(mac_zip) == [], str(se.audit_path(mac_zip)))

mac_embedded_zip = WORK / "Embedded.zip"
zip_fixture(
    mac_embedded_zip,
    [
        ("Embedded.app/Contents/Info.plist", b"plist"),
        (
            "Embedded.app/Contents/MacOS/Embedded",
            embedded_pack_bytes(b"MZ" + b"\x00" * 190, raw_pack),
        ),
    ],
    executable=("Embedded.app/Contents/MacOS/Embedded",),
)
check(
    "mac embedded zip audit names the binary",
    any("Embedded.app/Contents/MacOS/Embedded" in leak for leak in se.audit_path(mac_embedded_zip)),
    str(se.audit_path(mac_embedded_zip)[:3]),
)
se.scrub_path(mac_embedded_zip)
with zipfile.ZipFile(mac_embedded_zip) as archive:
    embedded_binary = archive.read("Embedded.app/Contents/MacOS/Embedded")
    embedded_mode = archive.getinfo("Embedded.app/Contents/MacOS/Embedded").external_attr >> 16
embedded_start, _embedded_size = se.locate_pack(embedded_binary)
check(
    "mac embedded zip scrub cleans the binary",
    se.audit_pack(se.parse_pck(embedded_binary, embedded_start)) == [],
    str(se.audit_pack(se.parse_pck(embedded_binary, embedded_start))),
)
check(
    "mac embedded zip keeps the executable prefix, trailer and mode",
    embedded_binary[:2] == b"MZ" and embedded_binary[-4:] == b"GDPC" and embedded_mode == 0o100755,
    f"{embedded_mode:o}",
)
check("mac embedded zip scrubbed audits clean", se.audit_path(mac_embedded_zip) == [], str(se.audit_path(mac_embedded_zip)))

win_zip = WORK / "win.zip"
zip_fixture(
    win_zip,
    [
        ("game.exe", pe_embedded_bytes(raw_pack)),
        ("steam_api64.dll", b"dll"),
    ],
    executable=("game.exe",),
)
check(
    "windows embedded zip audit names the executable",
    any("game.exe" in leak and "GDTest/LeakTest.gd" in leak for leak in se.audit_path(win_zip)),
    str(se.audit_path(win_zip)[:3]),
)
se.scrub_path(win_zip)
with zipfile.ZipFile(win_zip) as archive:
    win_exe = archive.read("game.exe")
    win_dll = archive.read("steam_api64.dll")
win_rawsize, win_rawptr = struct.unpack_from("<II", win_exe, 0x40 + 24 + 16)
check(
    "windows embedded zip scrub cleans the exe pack",
    se.audit_pack(se.parse_pck(win_exe, win_rawptr)) == [],
    str(se.audit_pack(se.parse_pck(win_exe, win_rawptr))),
)
check(
    "windows embedded zip keeps the PE prefix and updates section size",
    win_exe[:2] == b"MZ" and win_rawsize == len(win_exe) - win_rawptr and win_dll == b"dll",
    f"{win_rawsize} vs {len(win_exe) - win_rawptr}",
)
check("windows embedded zip scrubbed audits clean", se.audit_path(win_zip) == [], str(se.audit_path(win_zip)))

app_dir = WORK / "Dir.app"
(app_dir / "Contents" / "MacOS").mkdir(parents=True)
(app_dir / "Contents" / "MacOS" / "Dir").write_bytes(embedded_pack_bytes(b"MZ" + b"\x00" * 190, raw_pack))
(app_dir / "Contents" / "MacOS" / "helper").write_bytes(b"no pack here")
check(
    "mac app directory resolves to the embedded binary",
    se.resolve_pack_targets(app_dir) == [app_dir / "Contents" / "MacOS" / "Dir"],
    str(se.resolve_pack_targets(app_dir)),
)
sidecar_dir = WORK / "Sidecar.app"
(sidecar_dir / "Contents" / "Resources").mkdir(parents=True)
(sidecar_dir / "Contents" / "Resources" / "Sidecar.pck").write_bytes(raw_pack)
check(
    "mac app directory resolves to the sidecar pck",
    se.resolve_pack_targets(sidecar_dir) == [sidecar_dir / "Contents" / "Resources" / "Sidecar.pck"],
    str(se.resolve_pack_targets(sidecar_dir)),
)

ipa_path = WORK / "Game.ipa"
zip_fixture(
    ipa_path,
    [
        ("Payload/Game.app/Info.plist", b"plist"),
        ("Payload/Game.app/Game", b"mach-o"),
        ("Payload/Game.app/Game.pck", raw_pack),
    ],
    executable=("Payload/Game.app/Game",),
)
check("ipa resolves to itself", se.resolve_pack_targets(ipa_path) == [ipa_path], str(se.resolve_pack_targets(ipa_path)))
check(
    "ipa audit catches pack member leaks",
    any("Payload/Game.app/Game.pck" in leak for leak in se.audit_path(ipa_path)),
    str(se.audit_path(ipa_path)[:3]),
)
se.scrub_path(ipa_path)
with zipfile.ZipFile(ipa_path) as archive:
    ipa_names = set(archive.namelist())
    ipa_binary = archive.read("Payload/Game.app/Game")
check(
    "ipa scrub keeps the non-pack binary and plist",
    ipa_binary == b"mach-o" and "Payload/Game.app/Info.plist" in ipa_names,
    str(sorted(ipa_names)),
)
check("ipa scrubbed audits clean", se.audit_path(ipa_path) == [], str(se.audit_path(ipa_path)))

plain_zip = WORK / "plain.zip"
zip_fixture(plain_zip, [("readme.txt", b"hello")])
try:
    se.audit_path(plain_zip)
    plain_zip_raised = False
except se.PckError:
    plain_zip_raised = True
check("zip without Godot assets raises a pack error", plain_zip_raised)

corrupt_zip = WORK / "corrupt.zip"
corrupt_zip.write_bytes(b"not a zip at all")
corrupt_audit_raised = False
try:
    se.audit_path(corrupt_zip)
except se.PckError:
    corrupt_audit_raised = True
check("corrupt archive audit raises a pack error", corrupt_audit_raised)
corrupt_scrub_raised = False
try:
    se.scrub_path(corrupt_zip)
except se.PckError:
    corrupt_scrub_raised = True
check("corrupt archive scrub raises a pack error", corrupt_scrub_raised)
check("corrupt archive scrub leaves no temp file", not (WORK / "corrupt.zip.scrub.tmp").exists())
corrupt_output = io.StringIO()
with contextlib.redirect_stdout(corrupt_output):
    corrupt_code = se.run("audit", corrupt_zip)
check(
    "corrupt archive exits as a clean failure",
    corrupt_code == 1 and "valid ZIP" in corrupt_output.getvalue(),
    corrupt_output.getvalue(),
)

dmg_output = io.StringIO()
with contextlib.redirect_stdout(dmg_output):
    dmg_code = se.run("audit", WORK / "Game.dmg")
check("dmg export gets a build/sign diagnostic", dmg_code == 2 and ".dmg" in dmg_output.getvalue(), dmg_output.getvalue())


# repository itself
repo_shaders = sorted(
    path for path in (REPO_ROOT / "Shaders").rglob("*.gdshader")
) + sorted(
    path for path in (REPO_ROOT / "Scenes").rglob("*.gdshader")
)
shader_leftovers = []
for shader_path in repo_shaders:
    cleaned = se.sanitize_shader(shader_path.read_text(encoding="utf-8"))
    if "//" in cleaned or "/*" in cleaned or "shader_type" not in cleaned:
        shader_leftovers.append(shader_path.relative_to(REPO_ROOT).as_posix())
check("every repository shader sanitizes cleanly", bool(repo_shaders) and not shader_leftovers, str(shader_leftovers))

catalog_leftovers = []
for catalog_path in sorted((REPO_ROOT / "Data/Localization").glob("*.po")):
    original = catalog_path.read_text(encoding="utf-8")
    cleaned = se.sanitize_po(original)
    bad_line = next((line for line in cleaned.splitlines() if line.strip().startswith("#") and "fuzzy" not in line), "")
    if bad_line or se.SUSPICIOUS.search(cleaned):
        catalog_leftovers.append(catalog_path.name)
    if localization.skeleton(localization.parse_po(original)) != localization.skeleton(localization.parse_po(cleaned)):
        catalog_leftovers.append(catalog_path.name)
check("every repository catalog sanitizes cleanly", bool(catalog_leftovers) is False and (REPO_ROOT / "Data/Localization/en.po").is_file(), str(catalog_leftovers))

shipped_json_leaks = []
for json_path in sorted((REPO_ROOT / "Data/json").glob("*.json")):
    text = json_path.read_text(encoding="utf-8")
    if json_path.name == "features.json":
        text = se.sanitize_features_json(text)
    if se.SUSPICIOUS.search(text):
        shipped_json_leaks.append(json_path.name)
check("every shipped JSON file is clean after flag sanitizing", not shipped_json_leaks, str(shipped_json_leaks))

source_leaks = se.audit_sources(REPO_ROOT)
check("shipped scripts carry no development string literal", not source_leaks, str(source_leaks))
check("this repository's flag table sanitizes without leaks", se.SUSPICIOUS.search(se.sanitize_features_json(features_input)) is None)

marker_phrases = (
    "shipped by .cline/ hooks",
    "clean_export stripped it",
    "the anti-slop pass ran",
    "run mcp inside the editor",
    "powered by gemini",
    "a windsurf session",
    "asked claude for help",
)
missed_markers = [phrase for phrase in marker_phrases if se.SUSPICIOUS.search(phrase) is None]
check("audit markers cover every known workflow token", not missed_markers, str(missed_markers))
player_phrases = (
    "Cursor Left",
    "Move the cursor onto a second card to merge with it.",
    "pour aider les joueurs",
    "the ancient codex",
    "Gemeaux",
)
false_markers = [phrase for phrase in player_phrases if se.SUSPICIOUS.search(phrase)]
check("audit markers leave player-facing vocabulary alone", not false_markers, str(false_markers))
marker_pack = pack_with([se.PckEntry("Data/notes.txt", b"shipped by a windsurf session\n")])
check(
    "audit catches a workflow marker in a plain text entry",
    any("internal marker" in leak for leak in se.audit_pack(marker_pack)),
    str(se.audit_pack(marker_pack)),
)

source_fixture = WORK / "source-fixture"
(source_fixture / "Core").mkdir(parents=True)
(source_fixture / "Data").mkdir(parents=True)
(source_fixture / "Core" / "Multi.gd").write_text('const B: String = """\nGDTest/Leak.gd\n"""\n', encoding="utf-8")
(source_fixture / "Data" / "gameDatabase.gd").write_text("const A: String = 'res://Tools/x.gd'\n", encoding="utf-8")
fixture_problems = se.audit_sources(source_fixture)
check("source audit scans Data and single-quoted strings", any("Data/gameDatabase.gd" in p for p in fixture_problems), str(fixture_problems))
check("source audit scans multiline triple-quoted strings", any("Core/Multi.gd" in p for p in fixture_problems), str(fixture_problems))


# summary
shutil.rmtree(WORK, ignore_errors=True)
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
