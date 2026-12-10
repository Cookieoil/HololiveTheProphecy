#!/usr/bin/env python3
"""Ask one question about `Data/json/` without loading the file into the conversation.

    python Tools/data_lookup.py --files
    python Tools/data_lookup.py skills.json                      # the ids, with a one-line shape each
    python Tools/data_lookup.py skills.json striker_1            # one entry, whole
    python Tools/data_lookup.py skills.json --where action=apply_status

Why this exists: `Data/json/skills.json` is one object per id and a hand edit touches one of them,
but reading it whole spends a context window on the fifteen entries that are not being changed -
the "just-in-time retrieval" half of context engineering, where the tool answers the narrow
question instead of shipping the file. The cap is the same rule `Tools/digest.ps1` follows: a long
result is cut with a note and the file stays one read away.

Nested fields are reachable with a dotted path (`--where effects.action=apply_status` matches an
entry with any list element whose `action` is that value), which is what makes a question like
"which skills apply Gloom" one call instead of a search across the file.

Exit codes: 0 the question was answered, 1 the file, entry or field does not exist.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import sys

DATA_DIR_RELATIVE = pathlib.PurePosixPath("Data/json")
# The same budget the MCP wrapper applies, so a lookup reads the same by hand or through a tool:
# an entry that runs past it is cut with a note naming the file rather than silently shortened.
MAX_CHARS = 6000
# How many scalar fields a listing row shows before the rest is a count: enough to recognise an
# entry by, short enough that fifteen of them still fit a screen.
LISTING_FIELDS = 3
# One field's text, cut: a `description` is prose and would otherwise make the listing a paragraph
# per entry, which is the file-read this tool exists to avoid.
LISTING_VALUE_CHARS = 32


class LookupError(ValueError):
    """A question this tool cannot answer; reported to the caller as the one line to fix."""


def data_dir(root: pathlib.Path) -> pathlib.Path:
    """`Data/json/` under the given root, or a refusal naming what is missing."""
    directory = root.joinpath(*DATA_DIR_RELATIVE.parts)
    if not directory.is_dir():
        raise LookupError(f"no {DATA_DIR_RELATIVE.as_posix()}/ under {root} - pass --root")
    return directory


def json_files(root: pathlib.Path) -> list[pathlib.Path]:
    """Every data file, in a stable order, so `--files` and a refusal agree about the set."""
    return sorted(path for path in data_dir(root).glob("*.json") if path.is_file())


def load(root: pathlib.Path, name: str) -> tuple[pathlib.Path, object]:
    """The named data file parsed; a name that is not a plain file in `Data/json/` is refused."""
    levels = ", ".join(path.name for path in json_files(root))
    if not name.endswith(".json") or "/" in name or "\\" in name or name == ".json":
        raise LookupError(f"`{name}` is not a data file name; one of: {levels}")
    path = data_dir(root) / name
    if not path.is_file():
        raise LookupError(f"no {DATA_DIR_RELATIVE.as_posix()}/{name}; one of: {levels}")
    try:
        return path, json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as problem:
        raise LookupError(f"{DATA_DIR_RELATIVE.as_posix()}/{name} cannot be read: {problem}") from problem


def entries(document: object) -> list[tuple[str, object]]:
    """The document's entries as `(id, entry)`: object keys, or list positions for an array root."""
    if isinstance(document, dict):
        return [(str(key), value) for key, value in document.items()]
    if isinstance(document, list):
        return [(str(index), value) for index, value in enumerate(document)]
    raise LookupError("the data file holds neither an object of entries nor a list of them")


def leaf_values(value: object, path: str) -> list[object]:
    """Every value `path` reaches: a dotted path, traversing lists at each step."""
    if isinstance(value, list):
        found: list[object] = []
        for item in value:
            found.extend(leaf_values(item, path))
        return found
    head, _, rest = path.partition(".")
    if not isinstance(value, dict) or head not in value:
        return []
    if rest:
        return leaf_values(value[head], rest)
    return [value[head]]


def matches(entry: object, field_path: str, wanted: str) -> bool:
    """Whether any value at `field_path` equals `wanted`, compared as text so `1` finds `1.0`."""
    for found in leaf_values(entry, field_path):
        if isinstance(found, (dict, list)):
            continue
        if str(found) == wanted:
            return True
    return False


def summarise(entry: object) -> str:
    """The handful of scalar fields that make a listing row recognisable, cut to one screen."""
    if not isinstance(entry, dict):
        return type(entry).__name__
    shown: list[str] = []
    for key, value in entry.items():
        if isinstance(value, (dict, list)):
            continue
        text = str(value)
        if len(text) > LISTING_VALUE_CHARS:
            text = text[:LISTING_VALUE_CHARS - 3] + "..."
        shown.append(f"{key}={text}")
        if len(shown) >= LISTING_FIELDS:
            break
    nested = sum(1 for value in entry.values() if isinstance(value, (dict, list)))
    if nested:
        shown.append(f"+{nested} nested")
    return ", ".join(shown)


def cap(text: str, name: str) -> str:
    """The head of a long answer, with the note that keeps a cut from reading as complete."""
    if len(text) <= MAX_CHARS:
        return text
    return (f"{text[:MAX_CHARS]}\n... truncated at {MAX_CHARS} characters; "
            f"read the whole entry at {DATA_DIR_RELATIVE.as_posix()}/{name}")


def answer(root: pathlib.Path, name: str, entry_id: str | None, where: str | None) -> str:
    """The one answer the arguments ask for, as text."""
    path, document = load(root, name)
    roots = entries(document)
    if where is not None:
        field_path, separator, wanted = where.partition("=")
        if not separator or not field_path.strip():
            raise LookupError("`--where` needs `field=value`, e.g. --where action=apply_status")
        found = [identifier for identifier, value in roots
                 if matches(value, field_path.strip(), wanted.strip())]
        if not found:
            raise LookupError(f"no entry in {name} has {field_path.strip()} = {wanted.strip()}")
        return (f"{len(found)} entry(ies) in {name} with {field_path.strip()} = {wanted.strip()}:\n"
                + "\n".join(found))
    if entry_id is None:
        width = max((len(identifier) for identifier, _ in roots), default=1)
        rows = [f"{identifier.ljust(width)}  {summarise(value)}" for identifier, value in roots]
        return f"{len(rows)} entry(ies) in {name}:\n" + "\n".join(rows)
    for identifier, value in roots:
        if identifier == entry_id:
            return cap(json.dumps(value, indent=2, ensure_ascii=False), name)
    raise LookupError(f"no entry `{entry_id}` in {name}; ids: "
                      + ", ".join(identifier for identifier, _ in roots))


def file_listing(root: pathlib.Path) -> str:
    """The names a caller may ask about, with how many entries each holds."""
    lines: list[str] = []
    for path in json_files(root):
        try:
            count = len(entries(json.loads(path.read_text(encoding="utf-8"))))
            lines.append(f"{path.name}  ({count} entry(ies))")
        except (OSError, ValueError, LookupError):
            lines.append(f"{path.name}  (unreadable)")
    return f"{len(lines)} data file(s) in {DATA_DIR_RELATIVE.as_posix()}:\n" + "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", nargs="?", help="A data file name, e.g. skills.json.")
    parser.add_argument("entry", nargs="?", help="An entry id; omitted lists every id.")
    parser.add_argument("--where", help="`field=value`, dotted for nested fields; lists matching ids.")
    parser.add_argument("--files", action="store_true", help="List the data files instead.")
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    args = parser.parse_args(argv)
    root = args.root.resolve()
    try:
        if args.files or args.file is None:
            print(file_listing(root))
            return 0
        print(answer(root, args.file, args.entry, args.where))
        return 0
    except LookupError as refusal:
        print(f"data_lookup: {refusal}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
