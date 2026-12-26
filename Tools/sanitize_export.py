#!/usr/bin/env python3
"""Sanitizes and audits an exported Godot pack: no dev tools, comments or authoring prose.

    python Tools/sanitize_export.py --scrub reports/web-export/index.html
    python Tools/sanitize_export.py --audit reports/web-export/index.pck

Why this exists: players unpack exported Godot games to build wikis and datamines, and the
same pack is where every internal authoring artifact otherwise leaks - ``Tools/`` and
``GDTest/`` scripts, editor-only addons, test-suite class names in the engine's caches,
``project.binary``'s ``editor_plugins`` list and folder-colour table, comments kept inside
plain-text ``.gdshader`` and ``.po`` files, and the long ``features.json`` flag notes.
``addons/clean_export/export_plugin.gd`` stops most of that during export; the engine still
writes ``project.binary``, ``.godot/global_script_class_cache.cfg``, ``.godot/uid_cache.bin``
and ``.godot/extension_list.cfg`` after the per-file hook, so this tool rewrites the finished
pack. The pack stays unencrypted and loadable: only internal entries and prose are removed.

``--scrub`` rewrites a standalone ``.pck``, a ``.pck`` beside a Web ``.html`` export, or an
executable with an embedded pack (Godot's ``<pck bytes><u64 size>GDPC`` trailer). It removes
excluded entries, sanitizes the text resources, prunes orphaned ``.godot/exported`` and
``.godot/imported`` files, and rewrites the engine metadata files. ``--audit`` only reads and
fails when any leak remains.

Exit codes: 0 clean, 1 leaks found (or scrub failure), 2 no pack found.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import re
import struct
import sys

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent

# SYNC: mirrors addons/clean_export/export_plugin.gd EXCLUDED_DIRS.
EXCLUDED_DIRS = (
    "Tools/",
    "GDTest/",
    "Trash/",
    "Docs/",
    "Playground/",
    "Server/",
    "supabase/",
    "reports/",
    "kanban_media/",
    "Translating/",
    ".agents/",
    ".cline/",
    ".github/",
    ".githooks/",
    ".vscode/",
    ".ruff_cache/",
    ".venv/",
    ".venv-1/",
    "addons/gdUnit4/",
    "addons/godotsize/",
    "addons/GDQuest_GDScript_formatter/",
    "addons/xlsx_importPlugin/",
    "addons/kanban_tasks/",
    "addons/clean_export/",
    "Data/xlsx/",
)
# SYNC: mirrors addons/clean_export/export_plugin.gd EXCLUDED_FILES.
EXCLUDED_FILES = frozenset({
    "Data/Localization/ui_strings.json",
    "Data/Localization/messages.pot",
    "Data/SKILL_WORDING_GUIDE.md",
    "AGENTS.md",
    "GLOSSARY.md",
    "ROADMAP.md",
    "README.md",
    "TRANSLATING.md",
    "crowdin.yml",
    ".clinerules",
    ".clineignore",
    ".gitleaks.toml",
    ".editorconfig",
    ".gitattributes",
    ".gitignore",
    "export_presets.cfg",
})
# SYNC: mirrors addons/clean_export/export_plugin.gd EXCLUDED_SUFFIXES.
EXCLUDED_SUFFIXES = (".md", ".mmd", ".kanban", ".kanban.mine")

## Tokens that betray an internal workflow when a player sees them in an unpacked build.
SUSPICIOUS = re.compile(
    r"res://Tools/|(?<![A-Za-z])Tools/[A-Za-z0-9_]+\.(?:gd|py)|GDTest/|\.agents/|AGENTS\.md|"
    r"\.clinerules|\bADR-00\d\b|"
    r"\b(?:claude|cline|chatgpt|copilot|openai|anthropic|llm|gpt)\b|"
    r"gdUnit4|godotsize|GDQuest_GDScript_formatter|xlsx_importPlugin|kanban_tasks|"
    r"kanban_media|extract_localization|gen_ui_theme|playtest|preflight|HANDOFF\.md|"
    r"PLAN\.md|editor_plugins/|file_customization/",
    re.IGNORECASE,
)

TEXT_SUFFIXES = (
    ".cfg", ".json", ".po", ".gdshader", ".gd", ".tscn", ".tres", ".import", ".remap", ".txt",
)


# pack format
PACK_HEADER_MAGIC = b"GDPC"
PACK_FORMAT_MIN = 3
PACK_FORMAT_MAX = 4
PACK_DIR_ENCRYPTED = 1
PACK_REL_FILEBASE = 2
PACK_SPARSE_BUNDLE = 4
PACK_FILE_ENCRYPTED = 1
PACK_FILE_REMOVAL = 2
PCK_PADDING = 16
HEADER_FIXED_SIZE = 40
HEADER_RESERVED_SIZE = 64


class PckError(RuntimeError):
    """A pack that cannot be parsed or rebuilt safely."""


class PckEntry:
    """One file stored in a pack."""

    def __init__(self, path: str, data: bytes, flags: int = 0) -> None:
        self.path = path
        self.data = data
        self.flags = flags

    def copy(self) -> "PckEntry":
        return PckEntry(self.path, self.data, self.flags)


class Pck:
    """A parsed Godot pack (format v3 or v4)."""

    def __init__(self, version: int, ver_major: int, ver_minor: int, ver_patch: int,
                 flags: int, entries: list[PckEntry]) -> None:
        self.version = version
        self.ver_major = ver_major
        self.ver_minor = ver_minor
        self.ver_patch = ver_patch
        self.flags = flags
        self.entries = entries


def is_excluded(relative: str) -> bool:
    """True when ``relative`` (no ``res://``) is a development-only path."""
    clean = relative.removeprefix("res://").replace("\\", "/")
    if clean.endswith(EXCLUDED_SUFFIXES):
        return True
    if any(clean.startswith(prefix) for prefix in EXCLUDED_DIRS):
        return True
    return clean in EXCLUDED_FILES


def keep_source_path(path: str, retained: set[str]) -> bool:
    """True when the file a metadata entry names survived into the exported pack."""
    relative = path.removeprefix("res://").replace("\\", "/")
    if is_excluded(relative):
        return False
    if not retained:
        return True
    if relative in retained or relative + ".remap" in retained or relative + ".import" in retained:
        return True
    if relative.endswith(".gd"):
        return relative[:-3] + ".gdc" in retained
    return False



def parse_pck(data: bytes, pck_start: int = 0) -> Pck:
    """Parses a v3/v4 pack starting at ``pck_start`` inside ``data``."""
    if data[pck_start:pck_start + 4] != PACK_HEADER_MAGIC:
        raise PckError("no GDPC header at the pack offset")
    version, ver_major, ver_minor, ver_patch, flags = struct.unpack_from(
        "<IIIII", data, pck_start + 4
    )
    if version < PACK_FORMAT_MIN or version > PACK_FORMAT_MAX:
        raise PckError(f"unsupported pack format version {version} (expected v3 or v4)")
    if flags & PACK_DIR_ENCRYPTED:
        raise PckError("encrypted pack directory is not supported")
    if flags & PACK_SPARSE_BUNDLE:
        raise PckError("sparse pack bundles are not supported")
    file_base = pck_start + struct.unpack_from("<Q", data, pck_start + 24)[0]
    dir_offset = pck_start + struct.unpack_from("<Q", data, pck_start + 32)[0]
    pos = dir_offset
    count = struct.unpack_from("<I", data, pos)[0]
    pos += 4
    entries: list[PckEntry] = []
    for _ in range(count):
        path_len = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        path_bytes = data[pos:pos + path_len]
        pos += path_len
        path = path_bytes.rstrip(b"\x00").decode("utf-8")
        ofs, size = struct.unpack_from("<QQ", data, pos)
        pos += 16
        pos += 16
        entry_flags = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        if entry_flags & PACK_FILE_REMOVAL:
            continue
        if entry_flags & PACK_FILE_ENCRYPTED:
            raise PckError(f"{path}: encrypted pack entry is not supported")
        start = file_base + ofs
        entries.append(PckEntry(path, data[start:start + size], entry_flags))
    return Pck(version, ver_major, ver_minor, ver_patch, flags, entries)



def build_pck(pack: Pck) -> bytes:
    """Serializes a pack the way Godot 4's ``save_pack`` does (v3/v4 layout)."""
    if pack.version < PACK_FORMAT_MIN or pack.version > PACK_FORMAT_MAX:
        raise PckError(f"unsupported pack format version {pack.version}")
    flags = (pack.flags & ~(PACK_DIR_ENCRYPTED | PACK_SPARSE_BUNDLE)) | PACK_REL_FILEBASE
    file_base = (
        (HEADER_FIXED_SIZE + HEADER_RESERVED_SIZE + PCK_PADDING - 1) // PCK_PADDING * PCK_PADDING
    )
    out = bytearray(b"\x00" * file_base)
    struct.pack_into(
        "<4sIIIII", out, 0, PACK_HEADER_MAGIC, pack.version,
        pack.ver_major, pack.ver_minor, pack.ver_patch, flags,
    )
    struct.pack_into("<Q", out, 24, file_base)
    records: list[tuple[str, int, int, bytes, int]] = []
    for entry in sorted(pack.entries, key=lambda item: item.path):
        out.extend(b"\x00" * ((PCK_PADDING - len(out) % PCK_PADDING) % PCK_PADDING))
        offset = len(out) - file_base
        out.extend(entry.data)
        records.append((entry.path, offset, len(entry.data),
                        hashlib.md5(entry.data).digest(), entry.flags))
    out.extend(b"\x00" * ((PCK_PADDING - len(out) % PCK_PADDING) % PCK_PADDING))
    struct.pack_into("<Q", out, 32, len(out))
    out.extend(struct.pack("<I", len(records)))
    for path, offset, size, digest, entry_flags in records:
        path_bytes = path.encode("utf-8")
        string_pad = (4 - len(path_bytes) % 4) % 4
        out.extend(struct.pack("<I", len(path_bytes) + string_pad))
        out.extend(path_bytes)
        out.extend(b"\x00" * string_pad)
        out.extend(struct.pack("<QQ", offset, size))
        out.extend(digest)
        out.extend(struct.pack("<I", entry_flags))
    return bytes(out)


def locate_pack(data: bytes) -> tuple[int, int]:
    """(start, size) of the pack region: a standalone pack or Godot's embedded trailer."""
    if data[:4] == PACK_HEADER_MAGIC:
        return 0, len(data)
    if len(data) >= 16 and data[-4:] == PACK_HEADER_MAGIC:
        pck_size = struct.unpack_from("<Q", data, len(data) - 12)[0]
        start = len(data) - 12 - pck_size
        if start >= 0 and data[start:start + 4] == PACK_HEADER_MAGIC:
            return start, pck_size
    raise PckError("no Godot pack found (not a .pck, and no embedded GDPC trailer)")



# text sanitizers
def sanitize_shader(text: str) -> str:
    """Removes ``//`` and ``/* ... */`` comments from a shader, keeping string literals."""
    out: list[str] = []
    in_block = False
    for raw_line in text.splitlines():
        cleaned: list[str] = []
        index = 0
        length = len(raw_line)
        in_string = False
        while index < length:
            ch = raw_line[index]
            nxt = raw_line[index + 1] if index + 1 < length else ""
            if in_block:
                if ch == "*" and nxt == "/":
                    in_block = False
                    index += 2
                else:
                    index += 1
                continue
            if in_string:
                cleaned.append(ch)
                if ch == "\\" and index + 1 < length:
                    cleaned.append(nxt)
                    index += 2
                    continue
                if ch == '"':
                    in_string = False
                index += 1
                continue
            if ch == '"':
                in_string = True
                cleaned.append(ch)
                index += 1
                continue
            if ch == "/" and nxt == "/":
                break
            if ch == "/" and nxt == "*":
                in_block = True
                index += 2
                continue
            cleaned.append(ch)
            index += 1
        result = "".join(cleaned).rstrip()
        if result.strip():
            out.append(result)
        elif not raw_line.strip() and out and out[-1] != "":
            out.append("")
    while out and not out[-1]:
        out.pop()
    return "\n".join(out) + "\n"


def shader_has_comment(text: str) -> bool:
    """True when a shader carries a ``//`` or ``/*`` comment outside a string literal."""
    in_block = False
    for raw_line in text.splitlines():
        index = 0
        length = len(raw_line)
        in_string = False
        while index < length:
            ch = raw_line[index]
            nxt = raw_line[index + 1] if index + 1 < length else ""
            if in_block:
                if ch == "*" and nxt == "/":
                    in_block = False
                    index += 2
                else:
                    index += 1
                continue
            if in_string:
                if ch == "\\" and index + 1 < length:
                    index += 2
                    continue
                if ch == '"':
                    in_string = False
                index += 1
                continue
            if ch == '"':
                in_string = True
                index += 1
                continue
            if ch == "/" and nxt in ("/", "*"):
                return True
            index += 1
    return False


def sanitize_po(text: str) -> str:
    """Strips translator notes, source references and generator headers from a catalog.

    Only ``#, fuzzy`` survives: ``Core/Localization/TranslationLoader.gd`` uses it to skip an
    unconfirmed entry, while every other ``#`` line is authoring commentary.
    """
    out: list[str] = []
    for raw_line in text.lstrip("\ufeff").splitlines():
        line = raw_line.strip()
        if not line:
            if out and out[-1] != "":
                out.append("")
            continue
        if line.startswith("#"):
            if line.startswith("#,") and "fuzzy" in line:
                out.append("#, fuzzy")
            continue
        out.append(line)
    while out and not out[-1]:
        out.pop()
    return "\n".join(out) + "\n"


def sanitize_features_json(text: str) -> str:
    """Replaces the feature-flag authoring prose while keeping valid JSON and rollout values.

    ``Core/FeatureFlags.gd`` requires a non-empty ``description`` and, for a staged rollout, a
    ``canary`` reason, so the values become ``"-"`` instead of being deleted.
    """
    try:
        data = json.loads(text)
    except json.JSONDecodeError as problem:
        raise PckError(f"features.json is not valid JSON: {problem}") from problem
    flags = data.get("flags") if isinstance(data, dict) else None
    if isinstance(flags, dict):
        for entry in flags.values():
            if not isinstance(entry, dict):
                continue
            if "description" in entry:
                entry["description"] = "-"
            if "canary" in entry:
                entry["canary"] = "-"
    return json.dumps(data, indent="\t", ensure_ascii=False) + "\n"


def sanitize_text_resource(text: str) -> str:
    """Drops ``;`` comment lines from an uncompiled ``.tscn``/``.tres`` text resource."""
    lines = [line for line in text.splitlines() if not line.lstrip().startswith(";")]
    return "\n".join(lines) + "\n"



# metadata sanitizers
CLASS_BLOCK = re.compile(r"\{[^{}]*\}")
CLASS_PATH = re.compile(r'"path"\s*:\s*"([^"]*)"')
GODOT_PATH_REFERENCE = re.compile(r'"(res://[^"]+)"')


def sanitize_class_cache(text: str, retained: set[str]) -> tuple[str, int]:
    """Drops global-class entries whose script was not exported."""
    blocks = list(CLASS_BLOCK.finditer(text))
    if not blocks:
        return text, 0
    kept: list[str] = []
    removed = 0
    for match in blocks:
        block = match.group(0)
        path_match = CLASS_PATH.search(block)
        if path_match and not keep_source_path(path_match.group(1), retained):
            removed += 1
            continue
        kept.append(block)
    if removed == 0:
        return text, 0
    return "list=[" + ", ".join(kept) + "]\n", removed


def sanitize_uid_cache(data: bytes, retained: set[str]) -> tuple[bytes, int]:
    """Drops UID cache entries whose file was not exported."""
    if len(data) < 4:
        return data, 0
    count = struct.unpack_from("<I", data, 0)[0]
    pos = 4
    kept: list[tuple[int, bytes, str]] = []
    removed = 0
    for _ in range(count):
        if pos + 12 > len(data):
            raise PckError("uid_cache.bin: truncated entry header")
        uid, path_len = struct.unpack_from("<QI", data, pos)
        pos += 12
        if pos + path_len > len(data):
            raise PckError("uid_cache.bin: truncated entry path")
        raw_path = data[pos:pos + path_len]
        pos += path_len
        path = raw_path.decode("utf-8", errors="replace")
        if not keep_source_path(path, retained):
            removed += 1
            continue
        kept.append((uid, raw_path, path))
    if pos != len(data):
        raise PckError(f"uid_cache.bin: unexpected trailing bytes at {pos} of {len(data)}")
    if removed == 0:
        return data, 0
    out = bytearray(struct.pack("<I", len(kept)))
    for uid, raw_path, _path in kept:
        out.extend(struct.pack("<QI", uid, len(raw_path)))
        out.extend(raw_path)
    return bytes(out), removed


def sanitize_project_binary(data: bytes) -> tuple[bytes, list[str]]:
    """Removes editor-only settings from ``project.binary`` (ECFG variant map)."""
    if data[:4] != b"ECFG":
        raise PckError("project.binary has no ECFG header")
    count = struct.unpack_from("<I", data, 4)[0]
    pos = 8
    removed: list[str] = []
    kept: list[bytes] = []
    for _ in range(count):
        key_len = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        key_bytes = data[pos:pos + key_len]
        pos += key_len
        key = key_bytes.decode("utf-8", errors="replace")
        value_len = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        value = data[pos:pos + value_len]
        pos += value_len
        if key.startswith(("editor_plugins/", "file_customization/", "debug/gdscript/warnings/")):
            removed.append(key)
            continue
        kept.append(struct.pack("<I", key_len) + key_bytes + struct.pack("<I", value_len) + value)
    if pos != len(data):
        raise PckError(f"project.binary: unexpected trailing bytes at {pos} of {len(data)}")
    if not removed:
        return data, []
    return (b"ECFG" + struct.pack("<I", len(kept)) + b"".join(kept)), removed


def sanitize_extension_list(text: str, retained: set[str]) -> tuple[str, int]:
    """Drops extension lines that point at files excluded from the export."""
    kept: list[str] = []
    removed = 0
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line:
            continue
        if not keep_source_path(line, retained):
            removed += 1
            continue
        kept.append(line)
    if removed == 0:
        return text, 0
    return "\n".join(kept) + ("\n" if kept else ""), removed



# scrub
def collect_godot_references(entries: list[PckEntry]) -> set[str]:
    """Every ``res://.godot/...`` target named by a retained ``.remap`` or ``.import``."""
    references: set[str] = set()
    for entry in entries:
        if not (entry.path.endswith(".remap") or entry.path.endswith(".import")):
            continue
        text = entry.data.decode("utf-8", errors="replace")
        for match in GODOT_PATH_REFERENCE.finditer(text):
            references.add(match.group(1).removeprefix("res://"))
    return references


def scrub_entries(pack: Pck) -> tuple[Pck, list[str]]:
    """Returns a cleaned copy of ``pack`` plus one-line notes about what changed."""
    kept: list[PckEntry] = []
    dropped = 0
    for entry in pack.entries:
        if is_excluded(entry.path):
            dropped += 1
            continue
        kept.append(entry.copy())
    shaders = 0
    catalogs = 0
    flags = 0
    resources = 0
    for entry in kept:
        if entry.path.endswith(".gdshader"):
            text = entry.data.decode("utf-8")
            cleaned = sanitize_shader(text)
            if cleaned != text:
                entry.data = cleaned.encode("utf-8")
                shaders += 1
        elif entry.path.endswith(".po"):
            text = entry.data.decode("utf-8-sig")
            cleaned = sanitize_po(text)
            if cleaned != text:
                entry.data = cleaned.encode("utf-8")
                catalogs += 1
        elif entry.path == "Data/json/features.json":
            text = entry.data.decode("utf-8")
            cleaned = sanitize_features_json(text)
            if cleaned != text:
                entry.data = cleaned.encode("utf-8")
                flags += 1
        elif entry.path.endswith((".tscn", ".tres")):
            text = entry.data.decode("utf-8", errors="replace")
            cleaned = sanitize_text_resource(text)
            if cleaned != text:
                entry.data = cleaned.encode("utf-8")
                resources += 1
    references = collect_godot_references(kept)
    pruned = 0
    filtered: list[PckEntry] = []
    for entry in kept:
        if entry.path.startswith((".godot/exported/", ".godot/imported/")):
            if entry.path not in references:
                pruned += 1
                continue
        filtered.append(entry)
    retained = {entry.path for entry in filtered}
    metadata = 0
    for entry in filtered:
        if entry.path == ".godot/global_script_class_cache.cfg":
            text = entry.data.decode("utf-8", errors="replace")
            cleaned_text, removed = sanitize_class_cache(text, retained)
            if removed:
                entry.data = cleaned_text.encode("utf-8")
                metadata += 1
        elif entry.path == ".godot/uid_cache.bin":
            cleaned_bytes, removed = sanitize_uid_cache(entry.data, retained)
            if removed:
                entry.data = cleaned_bytes
                metadata += 1
        elif entry.path == "project.binary":
            cleaned_bytes, removed_keys = sanitize_project_binary(entry.data)
            if removed_keys:
                entry.data = cleaned_bytes
                metadata += 1
        elif entry.path == ".godot/extension_list.cfg":
            text = entry.data.decode("utf-8", errors="replace")
            cleaned_text, removed = sanitize_extension_list(text, retained)
            if removed:
                entry.data = cleaned_text.encode("utf-8")
                metadata += 1
    cleaned_pack = Pck(pack.version, pack.ver_major, pack.ver_minor, pack.ver_patch,
                       pack.flags, filtered)
    note = (
        f"{len(pack.entries)} files -> {len(filtered)}; {dropped} excluded file(s) removed, "
        f"{shaders} shader(s), {catalogs} catalog(s), {flags} flag file(s), "
        f"{resources} text resource(s) cleaned, {pruned} orphan(s) pruned, "
        f"{metadata} metadata file(s) scrubbed"
    )
    return cleaned_pack, [note]



# audit
def project_binary_keys(data: bytes) -> list[str]:
    """The setting names stored in a ``project.binary``."""
    if data[:4] != b"ECFG":
        raise PckError("project.binary has no ECFG header")
    count = struct.unpack_from("<I", data, 4)[0]
    pos = 8
    keys: list[str] = []
    for _ in range(count):
        key_len = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        keys.append(data[pos:pos + key_len].decode("utf-8", errors="replace"))
        pos += key_len
        value_len = struct.unpack_from("<I", data, pos)[0]
        pos += 4 + value_len
    return keys


def _audit_text(entry: PckEntry, text: str, problems: list[str]) -> None:
    match = SUSPICIOUS.search(text)
    if match:
        problems.append(f"{entry.path}: carries internal marker {match.group(0)!r}")


def _audit_feature_flags(entry: PckEntry, problems: list[str]) -> None:
    """Checks the shipped flag table: valid JSON and no authoring prose left."""
    text = entry.data.decode("utf-8", errors="replace")
    _audit_text(entry, text, problems)
    try:
        data = json.loads(text)
    except json.JSONDecodeError as problem:
        problems.append(f"{entry.path}: invalid JSON ({problem})")
        return
    flags = data.get("flags") if isinstance(data, dict) else None
    if not isinstance(flags, dict):
        problems.append(f"{entry.path}: missing the 'flags' object")
        return
    for name, flag in sorted(flags.items()):
        if not isinstance(flag, dict):
            problems.append(f"{entry.path}: flag {name!r} is not an object")
            continue
        if flag.get("description") != "-":
            problems.append(f"{entry.path}: flag {name!r} description is not '-'")
        if "canary" in flag and flag.get("canary") != "-":
            problems.append(f"{entry.path}: flag {name!r} canary is not '-'")


def audit_pack(pack: Pck) -> list[str]:
    """Every leak an unpacker could read out of ``pack``; empty means clean."""
    problems: list[str] = []
    retained = {entry.path for entry in pack.entries}
    references = collect_godot_references(pack.entries)
    for entry in pack.entries:
        if is_excluded(entry.path):
            problems.append(f"{entry.path}: development-only file is in the export")
        if entry.path.endswith(".gd"):
            problems.append(f"{entry.path}: raw GDScript shipped (use Binary Tokens export mode)")
        elif entry.path.endswith(".gdshader"):
            text = entry.data.decode("utf-8", errors="replace")
            if shader_has_comment(text):
                problems.append(f"{entry.path}: shader still carries comments")
            _audit_text(entry, text, problems)
        elif entry.path.endswith(".po"):
            text = entry.data.decode("utf-8", errors="replace")
            for line in text.splitlines():
                stripped = line.strip()
                if stripped.startswith("#") and not (
                    stripped.startswith("#,") and "fuzzy" in stripped
                ):
                    problems.append(f"{entry.path}: catalog comment line {stripped[:50]!r}")
                    break
            _audit_text(entry, text, problems)
        elif entry.path.endswith((".tscn", ".tres")):
            text = entry.data.decode("utf-8", errors="replace")
            if any(line.lstrip().startswith(";") for line in text.splitlines()):
                problems.append(f"{entry.path}: text resource still carries comments")
            _audit_text(entry, text, problems)
        elif entry.path == "Data/json/features.json":
            _audit_feature_flags(entry, problems)
        elif entry.path.endswith(TEXT_SUFFIXES):
            _audit_text(entry, entry.data.decode("utf-8", errors="replace"), problems)
        if entry.path.startswith((".godot/exported/", ".godot/imported/")):
            if entry.path not in references:
                problems.append(f"{entry.path}: orphaned engine cache entry")


    for entry in pack.entries:
        if entry.path == ".godot/global_script_class_cache.cfg":
            text = entry.data.decode("utf-8", errors="replace")
            for path_match in CLASS_PATH.finditer(text):
                if not keep_source_path(path_match.group(1), retained):
                    problems.append(
                        f"{entry.path}: names unexported class path {path_match.group(1)!r}"
                    )
            _audit_text(entry, text, problems)
        elif entry.path == ".godot/uid_cache.bin":
            data = entry.data
            if len(data) >= 4:
                count = struct.unpack_from("<I", data, 0)[0]
                pos = 4
                for _ in range(count):
                    if pos + 12 > len(data):
                        problems.append(f"{entry.path}: truncated UID cache")
                        break
                    _uid, path_len = struct.unpack_from("<QI", data, pos)
                    pos += 12
                    path = data[pos:pos + path_len].decode("utf-8", errors="replace")
                    pos += path_len
                    if not keep_source_path(path, retained):
                        problems.append(f"{entry.path}: names unexported UID path {path!r}")
        elif entry.path == "project.binary":
            try:
                keys = project_binary_keys(entry.data)
            except PckError as problem:
                problems.append(f"{entry.path}: {problem}")
                continue
            for key in keys:
                if key.startswith(("editor_plugins/", "file_customization/", "debug/gdscript/warnings/")):
                    problems.append(f"{entry.path}: carries editor setting {key!r}")
            _audit_text(entry, entry.data.decode("latin-1"), problems)
        elif entry.path == ".godot/extension_list.cfg":
            text = entry.data.decode("utf-8", errors="replace")
            for line in text.splitlines():
                if line.strip() and not keep_source_path(line.strip(), retained):
                    problems.append(f"{entry.path}: names unexported extension {line.strip()!r}")
    return problems


def strip_gd_comment(line: str) -> str:
    """The code part of one GDScript line, with a trailing ``#`` comment removed."""
    out: list[str] = []
    index = 0
    length = len(line)
    in_string = False
    quote = ""
    while index < length:
        ch = line[index]
        if in_string:
            out.append(ch)
            if ch == "\\" and index + 1 < length:
                out.append(line[index + 1])
                index += 2
                continue
            if ch == quote:
                in_string = False
            index += 1
            continue
        if ch in "\"'":
            in_string = True
            quote = ch
            out.append(ch)
            index += 1
            continue
        if ch == "#":
            break
        out.append(ch)
        index += 1
    return "".join(out)


def gd_string_literals(text: str) -> list[tuple[int, str]]:
    """Every GDScript string literal as ``(line_number, literal)``, comments excluded."""
    literals: list[tuple[int, str]] = []
    index = 0
    length = len(text)
    line_no = 1
    while index < length:
        ch = text[index]
        if ch == "\n":
            line_no += 1
            index += 1
            continue
        if ch == "#":
            while index < length and text[index] != "\n":
                index += 1
            continue
        if ch in "\"'":
            quote = ch
            triple = text.startswith(quote * 3, index)
            start_line = line_no
            index += 3 if triple else 1
            out: list[str] = []
            while index < length:
                current = text[index]
                if current == "\\" and index + 1 < length:
                    following = text[index + 1]
                    out.append(following)
                    if following == "\n":
                        line_no += 1
                    index += 2
                    continue
                if triple and text.startswith(quote * 3, index):
                    index += 3
                    break
                if not triple and current == quote:
                    index += 1
                    break
                if current == "\n":
                    if not triple:
                        break
                    line_no += 1
                out.append(current)
                index += 1
            literals.append((start_line, "".join(out)))
            continue
        index += 1
    return literals


def audit_sources(root: pathlib.Path) -> list[str]:
    """String literals in shipped scripts, which survive decompiled ``.gdc`` bytecode."""
    problems: list[str] = []
    for directory in ("Core", "Managers", "Scenes", "Skills", "Data"):
        base = root / directory
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*.gd")):
            text = path.read_text(encoding="utf-8", errors="replace")
            for line_no, literal in gd_string_literals(text):
                if SUSPICIOUS.search(literal):
                    problems.append(
                        f"{path.relative_to(root).as_posix()}:{line_no}: "
                        f"string literal carries {literal[:60]!r}"
                    )
    return problems



# file targets
def resolve_pack_targets(export_path: pathlib.Path) -> list[pathlib.Path]:
    """The files to rewrite/audit for a Godot export path (html, pck, executable or bundle)."""
    if export_path.is_dir():
        packs = sorted(export_path.rglob("*.pck"))
        if packs:
            return packs
        bundles = sorted(export_path.rglob("Contents/MacOS/*"))
        return [candidate for candidate in bundles if candidate.is_file()]
    suffix = export_path.suffix.lower()
    if suffix == ".pck":
        return [export_path]
    if suffix in (".html", ".htm"):
        sibling = export_path.with_suffix(".pck")
        return [sibling] if sibling.is_file() else []
    sibling = export_path.with_suffix(".pck")
    if sibling.is_file():
        return [sibling]
    if export_path.is_file():
        with open(export_path, "rb") as handle:
            head = handle.read(4)
            handle.seek(0, 2)
            size = handle.tell()
            handle.seek(max(0, size - 4))
            tail = handle.read(4)
        if head == PACK_HEADER_MAGIC or tail == PACK_HEADER_MAGIC:
            return [export_path]
    return []


def scrub_path(target: pathlib.Path) -> list[str]:
    """Sanitizes one pack file in place (standalone or embedded in an executable)."""
    original = target.read_bytes()
    start, _size = locate_pack(original)
    pack = parse_pck(original, start)
    cleaned, notes = scrub_entries(pack)
    rebuilt = build_pck(cleaned)
    if start == 0 and len(original) > 0 and _size == len(original):
        new_data = rebuilt
    else:
        pad = (8 - (len(rebuilt) + 12) % 8) % 8
        body = rebuilt + b"\x00" * pad
        new_data = original[:start] + body + struct.pack("<Q", len(body)) + PACK_HEADER_MAGIC
    if new_data == original:
        return [f"{target}: already clean ({notes[0]})"]
    with open(target, "wb") as handle:
        handle.write(new_data)
    return [f"{target}: scrubbed ({notes[0]})"]



def audit_path(target: pathlib.Path) -> list[str]:
    """Every pack-only leak in one pack file; empty means clean."""
    data = target.read_bytes()
    start, _size = locate_pack(data)
    pack = parse_pck(data, start)
    return [f"{target}: {problem}" for problem in audit_pack(pack)]


def run(mode: str, export_path: pathlib.Path) -> int:
    targets = resolve_pack_targets(export_path)
    if not targets:
        print(f"sanitize_export: no Godot pack found for {export_path}")
        return 2
    if mode == "scrub":
        for target in targets:
            try:
                for line in scrub_path(target):
                    print(line)
            except PckError as problem:
                print(f"sanitize_export: {target}: {problem}")
                return 1
        return 0
    leaks: list[str] = []
    for target in targets:
        try:
            leaks.extend(audit_path(target))
        except PckError as problem:
            print(f"sanitize_export: {target}: {problem}")
            return 1
    if REPO_ROOT.is_dir():
        leaks += [f"source: {problem}" for problem in audit_sources(REPO_ROOT)]
    if leaks:
        for leak in leaks:
            print(f"LEAK  {leak}")
        print(f"sanitize_export: {len(leaks)} leak(s) found in {len(targets)} pack(s)")
        return 1
    print(f"sanitize_export: clean ({len(targets)} pack(s) audited)")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Scrub or audit an exported Godot pack for development artifacts."
    )
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--scrub", metavar="PATH", help="Rewrite a pack in place from an export path.")
    group.add_argument("--audit", metavar="PATH", help="Fail if the pack still leaks anything.")
    args = parser.parse_args(argv)
    export_path = pathlib.Path(args.scrub or args.audit)
    return run("scrub" if args.scrub else "audit", export_path)


if __name__ == "__main__":
    sys.exit(main())
