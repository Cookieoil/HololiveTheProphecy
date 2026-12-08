#!/usr/bin/env python3
"""Anti-slop lint gate for the first-party GDScript in this repository.

This is the "back pressure" layer for the patterns an LLM reaches for when it
takes the shortest path to a green screen: imperative timers, frame pumping,
upward tree walks and Node types leaking into the pure-logic core. It also
ratchets file size, function size, function branching and `get_parent()` use
against Tools/slop_baseline.json, so a class can only shrink and a function can
only get flatter, never quietly grow into a god object one PR at a time.

Why a hand-written checker instead of gdlint: the rules here are architectural
(where a type may live, which APIs are banned outright), not formatting. Keeping
them in one small, dependency-free script means CI and preflight run exactly the
same gate with no install step.

Comments get the same treatment, because they are the one thing no compiler
checks: prose outlives the code it described (Core/DataLoader.gd once carried
`_build_config`'s doc on `_build_flags`). The rule is not "no comments" - the
`##` contract on a public symbol and a `#region` are what the generated map in
Docs/ is built from. It is that a comment has to earn its place: the shapes that
always rot are banned outright (a file-path header, a divider banner, a doc tag
git already owns, a hack rationalisation, commented-out code, and a `##` block on
a private declaration, which the generator drops and so publishes nowhere), and
the remaining `#` lines are ratcheted per file so they cannot grow back. The
`#region` / `#endregion` pairs themselves are checked for balance, because they
are read as the file's structure and an unmatched marker mislabels everything
below it.

`##` docs get a size rule too, because the essay that restates the body right
beside it is the comment that rots fastest. A member's `##` block (on a `func`/
`var`/`const`) is hard-capped and trimmed, never baselined; a file-header `##`
block (the class contract the map renders) is ratcheted per file so it may only
shrink. And the always-loaded steering docs (`AGENTS.md`, `.clinerules`) are
capped by bytes, because every AI turn pays for their whole length - so a rule
that needs more room puts its detail in `.agents/`, which is read on demand.

Usage:
    python Tools/line_godot_slop.py            # repo root inferred from this file
    python Tools/line_godot_slop.py --root .   # explicit root
    python Tools/line_godot_slop.py --strict   # warnings are fatal too
    python Tools/line_godot_slop.py --files Core/Card.gd Scenes/HUD/Bar.gd   # one edit's files

`--files` is the after-edit loop, not the gate: it lints only the scripts it is handed,
skips the checks that need the whole tree (the steering-doc caps and the stale-baseline
sweep) and says so on its first line, so a scoped pass can never be quoted as the gate.

Exit codes: 0 clean, 1 violations (or warnings with --strict).

Run it with --strict in CI: a stale ratchet entry is otherwise only a warning,
which leaves slack for the next PR to fill back in.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import sys

# Generated output, third-party code and scratch space are never linted.
EXCLUDED_PARTS = {"addons", ".godot", "Trash", "bin", "reports", "__pycache__"}

# Tests legitimately need real frames to let containers lay out, so the frame
# pump ban applies to shipped code only. Timers are still banned everywhere.
FRAME_PUMP_EXEMPT_PARTS = {"GDTest"}

# Banned outright in every first-party script (except where noted).
BANNED_PATTERNS = [
    (
        re.compile(r"create_timer\s*\("),
        (
            "banned `create_timer()`. Imperative timers race scene teardown and ignore "
            "Engine.time_scale. Use a Timer node, an AnimationPlayer track or a "
            "deterministic delta counter instead."
        ),
    ),
    (
        re.compile(r"await\s+get_tree\(\)\.process_frame"),
        (
            "banned `await get_tree().process_frame` frame pump. Fix initialization order "
            "explicitly via `_ready()`, dependency injection or signal readiness instead "
            "of waiting an arbitrary number of frames. (Tests are exempt.)"
        ),
    ),
    (
        re.compile(r"""get_node\s*\(\s*["']\.\."""),
        (
            "banned relative parent lookup `get_node(\"..\")`. Scenes must not reach "
            "upward into parent trees. Emit a typed signal upward or pass a reference "
            "downward via `@export`."
        ),
    ),
]

# Core/ is the pure-logic layer: RefCounted/Resource only, so it can be unit
# tested headlessly. The abstract UI contract is the single documented exception.
CORE_EXTENDS_BANNED = re.compile(
    r"^extends\s+(Node|Node2D|Node3D|Control|SceneTree|CanvasItem)\b"
)
CORE_EXTENDS_EXCEPTIONS = {
    "Core/GameUI.gd": "abstract UI contract that BattleScene implements",
}

BASELINE_RELATIVE = "Tools/slop_baseline.json"
DEFAULT_MAX_FILE_LINES = 900
DEFAULT_MAX_FUNCTION_LINES = 80
## Branching score of a function: 1 + one point per `if` / `elif` / `for` / `while` /
## `match` statement in its body. Line length alone cannot see nested spaghetti, and
## the complexity number is the one Slop Code Bench-style benches actually measure.
DEFAULT_MAX_COMPLEXITY = 12
## `get_parent()` walks upward into a tree the node does not own, so a file may only
## keep the calls it already had (the ratchet records them, nothing may be added).
DEFAULT_MAX_GET_PARENT = 0
## `#` comment lines a file may carry, excluding `##` doc lines and `#region`
## markers (those are the structure the generated map is built from). Comments are
## the one artifact no compiler checks, so the count ratchets down and a file may
## not grow past the ceiling: a change that wants more prose has to move it into a
## `##` contract on the symbol it describes, or delete it.
DEFAULT_MAX_COMMENTS = 12
## `##` doc lines on a single member (`func`/`var`/`const`/`signal`/`enum`). This is
## the one `##` shape that reliably turns into an essay - a step-by-step narration of
## the body, a history, an argument with a reviewer - because it sits right next to
## the code it restates. Kept short on purpose: the contract (what it does, its
## inputs) fits in a line or two, and the rest belongs in `#region` structure or the
## code. A hard ceiling, not a ratchet: an over-long member doc is trimmed, never
## baselined (`GameManager.setup_game` used to narrate its own steps here).
DEFAULT_MAX_SYMBOL_DOC_LINES = 8
## `##` lines in the file-header block (the class contract the generated map renders
## as the page's opening). A class contract legitimately runs longer than a member's,
## so it is a per-file ratchet rather than a fixed ceiling: whatever a file has now it
## may only shrink, and a new file starts at this ceiling. That freezes header bloat
## without forcing a rewrite of the descriptive pages that are genuinely useful.
DEFAULT_MAX_HEADER_DOC_LINES = 16
## The always-loaded steering docs and the byte cap each may grow to. Every AI turn pays
## for these in full, so they are the one place an appended paragraph is charged again on
## every request; the detail belongs in `.agents/`, read only when its branch fires. Kept
## generous enough that a real rule fits, tight enough that the file cannot turn into a
## manual (AGENTS.md had reached ~33 KB before this cap).
STEERING_DOC_CAPS = {
    "AGENTS.md": 16_000,
    ".clinerules": 8_000,
}

# --- comment hygiene ---------------------------------------------------------
# Only the shapes that *always* rot are banned, so a `#` line that states a real
# constraint keeps passing. Each pattern is checked against the comment text of a
# line (never against quoted literals), and against the whole line for the two
# shapes that have to open it.
## `# CardUI.gd` / `# res://Scenes/HUD/MoxieOrbUI.gd`: the path is the file's name.
FILE_PATH_HEADER = re.compile(r"^#+\s*(?:res://)?[A-Za-z0-9_/.\-]*\.gd\s*$")
## `# === Glow ===` / `# --- Helpers ---`: a section belongs in a `#region`, which
## the map actually lists, not in a run of punctuation no tool reads.
BANNER_COMMENT = re.compile(r"^#+\s*(?:[=\-*_]{3,}|[─━═]{2,})")
## `## @author` / `## @version`: git owns authorship and history, and
## CodeIndexParser.join_doc() already strips these tags out of every doc it renders.
DOC_METADATA = re.compile(r"^##\s*@(?:author|version)\b")
## A rationalisation for a brittle hack, or the instruction that arrived with
## copied code. The reason belongs in the comment; the excuse does not.
EXCUSE_COMMENT = re.compile(
    r"\b(?:workaround|band-?aid|kludge)\b"
    r"|\btemp(?:orary)?\s+(?:fix|hack|workaround|patch|band-?aid)\b"
    r"|\b(?:add|insert|put)\s+this\s+(?:to|into|in|before|after|at)\b"
    r"|\breplace\s+this\s+with\b",
    re.IGNORECASE,
)
## Code the author did not have the nerve to delete. Deliberately narrow: a prose
## comment that merely opens with "if" or "return" is not code.
COMMENTED_OUT_CODE = re.compile(
    r"^#+\s*(?:var|const|static var)\s+[A-Za-z_]\w*\s*[:=]"
    r"|^#+\s*(?:static\s+)?func\s+[A-Za-z_]\w*\s*\("
    r"|^#+\s*EventBus\.\w+"
    r"|^#+\s*(?:print|push_error|push_warning)\s*\("
    r"|^#+\s*await\s+\w"
)
## A `##` block that documents one of these is published nowhere: the generator
## drops a private function's doc (Tools/gen_code_index.gd, `_append_functions`),
## so the text can only rot unseen while still counting toward the file's size.
PRIVATE_DECLARATION = re.compile(r"^(?:static\s+)?(?:func|var|const)\s+_")
ANNOTATION_LINE = re.compile(r"^\s*@")
REGION_MARKERS = ("#region", "#endregion")
## The two halves, separately, for the balance check below.
REGION_OPEN = "#region"
REGION_CLOSE = "#endregion"
DOC_PREFIX = "##"

FUNC_START = re.compile(r"^(?:static )?func ([A-Za-z_][A-Za-z0-9_]*)\s*\(")
BRANCH_STATEMENT = re.compile(r"^(?:if|elif|for|while|match)\b")
GET_PARENT_CALL = re.compile(r"\bget_parent\s*\(")
# A function ends at the next top-level declaration. `##` starts a doc comment
# block that belongs to the next declaration, not to the function above it.
TOP_LEVEL = re.compile(
    r"^(?:func |static func |#region|#endregion|class_name|extends|@|const |var |enum |signal |##)"
)


def _iter_scripts(root: pathlib.Path, only: frozenset[str] | None = None):
    for path in sorted(root.rglob("*.gd")):
        if EXCLUDED_PARTS.intersection(path.parts):
            continue
        if only is not None and _rel(path, root) not in only:
            continue
        yield path


def _rel(path: pathlib.Path, root: pathlib.Path) -> str:
    return path.relative_to(root).as_posix()


def _normalise_selection(root: pathlib.Path, files) -> tuple[frozenset[str], list[str]]:
    """The repo-relative paths an explicit `--files` scope names, plus an error per path it cannot.

    A scope that silently matches nothing is the failure this guards: it would print a clean
    pass over zero files, which reads exactly like a green gate. So a path that names no file,
    or names generated code the lint never reads, is an error rather than a skip.
    """
    selected: set[str] = set()
    problems: list[str] = []
    resolved_root = root.resolve()
    for raw in files:
        text = str(raw).strip().replace("\\", "/")
        if text.startswith("res://"):
            text = text[6:]
        while text.startswith("./"):
            text = text[2:]
        candidate = (root / text).resolve()
        try:
            rel = candidate.relative_to(resolved_root).as_posix()
        except ValueError:
            problems.append(f"{text}: ERROR: --files named a path outside the repository root.")
            continue
        if not candidate.is_file():
            problems.append(f"{text}: ERROR: --files named a path that is not a file.")
            continue
        if EXCLUDED_PARTS.intersection(candidate.parts):
            problems.append(
                f"{rel}: ERROR: --files named generated or third-party code, which is never linted."
            )
            continue
        selected.add(rel)
    return frozenset(selected), problems


def _function_bodies(lines: list[str]) -> list[tuple[str, int, int]]:
    """`(name, start_index, end_index)` for every top-level function.

    The end is the next column-0 declaration, minus the comment block that
    documents *that* declaration: a doc comment belongs to the declaration below
    it, so counting it against the function above would make a function look
    longer than the code it owns (and would shift every length when the comment
    style changes).
    """
    spans: list[tuple[str, int, int]] = []
    index = 0
    while index < len(lines):
        match = FUNC_START.match(lines[index])
        if not match:
            index += 1
            continue
        end = index + 1
        while end < len(lines) and not TOP_LEVEL.match(lines[end]):
            end += 1
        while end > index + 1 and (
            not lines[end - 1].strip() or lines[end - 1].lstrip().startswith("#")
        ):
            end -= 1
        spans.append((match.group(1), index, end))
        index = max(end, index + 1)
    return spans


def _complexity(lines: list[str], start: int, end: int) -> int:
    """1 + the decision points in one function body.

    `and` / `or` are deliberately not counted: they are cheap, and counting them
    makes the number noisy without catching the nesting that actually hurts.
    """
    score = 1
    for line in lines[start:end]:
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        if BRANCH_STATEMENT.match(stripped):
            score += 1
    return score


def _count_get_parent(lines: list[str]) -> int:
    """Upward tree walks in this file, ignoring comments and quoted text."""
    total = 0
    for line in lines:
        if line.strip().startswith("#"):
            continue
        for match in GET_PARENT_CALL.finditer(line):
            if not _inside_string(line, match.start()):
                total += 1
    return total


def _load_baseline(root: pathlib.Path) -> dict:
    path = root / BASELINE_RELATIVE
    if not path.is_file():
        raise SystemExit(f"ERROR: missing ratchet baseline: {BASELINE_RELATIVE}")
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        raise SystemExit(f"ERROR: {BASELINE_RELATIVE} is not valid JSON: {exc}")
    for section in ("defaults", "files", "functions", "complexity", "get_parent", "comments",
                    "doc_header"):
        data.setdefault(section, {})
    return data


def _inside_string(line: str, index: int) -> bool:
    """True when `index` sits inside a quoted literal.

    A banned pattern that only appears as *data* (the reviewer's own rule list, a
    test fixture that feeds the parser a diff) is not a call, so it must not fail
    the gate; the rule is about API usage, not about the text.
    """
    quote = ""
    escaped = False
    for char in line[:index]:
        if escaped:
            escaped = False
        elif char == "\\":
            escaped = True
        elif quote:
            if char == quote:
                quote = ""
        elif char in "\"'":
            quote = char
    return bool(quote)


def _comment_start(line: str) -> int:
    """Index of the first `#` outside a quoted literal, or -1.

    The same rule the banned patterns use: text inside a string is data. A test
    fixture that feeds a parser `"# === banner ==="`, or a doc that quotes a rule,
    is not a comment, so it must not fail the gate.
    """
    quote = ""
    escaped = False
    for index, char in enumerate(line):
        if escaped:
            escaped = False
        elif char == "\\":
            escaped = True
        elif quote:
            if char == quote:
                quote = ""
        elif char in "\"'":
            quote = char
        elif char == "#":
            return index
    return -1


def _comment_text(line: str) -> str:
    """The comment part of a line (from its `#`), or "" when it carries none."""
    start = _comment_start(line)
    return "" if start < 0 else line[start:]


def _is_standalone_comment(line: str) -> bool:
    """True when the line is only a comment, with no code before it."""
    start = _comment_start(line)
    return start >= 0 and line[:start].strip() == ""


def _declaration_after(lines: list[str], index: int) -> str:
    """The declaration a `##` block documents: the line directly below it, skipping
    the annotations that may sit between a doc comment and its declaration.

    A blank line is *not* skipped on purpose. The file header doc is followed by a
    blank line and then the first member (often `func _ready()`); treating that as a
    doc on `_ready()` would flag every header in the repository.
    """
    while index < len(lines) and ANNOTATION_LINE.match(lines[index]):
        index += 1
    return lines[index].strip() if index < len(lines) else ""


def _is_header_block(lines: list[str], start: int) -> bool:
    """True when a `##` block opens the file: only the preamble (`class_name`,
    `extends`, annotations, other comments and blanks) sits above it.

    The two `##` ceilings are told apart this way. The repo convention puts every class
    contract right under `class_name`/`extends` (at lines 1-4), so a block with a real
    member above it can only be a member's doc - and that is the shape that turns into a
    step-by-step essay, so it earns the tighter ceiling. A block with another `##` block
    above it (a blank line between them) is a member doc that merely follows the class
    header, not a second header: it is capped as a member, not ratcheted as a contract.
    """
    for up in range(start - 1, -1, -1):
        stripped = lines[up].strip()
        if stripped.startswith(DOC_PREFIX):
            return False
        if stripped == "" or stripped.startswith("#"):
            continue
        if stripped.startswith("class_name") or stripped.startswith("extends"):
            continue
        if ANNOTATION_LINE.match(lines[up]):
            continue
        return False
    return True


def _doc_blocks(lines: list[str]) -> list[tuple[int, int, bool]]:
    """`(start_index, line_count, is_header)` for every contiguous `##` block.

    A blank line splits two blocks: a `##` run with no gap in it is a single doc,
    whether it documents the class or the member below it.
    """
    blocks: list[tuple[int, int, bool]] = []
    index = 0
    while index < len(lines):
        if not lines[index].strip().startswith(DOC_PREFIX):
            index += 1
            continue
        end = index
        while end < len(lines) and _is_standalone_comment(lines[end]) \
                and _comment_text(lines[end]).startswith(DOC_PREFIX):
            end += 1
        blocks.append((index, end - index, _is_header_block(lines, index)))
        index = end
    return blocks


def _check_doc_blocks(
    rel: str, lines: list[str], max_symbol_doc: int, errors: list[str]
) -> int:
    """Bans an essay-length `##` block on a member; returns the longest header block.

    The member ceiling is hard, not ratcheted: an over-long doc on a `func`/`var`/`const`
    restates the body right beside it and rots fastest, so it is trimmed rather than
    baselined. The file header is a class contract the generated map renders, so its
    longest block is returned for the caller to ratchet per file instead of forcing a
    rewrite of the descriptive pages that are genuinely useful.
    """
    longest_header = 0
    for start, count, is_header in _doc_blocks(lines):
        if is_header:
            longest_header = max(longest_header, count)
            continue
        if count > max_symbol_doc:
            errors.append(
                f"{rel}:{start + 1}: ERROR: {count}-line `##` doc on a member is over the "
                f"ceiling of {max_symbol_doc}. Keep the contract to a line or two and move "
                "the narration into the code or a `#region`, not a doc that restates the body."
            )
    return longest_header


def _check_steering_docs(root: pathlib.Path, errors: list[str]) -> None:
    """Caps the always-loaded steering docs, whose size is a per-turn tax on the agent.

    These two files are injected on every turn, so an essay appended to one costs more
    than the same text anywhere else - it is paid again on every request. The cap is hard:
    a rule that wants more room belongs in `.agents/` (read on demand, so free until it is),
    with the loaded file carrying only the one-line rule and a pointer to it.
    """
    for name, cap in STEERING_DOC_CAPS.items():
        path = root / name
        if not path.is_file():
            continue
        size = path.stat().st_size
        if size > cap:
            errors.append(
                f"{name}: ERROR: {size} bytes is over the steering-doc cap of {cap}. These "
                "files load on every turn, so keep the rule here and move the detail into a "
                "pointer under `.agents/`, which is read on demand.\n"
                f"  FIX: move the detail into `.agents/` and leave a one-line pointer here; "
                f"`python Tools/line_godot_slop.py` re-reports the byte count after the trim."
            )


def _junk_comments(rel: str, line_no: int, comment: str) -> list[str]:
    """Errors for every banned shape this comment matches (usually none)."""
    body = comment.lstrip("#").strip()
    findings: list[str] = []
    if BANNER_COMMENT.match(comment):
        findings.append(
            f"{rel}:{line_no}: ERROR: divider-banner comment. Use a `#region` name: "
            "the generated map lists regions, and a run of punctuation is prose no tool reads."
        )
    if EXCUSE_COMMENT.search(body):
        findings.append(
            f"{rel}:{line_no}: ERROR: the comment rationalises a hack (a `workaround`, a "
            "`temp fix`, a paste instruction). Fix the root cause, or state the external "
            "constraint it works around - the excuse is what lets it ship."
        )
    if COMMENTED_OUT_CODE.match(comment):
        findings.append(
            f"{rel}:{line_no}: ERROR: commented-out code. Delete it: git keeps the history, "
            "and a dead copy is read as a live one."
        )
    return findings


def _check_comments(rel: str, lines: list[str], errors: list[str]) -> int:
    """Bans the comment shapes that always rot, and counts the `#` lines left.

    `##` doc lines and `#region` markers are not counted: they are the structure
    the generated map is built from, not prose. Everything else is prose, and the
    count is what the per-file ratchet in the baseline holds down.
    """
    if lines and lines[0].strip().startswith("#") and FILE_PATH_HEADER.match(lines[0].strip()):
        errors.append(
            f"{rel}:1: ERROR: file-path header comment. The path is already the file's name; "
            "the role belongs in the `##` header doc the map renders."
        )
    count = 0
    index = 0
    while index < len(lines):
        comment = _comment_text(lines[index])
        if comment == "":
            index += 1
            continue
        if not _is_standalone_comment(lines[index]):
            count += 1
            errors.extend(_junk_comments(rel, index + 1, comment))
            index += 1
            continue
        if comment.startswith(DOC_PREFIX):
            end = index
            while end < len(lines) and _is_standalone_comment(lines[end]) \
                    and _comment_text(lines[end]).startswith(DOC_PREFIX):
                if DOC_METADATA.match(_comment_text(lines[end])):
                    errors.append(
                        f"{rel}:{end + 1}: ERROR: `@author`/`@version` doc tag. Git owns "
                        "authorship and history, and the tag is stripped before the map is "
                        "rendered, so it can only rot."
                    )
                end += 1
            declaration = _declaration_after(lines, end)
            if PRIVATE_DECLARATION.match(declaration):
                errors.append(
                    f"{rel}:{index + 1}: ERROR: `##` doc block on the private declaration "
                    f"`{declaration.split('(')[0]}`. The generator drops a private doc, so it is "
                    "published nowhere: keep the contract on the public API, and a `#` line only "
                    "for a non-obvious *why*."
                )
            index = end
            continue
        if comment.startswith(REGION_MARKERS):
            index += 1
            continue
        count += 1
        errors.extend(_junk_comments(rel, index + 1, comment))
        index += 1
    return count


def _banned_matches(line: str) -> list[str]:
    """Messages for every banned pattern used as code (not quoted) on this line."""
    messages: list[str] = []
    for pattern, message in BANNED_PATTERNS:
        for match in pattern.finditer(line):
            if not _inside_string(line, match.start()):
                messages.append(message)
                break
    return messages


def _check_ratchet(
    where: str,
    measured: int,
    allowed: int,
    tracked: bool,
    hint: str,
    errors: list[str],
    warnings: list[str],
) -> None:
    """Fails above a ceiling; warns below it, so the ceiling gets tightened."""
    if measured > allowed:
        errors.append(
            f"{where}: ERROR: {measured} is over the ratchet ceiling of {allowed}. {hint}"
        )
    elif tracked and measured < allowed:
        warnings.append(
            f"{where}: WARNING: {measured} is below the ratchet baseline of "
            f"{allowed}; tighten {BASELINE_RELATIVE}."
        )


def _check_banned_lines(rel: str, path: pathlib.Path, lines: list[str], errors: list[str]) -> None:
    for line_no, line in enumerate(lines, start=1):
        if line.strip().startswith("#"):
            continue
        for message in _banned_matches(line):
            if "process_frame" in message and FRAME_PUMP_EXEMPT_PARTS.intersection(path.parts):
                continue
            errors.append(f"{rel}:{line_no}: ERROR: {message}")


def _check_region_balance(rel: str, lines: list[str], errors: list[str]) -> None:
    """Every `#region` needs exactly one `#endregion`.

    The generated map lists regions as the file's structure, so a pair that does not
    balance silently mislabels every section after the mistake - and a region that is
    never closed makes the next one look nested when it is not. Nothing else in the gate
    set reads these markers, so an imbalance survives every compile and every test.
    """
    open_lines: list[int] = []
    for line_no, line in enumerate(lines, start=1):
        stripped = line.strip()
        if stripped.startswith(REGION_CLOSE):
            if not open_lines:
                errors.append(
                    f"{rel}:{line_no}: ERROR: `#endregion` with no open `#region`. Remove "
                    "the stray marker, or open a region for the code it closes."
                )
            else:
                open_lines.pop()
        elif stripped.startswith(REGION_OPEN):
            open_lines.append(line_no)
    for line_no in open_lines:
        errors.append(
            f"{rel}:{line_no}: ERROR: `#region` is never closed. Add `#endregion` after "
            "its last member, before the next region starts."
        )


def _check_core_purity(rel: str, path: pathlib.Path, lines: list[str], errors: list[str]) -> None:
    if "Core" not in path.parts or rel in CORE_EXTENDS_EXCEPTIONS:
        return
    for line_no, line in enumerate(lines, start=1):
        if CORE_EXTENDS_BANNED.match(line):
            errors.append(
                f"{rel}:{line_no}: ERROR: `Core/` must stay pure logic "
                "(`RefCounted`/`Resource`) so it can be tested headlessly. "
                "Move the Node into `Managers/` or `Scenes/`."
            )


def _warn_stale(tracked: set[str], seen: set[str], what: str, warnings: list[str]) -> None:
    for stale in sorted(tracked - seen):
        warnings.append(
            f"{stale}: WARNING: baseline entry for a missing {what}; remove it from "
            f"{BASELINE_RELATIVE}."
        )


def lint(root: pathlib.Path, strict: bool, only=None) -> int:
    baseline = _load_baseline(root)
    defaults = baseline["defaults"]
    max_file_lines = int(defaults.get("max_file_lines", DEFAULT_MAX_FILE_LINES))
    max_function_lines = int(defaults.get("max_function_lines", DEFAULT_MAX_FUNCTION_LINES))
    max_complexity = int(defaults.get("max_complexity", DEFAULT_MAX_COMPLEXITY))
    max_comments = int(defaults.get("max_comments", DEFAULT_MAX_COMMENTS))
    max_symbol_doc = int(defaults.get("max_symbol_doc_lines", DEFAULT_MAX_SYMBOL_DOC_LINES))
    max_header_doc = int(defaults.get("max_header_doc_lines", DEFAULT_MAX_HEADER_DOC_LINES))
    file_baseline: dict = baseline["files"]
    function_baseline: dict = baseline["functions"]
    complexity_baseline: dict = baseline["complexity"]
    get_parent_baseline: dict = baseline["get_parent"]
    comment_baseline: dict = baseline["comments"]
    doc_header_baseline: dict = baseline["doc_header"]

    errors: list[str] = []
    warnings: list[str] = []
    seen_files: set[str] = set()
    seen_functions: set[str] = set()
    seen_get_parent: set[str] = set()
    seen_comments: set[str] = set()
    seen_doc_header: set[str] = set()

    scope: frozenset[str] | None = None
    if only is not None:
        scope, problems = _normalise_selection(root, only)
        errors.extend(problems)
        if not scope and not problems:
            errors.append("--files named no script, so nothing was linted.")
        if scope:
            print(
                f"Anti-slop lint: scoped to {len(scope)} file(s) named on the command line. "
                "The whole-tree `--strict` run is the gate, not this."
            )
    else:
        _check_steering_docs(root, errors)

    for path in _iter_scripts(root, scope):
        rel = _rel(path, root)
        seen_files.add(rel)
        lines = path.read_text(encoding="utf-8").splitlines()

        _check_banned_lines(rel, path, lines, errors)
        _check_core_purity(rel, path, lines, errors)
        _check_region_balance(rel, lines, errors)

        seen_doc_header.add(rel)
        longest_header = _check_doc_blocks(rel, lines, max_symbol_doc, errors)
        _check_ratchet(
            f"`{rel}` file-header `##` doc lines",
            longest_header,
            int(doc_header_baseline.get(rel, max_header_doc)),
            rel in doc_header_baseline,
            "Trim the class contract toward the ceiling.",
            errors,
            warnings,
        )
        _check_ratchet(
            rel,
            len(lines),
            int(file_baseline.get(rel, max_file_lines)),
            rel in file_baseline,
            "Split the class instead of growing it.",
            errors,
            warnings,
        )

        seen_comments.add(rel)
        _check_ratchet(
            f"`{rel}` `#` comment lines",
            _check_comments(rel, lines, errors),
            int(comment_baseline.get(rel, max_comments)),
            rel in comment_baseline,
            "Delete the comment that only restates the code, or move the text into the "
            "`##` contract on the symbol it describes.",
            errors,
            warnings,
        )

        for name, start, end in _function_bodies(lines):
            key = f"{rel}::{name}"
            seen_functions.add(key)
            _check_ratchet(
                f"`{key}()`",
                end - start,
                int(function_baseline.get(key, max_function_lines)),
                key in function_baseline,
                "Extract a helper instead of extending it.",
                errors,
                warnings,
            )
            _check_ratchet(
                f"`{key}()` branch score",
                _complexity(lines, start, end),
                int(complexity_baseline.get(key, max_complexity)),
                key in complexity_baseline,
                "Flatten the branches or extract a helper.",
                errors,
                warnings,
            )

        seen_get_parent.add(rel)
        _check_ratchet(
            f"`{rel}` get_parent() calls",
            _count_get_parent(lines),
            int(get_parent_baseline.get(rel, DEFAULT_MAX_GET_PARENT)),
            rel in get_parent_baseline,
            "A child must not walk up into a tree it does not own: emit a signal instead.",
            errors,
            warnings,
        )

    if scope is None:
        # A scoped run sees a handful of files, so every baseline entry it did not read
        # looks missing: the whole-tree sweep alone can judge a stale ratchet entry.
        _warn_stale(set(file_baseline), seen_files, "file", warnings)
        _warn_stale(set(function_baseline), seen_functions, "function", warnings)
        _warn_stale(set(complexity_baseline), seen_functions, "function", warnings)
        _warn_stale(set(get_parent_baseline), seen_get_parent, "file", warnings)
        _warn_stale(set(comment_baseline), seen_comments, "file", warnings)
        _warn_stale(set(doc_header_baseline), seen_doc_header, "file", warnings)

    for message in warnings:
        print(message)
    if errors:
        print("\n".join(errors))
        print(f"\nAnti-slop lint failed: {len(errors)} error(s), {len(warnings)} warning(s).")
        return 1
    if warnings and strict:
        print(f"\nAnti-slop lint failed: {len(warnings)} warning(s) under --strict.")
        return 1

    if scope is not None:
        print(
            f"Anti-slop lint passed on the {len(scope)} file(s) named ({len(warnings)} warning(s)). "
            "Run it with no --files before a commit."
        )
    else:
        print(f"Anti-slop lint passed ({len(warnings)} warning(s)).")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Treat warnings as failures (stale ratchet baselines).",
    )
    parser.add_argument(
        "--files",
        nargs="+",
        metavar="PATH",
        default=None,
        help=(
            "Lint only these scripts, named relative to the repository root (a res:// prefix "
            "is accepted). This is the after-edit loop: it skips the checks that need the "
            "whole tree, so it cannot stand in for the gate."
        ),
    )
    args = parser.parse_args()
    return lint(args.root.resolve(), args.strict, args.files)


if __name__ == "__main__":
    sys.exit(main())
