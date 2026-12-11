#!/usr/bin/env python3
"""One compact block for a symbol or a script: its index row, map doc, callers and suites.

    python Tools/context_pack.py get_effective_value
    python Tools/context_pack.py Core/Card.gd
    python Tools/context_pack.py Card --limit 6 --json

Why this exists next to the four tools it wraps: answering "what is this, and what breaks if I
touch it" is `Docs/symbols.tsv`, then `Docs/map/`, then `Tools/find_refs.py`, then
`Tools/affected_tests.py` - four calls whose raw output is mostly lines the next turn does not
need, and the tokens are spent before anyone knows which call mattered. This prints the answer
once and bounded: the declaration's range and its generated docstring, the callers with the
declaration each sits in, the suites a change reaches, and the `path:start-end` to read. Nothing
here is new information - it is the same index and the same rules, packaged so one call replaces
four.

The budget is the point. `--limit` caps caller lines and public members (default 12) and the
remainder is a count rather than a dump, so a hot symbol costs a screen and not a file. `--json`
is the same answer for a caller that wants to index it.

The `zone:` line is the third thing a reader needs before opening a file, and the one the review
only states afterwards: `trunk` means read it line by line (a shared seam, or a fan-in the map
measures), `leaf` means skim it once the gates are green. The same rules decide both, so
`Tools/DiffReviewParser.gd` owns them and this file mirrors them with a test that fails if the two
drift.

Exit codes: 0 a block was printed, 1 the argument names nothing in the tree, 2 the argument is
not a symbol name.
"""

from __future__ import annotations

import argparse
import importlib.util
import json
import os
import pathlib
import re
import sys
from types import ModuleType

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
INDEX_RELATIVE = pathlib.Path("Docs") / "symbols.tsv"
MAP_DIR_RELATIVE = pathlib.Path("Docs") / "map"
IDENTIFIER = re.compile(r"^[A-Za-z_]\w*$")
LOCATION = re.compile(r"^(?P<path>.+):(?P<start>\d+)-(?P<end>\d+)$")
PAGE_TITLE = re.compile(r"^# `(?P<path>[^`]+)`(?:\s+—\s+(?P<shape>.+))?$")
PAGE_SUMMARY = re.compile(r"^> (?P<text>.+)$")
PAGE_BULLET = re.compile(r"^- L(?P<start>\d+)(?:-(?P<end>\d+))? `(?P<name>[^`]+)`(?P<rest>.*)$")
MAX_DOC = 200
SKIPPED_PARTS = frozenset({".git", ".godot", ".venv", "node_modules"})
# The review tier, mirrored from `Tools/DiffReviewParser.gd` so one change reads the same before the
# edit as it does in the second pass. It is a deliberate duplicate, and `context_pack_test.py` parses
# the GDScript constants back out, so a rule that moves in one file and not the other is a red test
# rather than a tier that quietly disagrees with the review.
TRUNK_PREFIXES = ("Core/", "Managers/", ".github/workflows/")
TRUNK_FILES = (
    "project.godot",
    "Data/json/config.json",
    "Managers/EventBus.gd",
    "Skills/EffectBlock.gd",
    "Scenes/BattleScene/BattleScene.gd",
    "Scenes/BattleScene/BattleScene.tscn",
)
TRUNK_FAN_IN = 5
TIER_TRUNK = "trunk"
TIER_LEAF = "leaf"


def load_tool(name: str) -> ModuleType:
    """A sibling tool imported by path, so its rules stay in one file instead of a second copy."""
    spec = importlib.util.spec_from_file_location(f"tools_{name}", TOOLS_DIR / f"{name}.py")
    if spec is None or spec.loader is None:
        raise ImportError(f"cannot load {TOOLS_DIR / (name + '.py')}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def read_index(root: pathlib.Path) -> dict[str, list[dict[str, str]]]:
    """`symbol -> [row]` from the generated index, each row carrying its own path and range."""
    symbols: dict[str, list[dict[str, str]]] = {}
    index = root / INDEX_RELATIVE
    if not index.is_file():
        return symbols
    for line in index.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("#") or not line.strip():
            continue
        fields = line.split("\t")
        if len(fields) < 3:
            continue
        match = LOCATION.match(fields[2])
        if match is None:
            continue
        symbols.setdefault(fields[0], []).append(
            {
                "name": fields[0],
                "kind": fields[1],
                "path": match.group("path"),
                "start": match.group("start"),
                "end": match.group("end"),
                "detail": fields[3].strip() if len(fields) > 3 else "",
            }
        )
    return symbols


def read_page(root: pathlib.Path, relative: str) -> dict[str, object]:
    """The condensed half of a script's generated page: its shape, summary, members and reach."""
    # The generator names a page after the script's stem (`Core/Card.gd` -> `Docs/map/Core/Card.md`).
    page = root / MAP_DIR_RELATIVE / pathlib.PurePosixPath(relative).with_suffix(".md")
    if not page.is_file():
        return {}
    info: dict[str, object] = {
        "page": page.relative_to(root).as_posix(),
        "members": [],
        "api": [],
        "shape": "",
        "summary": "",
    }
    members: list[dict[str, str]] = []
    api: list[dict[str, str]] = []
    section = ""
    for line in page.read_text(encoding="utf-8", errors="replace").splitlines():
        title = PAGE_TITLE.match(line)
        if title:
            info["path"] = title.group("path")
            info["shape"] = (title.group("shape") or "").strip()
            continue
        summary = PAGE_SUMMARY.match(line)
        if summary:
            info["summary"] = summary.group("text").strip()
            continue
        if line.startswith(("Uses:", "Used by:", "Loads:")):
            key, _, value = line.partition(":")
            info[key.lower().replace(" ", "_")] = [
                part.strip() for part in value.split(",") if part.strip() and part.strip() != "—"
            ]
            continue
        if line.endswith(":") and not line.startswith("-"):
            section = line.strip().rstrip(":")
            continue
        bullet = PAGE_BULLET.match(line)
        if bullet:
            entry = {
                "name": bullet.group("name"),
                "start": bullet.group("start"),
                "end": bullet.group("end") or bullet.group("start"),
                "rest": bullet.group("rest").strip(),
            }
            members.append(entry)
            if section == "Public API":
                api.append(entry)
    info["members"] = members
    info["api"] = api
    return info


def clip(text: str, limit: int = MAX_DOC) -> str:
    """One line, cut at a word: a wrapped block costs a line for every wrap it causes."""
    flat = " ".join(text.split())
    return flat if len(flat) <= limit else flat[: limit - 3].rstrip() + "..."


def symbol_doc(page: dict[str, object], name: str) -> str:
    """The map page's one-line doc for a member - the docstring the generator kept."""
    members = page.get("members")
    for entry in members if isinstance(members, list) else []:
        if not isinstance(entry, dict):
            continue
        member = str(entry.get("name", ""))
        # The page spells a member with its signature (`static reset_id_counter() -> void`), so
        # the name alone is the head of the entry, never the whole of it.
        head = member.split("(")[0].strip().split(" ")[-1]
        if member != name and head != name:
            continue
        _sig, _, text = str(entry.get("rest", "")).partition("—")
        return text.strip()
    return ""


def normalise(value: str) -> str:
    """A repository path as the tools spell it: forward slashes, no leading `./`."""
    cleaned = value.strip().strip('"').replace("\\", "/")
    while cleaned.startswith("./"):
        cleaned = cleaned[2:]
    return cleaned


def find_scripts(root: pathlib.Path, stem: str) -> list[str]:
    """Every `<stem>.gd` under the root, with the unindexed directories pruned rather than read."""
    found: list[str] = []
    for current, dirnames, filenames in os.walk(root):
        # Pruning in place is the difference between a stem lookup costing one walk of the tree
        # the reader cares about and one walk of `.git` plus `.godot` plus `node_modules`.
        dirnames[:] = sorted(part for part in dirnames if part not in SKIPPED_PARTS)
        if f"{stem}.gd" in filenames:
            found.append(pathlib.Path(current, f"{stem}.gd").relative_to(root).as_posix())
    return sorted(found)


def resolve_path(root: pathlib.Path, argument: str) -> str:
    """The repository-relative path an argument names, or `""` when it names nothing on disk."""
    cleaned = normalise(argument)
    if (root / cleaned).is_file():
        return cleaned
    # A bare stem (`Card`) is how a reader thinks of a script; the answer is only useful when
    # exactly one file answers to it, so an ambiguous stem resolves to nothing rather than a guess.
    stem = cleaned[:-3] if cleaned.endswith(".gd") else cleaned
    if not IDENTIFIER.match(stem):
        return ""
    matches = find_scripts(root, stem)
    return matches[0] if len(matches) == 1 else ""



def suites_for(root: pathlib.Path, paths: list[str]) -> list[str] | str:
    """The gdUnit4 suites a change to these paths reaches, or `ALL` when nothing can scope it."""
    affected = load_tool("affected_tests")
    suites = affected.load_suites(root)
    wanted, run_all = affected.resolve(root, paths, suites)
    return "ALL" if run_all else sorted(wanted)


def map_fan_in(page: dict[str, object]) -> int:
    """How many files the generated map says depend on this script - the measured blast radius."""
    used_by = page.get("used_by")
    return len(used_by) if isinstance(used_by, list) else 0


def read_zone(path: str, used_by: int) -> tuple[str, str]:
    """`(tier, why)` for one path: how hard the reader has to look, decided *before* the edit.

    The second-pass review states the same tier from the same map, but that is after the diff is
    written - and a reader deciding whether to open a file is exactly who pays for not knowing it is
    trunk. The rules run in the order the review runs them: a single-instance seam, then a trunk
    folder, then the fan-in the map measures. The last one is the check a folder guess cannot make -
    a leaf-looking scene with thirteen dependents is trunk by the codebase's own dependency graph.
    """
    if path in TRUNK_FILES:
        return TIER_TRUNK, "a single-instance seam wherever it sits - read it line by line"
    for prefix in TRUNK_PREFIXES:
        if path.startswith(prefix):
            return TIER_TRUNK, f"under {prefix} - read it line by line against its `Used by`"
    if used_by >= TRUNK_FAN_IN:
        return TIER_TRUNK, f"fan-in {used_by} in the map - read it line by line"
    return TIER_LEAF, f"fan-in {used_by} - skim once the gates are green and its suites pass"


def strictest_zone(root: pathlib.Path, primary: str, primary_fan_in: int, others: list[str]) -> tuple[str, str]:
    """`(tier, why)` for a name declared more than once: trunk if *any* declaration is trunk.

    The suites already escalate over every declaration, because the blast radius is the number this
    block exists to get right; the tier has to escalate with them, or a symbol whose second
    declaration sits in `Core/` would read as safe to skim. `primary_fan_in` is the page the caller
    already read, so the declaration `path` and `fan_in` report costs no second read.
    """
    tier, why = read_zone(primary, primary_fan_in)
    if tier == TIER_TRUNK:
        return tier, why
    for path in others:
        other_tier, other_why = read_zone(path, map_fan_in(read_page(root, path)))
        if other_tier == TIER_TRUNK:
            return other_tier, f"also declared in {path} - {other_why}"
    return tier, why


def pack_symbol(root: pathlib.Path, name: str, limit: int) -> dict[str, object]:
    """The block for one symbol: its declaration, its docstring, its callers and its suites."""
    rows = read_index(root).get(name, [])
    if not rows:
        return {}
    row = rows[0]
    page = read_page(root, row["path"])
    find_refs = load_tool("find_refs")
    callers, caller_files = find_refs.collect(root, name)
    # A name declared more than once (a shared `_init`, a method every subclass overrides) has its
    # suites taken over every declaration: scoping them to the first one would under-report the
    # blast radius, which is the single number this block exists to get right. The tier escalates with
    # them (`strictest_zone`), for the same reason; `fan_in` stays the page `path` names, and
    # `zone_why` says when another declaration is what promoted it to trunk.
    declaring = sorted({entry["path"] for entry in rows})
    tier, why = strictest_zone(
        root, row["path"], map_fan_in(page), [path for path in declaring if path != row["path"]],
    )
    return {
        "query": name,
        "kind": row["kind"],
        "path": row["path"],
        "range": f"{row['start']}-{row['end']}",
        "shape": str(page.get("shape", "")),
        "page": str(page.get("page", "")),
        "doc": clip(symbol_doc(page, name)),
        "zone": tier,
        "zone_why": why,
        "fan_in": map_fan_in(page),
        "also": [f"{r['path']}:{r['start']}-{r['end']}" for r in rows[1:]],
        "callers": callers,
        "caller_files": caller_files,
        "suites": suites_for(root, declaring),
        "limit": limit,
    }


def pack_path(root: pathlib.Path, relative: str, limit: int) -> dict[str, object]:
    """The block for one script: its page, its public API and the suites a change reaches."""
    page = read_page(root, relative)
    api = page.get("api")
    members = api if isinstance(api, list) else []
    tier, why = read_zone(relative, map_fan_in(page))
    return {
        "query": relative,
        "path": relative,
        "shape": str(page.get("shape", "")),
        "page": str(page.get("page", "")),
        "summary": clip(str(page.get("summary", ""))),
        "zone": tier,
        "zone_why": why,
        "fan_in": map_fan_in(page),
        "api": [
            {
                "name": str(entry["name"]),
                "range": f"{entry['start']}-{entry['end']}",
                "doc": clip(symbol_doc(page, str(entry["name"]))),
            }
            for entry in members
            if isinstance(entry, dict)
        ],
        "used_by": page.get("used_by", []),
        "uses": page.get("uses", []),
        "suites": suites_for(root, [relative]),
        "limit": limit,
    }


def format_list(values: object, limit: int) -> str:
    """A comma list capped at `limit` entries, with the remainder as a count."""
    if not isinstance(values, list) or not values:
        return "-"
    shown = [str(value) for value in values[:limit]]
    rest = len(values) - len(shown)
    return ", ".join(shown) + (f" ... +{rest} more" if rest > 0 else "")


def render_symbol(pack: dict[str, object]) -> list[str]:
    """The symbol block as report lines, in the order a reader asks the questions."""
    limit = int(pack.get("limit", 12))
    lines = [
        f"{pack['query']}  {pack['kind']}  {pack['path']}:{pack['range']}",
        f"  page:  {pack['page'] or '-'}  {('(' + str(pack['shape']) + ')') if pack['shape'] else ''}".rstrip(),
        f"  doc:   {pack['doc'] or '-'}",
        f"  zone:  {pack.get('zone', TIER_LEAF)}  {pack.get('zone_why', '')}".rstrip(),
    ]
    also = pack.get("also")
    if isinstance(also, list) and also:
        lines.append(f"  also:  {format_list(also, limit)} (the name is declared more than once)")
    callers = pack.get("callers")
    total = len(callers) if isinstance(callers, list) else 0
    lines.append(f"  calls: {total} line(s) in {pack['caller_files']} file(s)")
    for line in (callers or [])[:limit] if isinstance(callers, list) else []:
        lines.append(f"    {line}")
    if total > limit:
        lines.append(f"    ... {total - limit} more (raise --limit, or `python Tools/find_refs.py`)")
    suites = pack.get("suites")
    if suites == "ALL":
        lines.append("  tests: every suite (an autoload or unscoped edit - run -All)")
    else:
        lines.append(f"  tests: {format_list(suites, limit)}")
    return lines


def render_path(pack: dict[str, object]) -> list[str]:
    """The script block: shape, summary, public API, reach and suites on a bounded screen."""
    limit = int(pack.get("limit", 12))
    lines = [
        f"{pack['path']}  {pack['shape']}".rstrip(),
        f"  page:    {pack['page'] or '-'}",
        f"  summary: {pack['summary'] or '-'}",
        f"  zone:    {pack.get('zone', TIER_LEAF)}  {pack.get('zone_why', '')}".rstrip(),
    ]
    api = pack.get("api")
    entries = api if isinstance(api, list) else []
    lines.append(f"  api:     {len(entries)} public member(s)")
    for entry in entries[:limit]:
        if isinstance(entry, dict):
            lines.append(f"    L{entry['range']} {entry['name']}  — {entry['doc'] or '-'}")
    if len(entries) > limit:
        lines.append(f"    ... {len(entries) - limit} more (raise --limit)")
    used_by = pack.get("used_by")
    count = len(used_by) if isinstance(used_by, list) else 0
    lines.append(f"  used by: {count} file(s)  {format_list(used_by, limit)}")
    lines.append(f"  uses:    {format_list(pack.get('uses'), limit)}")
    suites = pack.get("suites")
    if suites == "ALL":
        lines.append("  tests:   every suite (an autoload or unscoped edit - run -All)")
    else:
        lines.append(f"  tests:   {format_list(suites, limit)}")
    return lines


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Print one compact context block for a symbol or a repository path.",
    )
    parser.add_argument("argument", help="A symbol (`get_effective_value`) or a path (`Core/Card.gd`).")
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument(
        "--limit",
        type=int,
        default=12,
        help="caller lines and public members printed before the rest is a count (default 12)",
    )
    parser.add_argument("--json", action="store_true", help="the same block as one JSON object")
    arguments = parser.parse_args(argv)

    root = (
        pathlib.Path(arguments.root).resolve()
        if arguments.root
        else TOOLS_DIR.parent
    )
    limit = max(arguments.limit, 1)
    query = arguments.argument.strip()
    path = resolve_path(root, query)

    pack: dict[str, object] = {}
    if path:
        pack = pack_path(root, path, limit)
    elif IDENTIFIER.match(query):
        pack = pack_symbol(root, query, limit)

    if not pack:
        if not IDENTIFIER.match(query) and not path:
            print(f"context_pack.py: `{query}` is neither a symbol nor a path in this tree.")
            return 2
        print(f"context_pack.py: `{query}` is not in {INDEX_RELATIVE.as_posix()} and names no file.")
        print(
            "  CHECK: the spelling; or regenerate the index with "
            "`godot --headless --path . --script res://Tools/gen_code_index.gd`."
        )
        return 1

    if arguments.json:
        print(json.dumps(pack, indent=2, ensure_ascii=False))
        return 0

    lines = render_symbol(pack) if "callers" in pack else render_path(pack)
    for line in lines:
        print(line)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
