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
    python Tools/line_godot_slop.py --diff --base origin/main   # a pull request's range

`--files` is the after-edit loop, not the gate: it lints only the scripts it is handed,
skips the checks that need the whole tree (the steering-doc caps and the stale-baseline
sweep) and says so on its first line, so a scoped pass can never be quoted as the gate.

Exit codes: 0 clean, 1 violations (or warnings with --strict).

Run it with --strict in CI: a stale ratchet entry is otherwise only a warning,
which leaves slack for the next PR to fill back in.
"""

from __future__ import annotations

import argparse
import importlib.util
import json
import pathlib
import re
import subprocess
import sys
from typing import Any

# Generated output, third-party code and scratch space are never linted.
EXCLUDED_PARTS = {"addons", ".godot", "Trash", "bin", "reports", "__pycache__", "Playground"}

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

## Shipped gameplay must never write to the console: a `print()` there is a debug line left
## behind, and the engine log is not a player-facing surface. `Tools/` (CLI output) and
## `GDTest/` (test reporting) are the two places a `print()` is the intended interface.
SHIPPED_PARTS = frozenset({"Core", "Managers", "Scenes", "Skills"})
STDOUT_CALL = re.compile(r"\b(?:prints|printt|printraw|print_rich|print_debug|print_verbose|print)\s*\(")

BASELINE_RELATIVE = "Tools/slop_baseline.json"
DEFAULT_MAX_FILE_LINES = 900
## A brand-new game script may not be born a god object: the 900-line ratchet is a legacy
## ceiling, not a target, so a new `Core/`/`Managers/`/`Scenes/`/`Skills/` script is refused
## above this size and told to split by responsibility or author a `.tscn` + `Theme` instead.
NEW_FILE_MAX_LINES = 450
## The directories a new file is held to `NEW_FILE_MAX_LINES` in: game code, not tests or tools.
NEW_FILE_GAME_DIRS = ("Core/", "Managers/", "Scenes/", "Skills/")
## A new tool or test script is held to this separate ceiling inside `--diff`.
NEW_FILE_TOOL_MAX_LINES = 500
NEW_FILE_TOOL_DIRS = ("Tools/", "GDTest/")
## Suffixes counted by the harness-size ratchet; `*_test.py` is test code, not harness.
TOOLS_LINE_SUFFIXES = (".py", ".ps1", ".gd")
TOOLS_TEST_SUFFIX = "_test.py"
## A new `Scenes/` script that hand-builds this many `Control.new()`-family nodes is a screen
## that belongs in a `.tscn` scene + a shared `Theme`, not imperative GDScript in a `.gd` file.
IMPERATIVE_UI_THRESHOLD = 15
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
DEFAULT_MAX_COMMENTS = 6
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
## A status glyph (`# tick done`, `# rocket fast path`) is chat decoration, not a statement
## about the code: it carries no constraint, and it is the mark a model leaves while "helping".
EMOJI_COMMENT = re.compile("[\U0001F300-\U0001FAFF\u2600-\u27BF\u2B00-\u2BFF]")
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
## Code-shaped comment the narrow ban above does not name: a control statement ending in a
## colon, a bare call, an assignment, a dead `return` or a lone `pass`. Deliberately lowercase
## or syntax-anchored, because prose often opens with a capital and a verb (`# Reset (each
## round)` is English, `# reset_allies()` is a dead call, `# return the value` is prose).
COMMENTED_OUT_CODE_EXTRA = re.compile(
    r"^#+\s*(?:if|elif|else|for|while|match)\b[^,;]*:\s*$"
    r"|^#+\s*[a-z_]\w*(?:\.[a-z_]\w*)*\([^)]*\)\s*;?\s*$"
    r"|^#+\s*[a-z_]\w*(?:\.[a-z_]\w*)*\s*(?:\+=|-=|\*=|/=|=)\s*[^=\s]"
    r"|^#+\s*pass\s*$"
    r"|^#+\s*return\s*$"
    r"|^#+\s*return\s+(?!(?:the|a|an|it|this|early|when|if|whether)\b)"
    r"(?:null|true|false|[-+0-9][^\s]*|\[|\{|[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)\s*$"
)
## Play-by-play narration: a numbered "step" of a body restates the body in prose, and the
## number is stale the moment a step is inserted. The behaviour belongs in the code and its
## test, not in a sequence comment the reader has to keep in sync.
STEP_NARRATION = re.compile(
    r"^#+\s*(?:steps?|phases?|parts?|stages?)\s*\d+(?:\s*[-\u2013\u2014]\s*\d+)?\b"
    r"|^#+\s*\d+[.)]\s+\S"
    r"|^#+\s*\(\s*\d+\s*\)\s+\S"
    r"|^#+\s*\[\s*\d+\s*\]\s+\S"
    r"|^#+\s*(?:first|second|third|fourth|fifth|next|finally|lastly)\b"
    r"(?:\s*(?:step|phase|part|stage))?\s*[:,]\s+\S",
    re.IGNORECASE,
)
## Change-log narration: git already owns what changed and when, for the same reason a doc tag
## is banned. The past-tense verb has to be followed by a determiner or preposition, so a domain
## term (`# Fixed timestep keeps the sim stable`) is not read as `# Fixed the race`.
CHANGE_NARRATION = re.compile(
    r"^#+\s*(?:added|fixed|changed|updated|removed|deleted|introduced|renamed)\s+"
    r"(?:the|a|an|this|these|that|for|to|so|since|because|by|in|on|when|now|from)\b"
    r"|^#+\s*previously\b"
    r"|^#+\s*(?:fix|update|change|add|remove|refactor)\s*[-:]\s+\S"
    r"|^#+\s*(?:new|old)\s*:\s"
    r"|^#+\s*note\s*:\s*(?:added|fixed|changed|updated|removed)\b",
    re.IGNORECASE,
)
## A comment that pastes a specimen of the text the line below it builds
## (`# Base message: "Goblin deals 5 damage to Warrior"`). The format string beneath is the
## only truth, so the specimen is a second copy that goes stale as soon as a word in it moves.
SAMPLE_OUTPUT_COMMENT = re.compile(r'^#+\s*[A-Za-z][\w ]{0,24}:\s*"')
## A numbered step of a loop that names its steps by method instead: the turn driver reads
## `_begin_turn` -> `_player_action_phase` -> `_settle_player_phase` -> ..., so `(Step 8)`
## points at a marker nothing in the source still declares.
NUMBERED_STEP_REFERENCE = re.compile(r"\bsteps?\s*\d+\b", re.IGNORECASE)
## The three narration shapes that are ratcheted rather than hard-banned, because the tree
## carries a few of them already: each may only shrink per file, and a new one fails a file
## that has no baseline entry. Anything a change *adds* is refused outright by `--diff`.
JUNK_RATCHET_PATTERNS = (
    (STEP_NARRATION, "numbered play-by-play narration"),
    (
        CHANGE_NARRATION,
        "change-log narration (git owns what changed)",
    ),
    (
        COMMENTED_OUT_CODE_EXTRA,
        "code-shaped comment (delete it, git keeps the history)",
    ),
)
## A `##` block that documents one of these is published nowhere: the generator
## drops a private function's doc (Tools/gen_code_index.gd, `_append_functions`),
## so the text can only rot unseen while still counting toward the file's size.
PRIVATE_DECLARATION = re.compile(r"^(?:static\s+)?(?:func|var|const)\s+_")
## Words that carry no meaning for the restatement rule below: a comment made only of these
## says nothing, and matching them against code would flag every sentence in the repository.
RESTATEMENT_STOPWORDS = frozenset(
    "the a an is are was were be to of it its this that these those for and or not so we you "
    "only once then when with any all on in at by as if else from into also here there which "
    "who has have had do does did will would can may must no yes same one two both each every "
    "never always per own first last next new old now then finally".split()
)
## How many meaningful words a comment may carry before the restatement rule stops reading it
## as a restatement: a one-clause label (`# update health`) is the shape that repeats the code.
RESTATEMENT_MAX_WORDS = 4
## How many lines below a comment are still read as "the line it labels": the hunks of one diff
## are not contiguous, so a comment closing one hunk never stands in for a line in another.
RESTATEMENT_LOOKAHEAD = 3
## A block of consecutive `#` lines longer than this is the in-body essay: one telegraphic
## `# TAG: fact` line is the whole budget, and the rest belongs in the `##` contract or a
## `#region`. Ratcheted per file so a long block may only shrink.
DEFAULT_MAX_COMMENT_BLOCK_LINES = 1
## Characters a standalone `#` line may carry, tag included. The reader is an agent, not a
## person: one compressed fact per line (`# ORDER: seed before state`) beats a wrapped
## paragraph, and a line that needs more room is carrying two facts or a restatement.
DEFAULT_MAX_COMMENT_LINE_CHARS = 100
## Narrated `#` lines a file may carry before this gate fails. Zero by default - a file with
## no entry may not narrate at all - and the entries below hold the few files a hygiene pass
## has not rewritten yet at their measured count.
DEFAULT_MAX_JUNK_COMMENTS = 0
## How many narrated lines one over-the-ceiling file names before the rest become a count: enough
## for an editor or an MCP tool to jump to each, without a 70-line wall for a bad file.
JUNK_DETAIL_LIMIT = 8
## How many more commentary lines than code lines a single change may add before it is read as
## writing prose instead of code. Only `--diff` applies it, and only once the change carries
## enough comments for the ratio to mean anything.
DIFF_MIN_COMMENT_LINES = 6
ANNOTATION_LINE = re.compile(r"^\s*@")
REGION_MARKERS = ("#region", "#endregion")
## The two halves, separately, for the balance check below.
REGION_OPEN = "#region"
REGION_CLOSE = "#endregion"
DOC_PREFIX = "##"

FUNC_START = re.compile(r"^(?:static )?func ([A-Za-z_][A-Za-z0-9_]*)\s*\(")
BRANCH_STATEMENT = re.compile(r"^(?:if|elif|for|while|match)\b")
GET_PARENT_CALL = re.compile(r"\bget_parent\s*\(")
## Godot UI built imperatively: a screen that reaches for `Label.new()`/`StyleBoxFlat.new()`
## this often belongs in a `.tscn` scene + a shared `Theme` resource a designer can inspect.
IMPERATIVE_UI_NEW = re.compile(
    r"\b(?:Control|PanelContainer|VBoxContainer|HBoxContainer|MarginContainer|GridContainer|"
    r"RichTextLabel|ScrollContainer|CenterContainer|FlowContainer|StyleBoxFlat|TextureRect|"
    r"ColorRect|Panel|Label|Button)\.new\s*\("
)
ACCEPT_EVENT_CALL = re.compile(r"\baccept_event\s*\(\s*\)")
## Godot 4 marks a press handled only inside `_gui_input()`; from `_input()` the call is a no-op
## and the event still reaches the cells and handlers under a modal.
INPUT_CALLBACKS = frozenset(
    {"_input", "_unhandled_input", "_shortcut_input", "_unhandled_key_input"}
)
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
                    "doc_header", "junk", "comment_block", "tools_lines", "legacy_clones"):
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


def _prose_text(line: str) -> str:
    """The comment text of a line when it is `#` prose, or "" for a `##` doc or a region marker.

    The narration rules below read prose only. A `##` block is the contract the generated map
    publishes, and an enumeration inside one (`## 1. a and b are in hand`) is that contract's
    structure, not play-by-play narration about the code underneath it.
    """
    comment = _comment_text(line)
    if comment.startswith(DOC_PREFIX) or comment.startswith(REGION_MARKERS):
        return ""
    return comment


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
    if EMOJI_COMMENT.search(comment):
        findings.append(
            f"{rel}:{line_no}: ERROR: a status glyph in a comment is chat decoration, not a "
            "statement about the code. Delete it: the code and its test are the status."
        )
    if SAMPLE_OUTPUT_COMMENT.match(comment):
        findings.append(
            f"{rel}:{line_no}: ERROR: the comment pastes a specimen of the output the line "
            "below builds. Delete it: the format string is the truth and a copy of it goes stale."
        )
    if NUMBERED_STEP_REFERENCE.search(body) and not (BANNER_COMMENT.match(comment) or STEP_NARRATION.match(comment)):
        findings.append(
            f"{rel}:{line_no}: ERROR: a numbered step of a loop that names its steps by method "
            "(`(Step 8)`). Name the phase or the function instead, so the reference cannot dangle."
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
        if len(comment) > DEFAULT_MAX_COMMENT_LINE_CHARS:
            errors.append(
                f"{rel}:{index + 1}: ERROR: `#` comment is {len(comment)} chars, over the "
                f"{DEFAULT_MAX_COMMENT_LINE_CHARS}-char ceiling. Keep one telegraphic fact per "
                "line (`# ORDER: ...`); anything longer belongs in the `##` contract."
            )
        count += 1
        errors.extend(_junk_comments(rel, index + 1, comment))
        index += 1
    return count


def _plain_comment_lines(lines: list[str]) -> list[int]:
    """Indices of the standalone `#` lines: prose, not a `##` doc or a `#region` marker."""
    indices: list[int] = []
    for index, line in enumerate(lines):
        if not _is_standalone_comment(line):
            continue
        text = _comment_text(line)
        if text.startswith(DOC_PREFIX) or text.startswith(REGION_MARKERS):
            continue
        indices.append(index)
    return indices


def _long_comment_runs(lines: list[str]) -> list[tuple[int, int]]:
    """`(first_line, length)` for every block of consecutive plain `#` lines, in file order."""
    plain = set(_plain_comment_lines(lines))
    runs: list[tuple[int, int]] = []
    start = -1
    for index in range(len(lines) + 1):
        if index in plain:
            if start < 0:
                start = index
            continue
        if start >= 0:
            runs.append((start + 1, index - start))
            start = -1
    return runs


def _significant_words(comment: str) -> list[str]:
    """The words of a comment that survive for the restatement rule, snake_case split apart."""
    body = comment.lstrip("#").strip().lower()
    words: list[str] = []
    for raw in re.findall(r"[a-z0-9_]+", body):
        for part in raw.split("_"):
            if len(part) >= 3 and part not in RESTATEMENT_STOPWORDS:
                words.append(part)
    return words


def _code_terms(line: str) -> set[str]:
    """Every name a code line mentions, split into its identifier words."""
    terms: set[str] = set()
    for chunk in re.findall(r"[A-Za-z0-9_]+", line):
        terms.update(part for part in chunk.lower().split("_") if part)
    return terms


def _next_code_line(lines: list[str], index: int) -> str:
    """The first non-comment line below `index`, within a few lines of it."""
    for offset in range(index + 1, min(index + 1 + RESTATEMENT_LOOKAHEAD, len(lines))):
        stripped = lines[offset].strip()
        if stripped and not stripped.startswith("#"):
            return lines[offset]
    return ""


def _stem(word: str) -> str:
    """A crude suffix fold, so a label's verb matches the identifier that repeats it.

    `# updates health` above `update_health()` is the same restatement as `# update health`,
    and the exact-word rule missed it. Only the four inflections a model reaches for are
    folded - the -s/-es/-ies plural, -ed and -ing - with the doubled consonant undone.
    """
    if len(word) <= 4:
        return word
    if word.endswith("ies"):
        return word[:-3] + "y"
    if word.endswith("ing"):
        base = word[:-3]
        return base[:-1] if len(base) >= 3 and base[-1] == base[-2] else base
    if word.endswith("ed"):
        base = word[:-2]
        return base[:-1] if len(base) >= 3 and base[-1] == base[-2] else base
    if word.endswith("es"):
        base = word[:-2]
        if base.endswith(("s", "x", "z", "ch", "sh")):
            return base
    if word.endswith("s") and not word.endswith("ss"):
        return word[:-1]
    return word


def _restates(comment: str, code_line: str) -> bool:
    """True when the comment's every meaningful word already appears in the code below it.

    This is the one junk shape no pattern catches, because its words are all domain nouns: a
    label such as `# update health` above `update_health(unit)` repeats the line without a
    single banned token. Reading the words against the next line's identifiers is what makes
    the rule measurable, and the word budget keeps it off prose that merely *mentions* a name.
    Inflections are folded both ways, so `# updates health` is the same repeat.
    """
    words = _significant_words(comment)
    if not 1 <= len(words) <= RESTATEMENT_MAX_WORDS:
        return False
    terms = _code_terms(code_line)
    if not terms:
        return False
    stems = {_stem(term) for term in terms}
    return all(word in terms or _stem(word) in stems for word in words)


def _junk_run_findings(lines: list[str]) -> list[tuple[int, str]]:
    """`(line_number, kind)` for every narrated `#` comment this file carries.

    The three patterns are checked on the comment text of any line (a trailing comment narrates
    too), while a restatement is read on a one-line standalone block *and* on a trailing
    comment: a wrapped comment splits into fragments whose last line looks like a label, and
    calling that a restatement would punish the prose this gate is trying to keep.
    """
    plain = set(_plain_comment_lines(lines))
    findings: list[tuple[int, str]] = []
    for index, line in enumerate(lines):
        comment = _prose_text(line)
        if comment == "":
            continue
        for pattern, kind in JUNK_RATCHET_PATTERNS:
            if pattern.match(comment):
                findings.append((index + 1, kind))
                break
        else:
            if index in plain:
                alone = (index - 1) not in plain and (index + 1) not in plain
                if alone and _restates(comment, _next_code_line(lines, index)):
                    findings.append((index + 1, "restates the code below it"))
            elif _restates(comment, _code_text(line)):
                findings.append((index + 1, "restates the line it sits on"))
    return findings


def _check_junk(
    rel: str,
    lines: list[str],
    allowed: int,
    tracked: bool,
    errors: list[str],
    warnings: list[str],
) -> None:
    """Fails a file over its narrated-comment ceiling, naming every line that pushed it over."""
    findings = _junk_run_findings(lines)
    measured = len(findings)
    if measured > allowed:
        errors.append(
            f"`{rel}`: ERROR: {measured} narrated `#` comment(s) is over the ratchet ceiling of "
            f"{allowed}. Delete each comment that repeats the code beside it, and keep a `#` line "
            "for the one non-obvious *why* only."
        )
        for line_no, kind in findings[:JUNK_DETAIL_LIMIT]:
            errors.append(f"{rel}:{line_no}: ERROR: {kind}. Delete it, or state the constraint it stood in for.")
        hidden = measured - JUNK_DETAIL_LIMIT
        if hidden > 0:
            errors.append(f"{rel}: {hidden} more narrated comment(s) in this file.")
    elif tracked and measured < allowed:
        warnings.append(
            f"`{rel}`: WARNING: narrated comments measured {measured}, below the ratchet baseline "
            f"of {allowed}; tighten {BASELINE_RELATIVE}."
        )


def _check_comment_blocks(
    rel: str,
    lines: list[str],
    allowed: int,
    tracked: bool,
    errors: list[str],
    warnings: list[str],
) -> None:
    """Fails a file whose longest run of consecutive `#` lines is over its ceiling."""
    runs = _long_comment_runs(lines)
    longest = max((length for _, length in runs), default=0)
    if longest > allowed:
        errors.append(
            f"`{rel}`: ERROR: a block of {longest} consecutive `#` lines is over the ratchet "
            f"ceiling of {allowed}. A non-obvious *why* fits in {allowed} line(s); move the rest "
            "into the symbol's `##` contract or a `#region`."
        )
        for start, length in runs:
            if length > allowed:
                errors.append(f"{rel}:{start}: ERROR: `#` block of {length} lines; trim it to the constraint it states.")
    elif tracked and longest < allowed:
        warnings.append(
            f"`{rel}`: WARNING: the longest `#` block measured {longest}, below the ratchet "
            f"baseline of {allowed}; tighten {BASELINE_RELATIVE}."
        )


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


def _check_shipped_prints(rel: str, lines: list[str], errors: list[str]) -> None:
    """Fails a `print()` in shipped code; Tools/ and GDTest/ may print as their interface."""
    if rel.split("/", 1)[0] not in SHIPPED_PARTS:
        return
    for line_no, line in enumerate(lines, start=1):
        start = _comment_start(line)
        code = line if start < 0 else line[:start]
        if code.strip() == "":
            continue
        for match in STDOUT_CALL.finditer(code):
            if not _inside_string(code, match.start()):
                errors.append(
                    f"{rel}:{line_no}: ERROR: `print()` in shipped code is a debug line left "
                    "behind. Remove it, or surface the information through a signal or the "
                    "HUD instead of the console."
                )
                break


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


def _check_input_accept(rel: str, lines: list[str], errors: list[str]) -> None:
    """Refuse `accept_event()` inside an `_input()` callback, a Godot 4 no-op.

    `Control.accept_event()` only marks the event handled while a control processes
    `_gui_input()`. Called from `_input()`/`_unhandled_input()` it does nothing, so the
    same press still lands on the cells and handlers under the modal.
    `get_viewport().set_input_as_handled()` is the call that stops the whole chain.
    """
    for name, start, end in _function_bodies(lines):
        if name not in INPUT_CALLBACKS:
            continue
        for index in range(start, end):
            comment = _comment_start(lines[index])
            for match in ACCEPT_EVENT_CALL.finditer(lines[index]):
                if _inside_string(lines[index], match.start()):
                    continue
                if comment >= 0 and match.start() > comment:
                    continue
                errors.append(
                    f"{rel}:{index + 1}: ERROR: `accept_event()` inside `{name}()` is a "
                    "Godot 4 no-op; call `get_viewport().set_input_as_handled()` so the "
                    "event cannot reach the controls and handlers under the modal."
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


DIFF_FILE_HEADER = re.compile(r"^\+\+\+ b/(.+)$")
DIFF_HUNK = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@")
## Scripts the diff check reads. A `.gd` edit is the common case; the `Tools/` a model also
## writes gets the same shape rules, and a `.ps1` gets the shapes but not the code/comment ratio.
DIFF_PATH_SUFFIXES = (".gd", ".py", ".ps1")


def _git_diff(root: pathlib.Path, staged: bool, base: str | None = None) -> str | None:
    """The change against `HEAD` as diff text, or None when there is no baseline to compare.

    `git diff HEAD` is the working tree *and* the index against the last commit, which is the
    set an edit-in-progress occupies; `--cached` narrows it to what a commit would carry. An
    explicit `base` ref (a pull request's base commit) diffs `<base>...HEAD` instead - the
    committed range a CI checkout carries - so the gate can judge what a pull request adds
    rather than what the working tree happens to hold. A checkout with no commit yet has no
    `HEAD`, and that is a skip rather than a failure: there is nothing to compare against.
    """
    args = ["git", "-C", str(root), "diff", "-U0", "--no-color", "--no-ext-diff"]
    if base is not None:
        args.append(f"{base}...HEAD")
    else:
        if staged:
            args.append("--cached")
        args.append("HEAD")
    try:
        completed = subprocess.run(
            args, capture_output=True, text=True, encoding="utf-8", errors="replace", check=False
        )
    except OSError:
        return None
    if completed.returncode != 0:
        return None
    return completed.stdout


def _untracked_lines(root: pathlib.Path) -> list[tuple[str, int, str]]:
    """`(path, line_number, text)` for every line of an untracked script.

    A brand-new file is not in the diff yet, so `git diff HEAD` cannot see it: the junk comment
    is judged only after `git add`, which is the turn it was written. Reading the untracked
    files as if every line were added closes that window. A non-git tree yields nothing.
    """
    try:
        completed = subprocess.run(
            ["git", "-C", str(root), "ls-files", "--others", "--exclude-standard"],
            capture_output=True, text=True, encoding="utf-8", errors="replace", check=False,
        )
    except OSError:
        return []
    if completed.returncode != 0:
        return []
    found: list[tuple[str, int, str]] = []
    for raw in completed.stdout.splitlines():
        rel = raw.strip()
        if not rel.endswith(DIFF_PATH_SUFFIXES):
            continue
        path = root / rel
        if not path.is_file():
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except OSError:
            continue
        for line_no, line in enumerate(text.splitlines(), start=1):
            found.append((rel, line_no, line))
    return found


def _added_lines(diff_text: str) -> list[tuple[str, int, str]]:
    """`(path, line_number, text)` for every line a unified diff adds, in file order."""
    added: list[tuple[str, int, str]] = []
    path = ""
    line_no = 0
    for raw in diff_text.splitlines():
        header = DIFF_FILE_HEADER.match(raw)
        if header:
            path = header.group(1).strip()
            continue
        if raw.startswith("+++"):
            path = ""
            continue
        hunk = DIFF_HUNK.match(raw)
        if hunk:
            line_no = int(hunk.group(1))
            continue
        if not path:
            continue
        if raw.startswith("+"):
            added.append((path, line_no, raw[1:]))
            line_no += 1
        elif raw.startswith(" "):
            line_no += 1
    return added


def _removed_prose_counts(diff_text: str) -> dict[str, int]:
    """Count of `#` prose lines each file *removes*, so a condensing change is told from slop.

    The ratio rule below exists to stop a change writing prose instead of code. A change that
    deletes more commentary than it adds is cleaning up, not adding slop, and must not trip it.
    """
    counts: dict[str, int] = {}
    path = ""
    for raw in diff_text.splitlines():
        header = DIFF_FILE_HEADER.match(raw)
        if header:
            path = header.group(1).strip()
            continue
        if raw.startswith("+++") or raw.startswith("---") or raw.startswith("@@"):
            continue
        if not path or not raw.startswith("-"):
            continue
        if _prose_text(raw[1:]) != "":
            counts[path] = counts.get(path, 0) + 1
    return counts


def _code_text(line: str) -> str:
    """The code part of a line with its trailing comment removed."""
    start = _comment_start(line)
    return (line if start < 0 else line[:start]).strip()


def _is_prose_line(line: str) -> bool:
    """True when the line is only commentary: a `#`/`##` line, not a `##` doc or `#region`."""
    comment = _comment_text(line)
    return (
        comment != ""
        and _is_standalone_comment(line)
        and not comment.startswith(DOC_PREFIX)
        and not comment.startswith(REGION_MARKERS)
    )
def _added_findings(
    path: str, entries: list[tuple[int, str]], cap: int, file_lines: list[str] | None = None
) -> tuple[list[str], int, int]:
    """`(messages, prose lines, code lines)` for one file's added lines.

    This is the half of the gate a whole-file ratchet cannot give an agent: a file with room
    left on its ceiling can absorb a new narrated comment and still measure inside it, because
    the ratchet only holds a total. Reading the *added* lines keeps the new comment in view no
    matter what the file already carried, so "the file was already over" is never an excuse.

    `file_lines` is the post-change file, when the caller can read it: a comment added above a
    line this diff did not touch is otherwise missing from the hunk, and the restatement it
    makes would go unseen until a whole-file gate a skipped `--diff` never runs.
    """
    messages: list[str] = []
    shapes = path.endswith(DIFF_PATH_SUFFIXES)
    restating = path.endswith((".gd", ".py"))
    prose = 0
    code = 0
    run = 0
    previous = -10
    for index, (line_no, text) in enumerate(entries):
        comment = _prose_text(text)
        if shapes and comment:
            messages.extend(_junk_comments(path, line_no, comment))
            for pattern, kind in JUNK_RATCHET_PATTERNS:
                if pattern.match(comment):
                    messages.append(
                        f"{path}:{line_no}: ERROR: this change adds {kind}. Delete the comment: "
                        "the code beside it already says what it does, and git says what changed."
                    )
                    break
        if restating and comment and not _is_prose_line(text):
            code_line = _code_text(text)
            if code_line and _restates(comment, code_line):
                messages.append(
                    f"{path}:{line_no}: ERROR: this trailing comment restates the line it sits "
                    "on. Delete it: a `#` line earns its place only by stating a non-obvious *why*."
                )
        if not (restating and _is_prose_line(text)):
            if _code_text(text) != "":
                code += 1
            run = 0
            previous = line_no
            continue
        prose += 1
        if len(comment) > DEFAULT_MAX_COMMENT_LINE_CHARS:
            messages.append(
                f"{path}:{line_no}: ERROR: this change adds a {len(comment)}-char `#` line, over "
                f"the {DEFAULT_MAX_COMMENT_LINE_CHARS}-char ceiling. One telegraphic fact per line."
            )
        run = run + 1 if line_no == previous + 1 else 1
        previous = line_no
        if run == cap + 1:
            messages.append(
                f"{path}:{line_no}: ERROR: this change adds a block of {run} consecutive `#` "
                f"lines. A non-obvious *why* fits in {cap}; move the rest into the symbol's `##` "
                "contract, which the generated map actually publishes."
            )
        if run != 1:
            continue
        following = ""
        if index + 1 < len(entries) and entries[index + 1][0] - line_no <= RESTATEMENT_LOOKAHEAD:
            following = entries[index + 1][1]
        elif file_lines is not None and line_no - 1 < len(file_lines):
            following = _next_code_line(file_lines, line_no - 1)
        if following and not _is_prose_line(following) and _restates(comment, _code_text(following)):
            messages.append(
                f"{path}:{line_no}: ERROR: this comment restates the line below it. Delete it: "
                "a `#` line earns its place only by stating a non-obvious *why*."
            )
    return messages, prose, code


def _new_file_paths(diff_text: str) -> set[str]:
    """Paths a diff creates (a `--- /dev/null` side), so a brand-new script is judged at birth.

    A new file is the one place a god object can be born: the whole-tree ratchet only holds a
    legacy ceiling, so a new 500-line screen or a 300-line imperative UI would pass it. Reading
    the `--- /dev/null` side names the file the change creates, not the one it edits.
    """
    paths: set[str] = set()
    pending_new = False
    for raw in diff_text.splitlines():
        if raw.startswith("--- /dev/null"):
            pending_new = True
            continue
        if pending_new and raw.startswith("+++ "):
            candidate = raw[4:].strip()
            if candidate.startswith("b/"):
                candidate = candidate[2:]
            paths.add(candidate)
            pending_new = False
            continue
        if raw.startswith(("diff --git", "@@")):
            pending_new = False
    return paths


## A `GDTest/` hunk that swaps a value assertion for a presence-only matcher is the RT-14 shape,
## mirrored from `Tools/WeakenedAssertionRule.gd` so the pre-commit hook refuses it too.
TEST_DIR = "GDTest/"
TEST_ASSERT_MARKERS = ("assert_", "assert(")
PRESENCE_MATCHERS = ("is_not_null", "is_not_empty")
CHAIN_MODIFIERS = ("override_failure_message", "append_failure_message")
MATCHER_CALL = re.compile(r"\.([A-Za-z_]\w*)\(")
IDENTIFIER_CHARS = frozenset("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")


def _mask(text: str) -> str:
    """`text` with string-literal bodies blanked and any `#` comment cut, length kept.

    Masking rather than deleting keeps every index of the original line, so the marker and bracket
    scan reads the masked copy while a subject is sliced from the real text with its strings intact.
    """
    masked: list[str] = []
    quote = ""
    escaped = False
    for symbol in text:
        if quote:
            if escaped:
                escaped = False
                masked.append(" ")
            elif symbol == "\\":
                escaped = True
                masked.append(" ")
            elif symbol == quote:
                quote = ""
                masked.append(symbol)
            else:
                masked.append(" ")
            continue
        if symbol in ("'", '"'):
            quote = symbol
            masked.append(symbol)
            continue
        if symbol == "#":
            break
        masked.append(symbol)
    return "".join(masked)


def _calls_assertion(text: str) -> bool:
    """True when a line calls an assertion helper and is not a `func` declaration."""
    code = _mask(text).strip()
    if code.startswith(("func ", "static func ")):
        return False
    return _marker_start(code) >= 0


def _marker_start(code: str) -> int:
    """Where an assertion call starts in masked `code`, or -1."""
    for marker in TEST_ASSERT_MARKERS:
        start = code.find(marker)
        while start >= 0:
            if start == 0 or code[start - 1] not in IDENTIFIER_CHARS:
                return start
            start = code.find(marker, start + 1)
    return -1


def _closing_paren(masked: str, open_paren: int) -> int:
    """The index of the `)` that closes the `(` at `open_paren`, or -1."""
    depth = 0
    for index in range(open_paren, len(masked)):
        if masked[index] == "(":
            depth += 1
        elif masked[index] == ")":
            depth -= 1
            if depth == 0:
                return index
    return -1


def _assertion_parts(text: str) -> tuple[str, str]:
    """An assertion call as `(subject, chain)`: its argument expression and the matchers after it.

    The subject is the expression inside the call, cut from the real line so two string-keyed
    subjects (`data["name"]`, `data["id"]`) stay distinct; the chain is the masked tail.
    """
    masked = _mask(text)
    start = _marker_start(masked)
    open_paren = masked.find("(", start) if start >= 0 else -1
    close = _closing_paren(masked, open_paren) if open_paren >= 0 else -1
    if close < 0:
        return "", ""
    return " ".join(text[open_paren + 1:close].split()), masked[close + 1:]


def _chain_calls(chain: str) -> list[str]:
    """The method names a matcher chain calls at its top level, each call's arguments skipped.

    Skipping the balanced arguments is what keeps a call inside a failure-message argument
    (`override_failure_message("got %d" % items.size())`) from reading as a matcher of its own.
    """
    names: list[str] = []
    index = 0
    while index < len(chain):
        match = MATCHER_CALL.match(chain, index)
        if match is None:
            index += 1
            continue
        names.append(match.group(1))
        close = _closing_paren(chain, match.end() - 1)
        index = close + 1 if close >= 0 else len(chain)
    return names


def _is_weak_assertion(text: str) -> bool:
    """True when every matcher the chain calls at its top level is a presence check.

    A chain that keeps a value matcher beside `.is_not_null(` is not weak, and a failure-message
    modifier is not a matcher: it names the message, it does not test anything.
    """
    _subject, chain = _assertion_parts(text)
    calls = _chain_calls(chain)
    if not any(name in PRESENCE_MATCHERS for name in calls):
        return False
    return all(name in PRESENCE_MATCHERS or name in CHAIN_MODIFIERS for name in calls)


def _assemble_statements(side: list[tuple[int, str, bool]]) -> list[tuple[str, bool, int]]:
    """One side of a hunk as logical statements: `(text, changed, line_no)`.

    A statement continues while its brackets are open or its line ends with a backslash, so a
    matcher wrapped onto its own line is judged with the assertion call it sits under.
    """
    statements: list[tuple[str, bool, int]] = []
    parts: list[str] = []
    changed = False
    line_no = 0
    depth = 0
    for part_line, text, is_changed in side:
        stripped = text.rstrip()
        parts.append(stripped.rstrip("\\"))
        if is_changed:
            changed = True
            if not line_no:
                line_no = part_line
        core = _mask(stripped)
        depth += core.count("(") + core.count("[") + core.count("{")
        depth -= core.count(")") + core.count("]") + core.count("}")
        if depth > 0 or stripped.endswith("\\"):
            continue
        statements.append((" ".join(" ".join(parts).split()), changed, line_no))
        parts, changed, line_no, depth = [], False, 0, 0
    if parts:
        statements.append((" ".join(" ".join(parts).split()), changed, line_no))
    return statements


def _relaxed_assertions(
    old_side: list[tuple[int, str, bool]], new_side: list[tuple[int, str, bool]]
) -> list[tuple[int, str]]:
    """Added presence-only assertions whose subject keeps no value assertion in the added lines.

    A subject the changed lines still assert a value for is not relaxed, which is what lets a
    split assertion (`is_not_null()` plus `is_equal(wanted)`) read true. An untouched context
    line on the same expression is not that: before/after checks sit in one hunk, and the after
    one being replaced by a presence check is the relaxation RT-14 is about.
    """
    removed = _subjects(
        [
            text
            for text, changed, _ in _assemble_statements(old_side)
            if changed and _calls_assertion(text) and not _is_weak_assertion(text)
        ]
    )
    added = _assemble_statements(new_side)
    asserted = [text for text, changed, _ in added if changed and _calls_assertion(text)]
    kept = _subjects([text for text in asserted if not _is_weak_assertion(text)])
    relaxed: list[tuple[int, str]] = []
    for text, changed, line_no in added:
        if not changed or not _calls_assertion(text) or not _is_weak_assertion(text):
            continue
        subject = _assertion_parts(text)[0]
        if subject and subject in removed and subject not in kept:
            relaxed.append((line_no, text))
    return relaxed


def _subjects(statements: list[str]) -> set[str]:
    """The subject expressions a set of assertion statements attach to, blanks dropped."""
    found: set[str] = set()
    for text in statements:
        subject = _assertion_parts(text)[0]
        if subject:
            found.add(subject)
    return found


def _assertion_weakening_findings(diff_text: str) -> list[str]:
    """`GDTest/` hunks that drop a value assertion and add a weaker matcher in its place.

    Hunk-scoped like `Tools/WeakenedAssertionRule.gd`: a new strong test added elsewhere in the
    same file does not excuse relaxing an existing assertion, and an unrelated strong assertion
    added beside a weakened one does not hide it - the two sides pair by subject expression.
    """
    old_sides: dict[tuple[str, int], list[tuple[int, str, bool]]] = {}
    new_sides: dict[tuple[str, int], list[tuple[int, str, bool]]] = {}
    path = ""
    line_no = 0
    hunk = -1
    for raw in diff_text.splitlines():
        header = DIFF_FILE_HEADER.match(raw)
        if header:
            path = header.group(1).strip()
            continue
        if raw.startswith(("---", "+++")):
            continue
        if raw.startswith("@@"):
            hunk += 1
            match = DIFF_HUNK.match(raw)
            line_no = int(match.group(1)) if match else 0
            continue
        if not (path.startswith(TEST_DIR) and path.endswith(".gd")):
            continue
        key = (path, hunk)
        if raw.startswith("-"):
            old_sides.setdefault(key, []).append((0, raw[1:], True))
        elif raw.startswith("+"):
            new_sides.setdefault(key, []).append((line_no, raw[1:], True))
            line_no += 1
        elif raw.startswith(" "):
            old_sides.setdefault(key, []).append((0, raw[1:], False))
            new_sides.setdefault(key, []).append((line_no, raw[1:], False))
            line_no += 1
    messages: list[str] = []
    for key in sorted(new_sides):
        for line_no_value, _text in _relaxed_assertions(old_sides.get(key, []), new_sides[key]):
            messages.append(
                f"{key[0]}:{line_no_value}: ERROR: this change relaxes an assertion to a weaker "
                "matcher. Fix the code or keep the value assertion."
            )
    return messages


def _check_added(
    diff_text: str,
    extra: list[tuple[str, int, str]] | None = None,
    root: pathlib.Path | None = None,
) -> list[str]:
    """Every error this change's *added* lines earn, keyed by `path:line`.

    Deliberately independent of the ratchet baseline: the baseline says which files have slack,
    and an edit uses that slack to slip a narrated comment back in. `extra` carries the lines of
    untracked files, which `git diff HEAD` cannot see until they are staged. `root`, when given,
    lets a standalone comment be judged against the code below it even when that code line was
    not part of the hunk. A pure function of the diff text, so the suite can pin it without a
    git checkout. A new file is judged at birth too: the whole-tree ratchet only holds a legacy
    ceiling, so a new game script over `NEW_FILE_MAX_LINES` or a new `Scenes/` screen that
    hand-builds its UI is refused here rather than slipping in under the ceiling.
    """
    added = _added_lines(diff_text)
    if extra:
        added.extend(extra)
    by_file: dict[str, list[tuple[int, str]]] = {}
    for path, line_no, text in added:
        if path.endswith(DIFF_PATH_SUFFIXES):
            by_file.setdefault(path, []).append((line_no, text))
    untracked_paths = {path for path, _, _ in (extra or [])}
    new_paths = _new_file_paths(diff_text) | untracked_paths
    removed_prose = _removed_prose_counts(diff_text)
    messages: list[str] = []
    for path, entries in sorted(by_file.items()):
        file_lines = None
        if root is not None:
            candidate = root / path
            try:
                if candidate.is_file():
                    file_lines = candidate.read_text(encoding="utf-8").splitlines()
            except OSError:
                file_lines = None
        file_messages, prose, code = _added_findings(
            path, entries, DEFAULT_MAX_COMMENT_BLOCK_LINES, file_lines
        )
        messages.extend(file_messages)
        if (
            path.endswith(".gd")
            and prose >= DIFF_MIN_COMMENT_LINES
            and prose > code
            and prose > removed_prose.get(path, 0)
        ):
            messages.append(
                f"{path}: ERROR: this change adds {prose} commentary lines against {code} lines "
                "of code. A change explains itself through the code, one `#` line for a "
                "non-obvious *why*, and a `##` contract on the symbol."
            )
        if path in new_paths and path.endswith(".gd"):
            if path.startswith(NEW_FILE_GAME_DIRS) and len(entries) > NEW_FILE_MAX_LINES:
                messages.append(
                    f"{path}: ERROR: this new script is {len(entries)} lines, over the "
                    f"{NEW_FILE_MAX_LINES}-line ceiling for a new game script. Split it by "
                    "responsibility, or author the screen as a `.tscn` scene + a shared `Theme`."
                )
            if path.startswith("Scenes/"):
                ui_calls = sum(
                    len(IMPERATIVE_UI_NEW.findall(_code_text(text))) for _, text in entries
                )
                if ui_calls >= IMPERATIVE_UI_THRESHOLD:
                    messages.append(
                        f"{path}: ERROR: this new screen hand-builds {ui_calls} UI nodes with "
                        "`*.new()`. Author it as a `.tscn` scene + a shared `Theme` resource so "
                        "a designer can inspect it, instead of imperative GDScript."
                    )
        if (
            path in new_paths
            and path.endswith((".gd", ".py"))
            and path.startswith(NEW_FILE_TOOL_DIRS)
            and len(entries) > NEW_FILE_TOOL_MAX_LINES
        ):
            messages.append(
                f"{path}: ERROR: this new script is {len(entries)} lines, over the "
                f"{NEW_FILE_TOOL_MAX_LINES}-line ceiling for a new tool or test script. "
                "Split it by responsibility."
            )
    messages.extend(_assertion_weakening_findings(diff_text))
    return messages


def _clone_check() -> Any:
    """The sibling clone gate, loaded by path so no caller depends on `sys.path`."""
    path = pathlib.Path(__file__).with_name("clone_check.py")
    if not path.is_file():
        return None
    spec = importlib.util.spec_from_file_location("clone_check", path)
    if spec is None or spec.loader is None:
        return None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _tools_line_count(root: pathlib.Path) -> int:
    """Non-test lines under `Tools/`, held by the harness-size ratchet."""
    tools = root / "Tools"
    if not tools.is_dir():
        return 0
    total = 0
    for path in sorted(tools.rglob("*")):
        if not path.is_file() or path.suffix not in TOOLS_LINE_SUFFIXES:
            continue
        if path.name.endswith(TOOLS_TEST_SUFFIX) or EXCLUDED_PARTS.intersection(path.parts):
            continue
        try:
            total += len(path.read_text(encoding="utf-8", errors="replace").splitlines())
        except OSError:
            continue
    return total


def _legacy_clone_count(root: pathlib.Path) -> int | None:
    """Unique duplicate function pairs left in the game tree, or None when unmeasurable."""
    module = _clone_check()
    if module is None or not hasattr(module, "tree_duplicate_count"):
        return None
    return int(module.tree_duplicate_count(root))


def _check_tree_ratchets(
    root: pathlib.Path, baseline: dict, errors: list[str], warnings: list[str]
) -> None:
    tools_section = baseline.get("tools_lines")
    if isinstance(tools_section, dict) and "total" in tools_section:
        _check_ratchet(
            "`Tools/` non-test lines",
            _tools_line_count(root),
            int(tools_section["total"]),
            True,
            "Shrink the harness instead of growing it.",
            errors,
            warnings,
        )
    else:
        errors.append("`Tools/` non-test lines: ERROR: baseline section `tools_lines.total` is missing")
    clone_section = baseline.get("legacy_clones")
    if isinstance(clone_section, dict) and "pairs" in clone_section:
        clone_count = _legacy_clone_count(root)
        if clone_count is None:
            errors.append(
                "legacy duplicate function pairs: ERROR: Tools/clone_check.tree_duplicate_count "
                "is unavailable, so the ratchet cannot be measured"
            )
        else:
            _check_ratchet(
                "legacy duplicate function pairs",
                clone_count,
                int(clone_section["pairs"]),
                True,
                "Reuse the existing owner instead of copying it.",
                errors,
                warnings,
            )
    else:
        errors.append("legacy duplicate function pairs: ERROR: baseline section `legacy_clones.pairs` is missing")


def _clone_findings(root: pathlib.Path, diff_text: str, extra, staged: bool) -> list[str]:
    """Duplicated functions/blocks the change adds, judged by Tools/clone_check.py."""
    module = _clone_check()
    if module is None:
        return []
    return list(module.diff_duplicates(root, diff_text, extra, staged=staged))


def lint_diff(root: pathlib.Path, staged: bool, base: str | None = None) -> int:
    """The `--diff` mode: refuses the commentary this change adds, not the commentary it inherits.

    Untracked new scripts are judged as if every line were added, because `git diff HEAD` cannot
    see them until `git add` - which is the turn the junk comment was written. An explicit
    `--base` that cannot be diffed fails instead of passing: a gate that silently skips its run
    is worse than one that is red, so an unfetched base ref has to stop a pull request.
    """
    diff_text = _git_diff(root, staged, base)
    if diff_text is None:
        if base is not None:
            print(f"Anti-slop diff check: could not diff `{base}...HEAD` (is the ref fetched?).")
            return 1
        print("Anti-slop diff check: no git baseline to compare against (no HEAD, or git missing).")
        return 0
    extra = None if staged else _untracked_lines(root)
    errors = _check_added(diff_text, extra, None if staged else root)
    errors.extend(_clone_findings(root, diff_text, extra, staged))
    if errors:
        print("\n".join(errors))
        print(f"\nAnti-slop diff check failed: {len(errors)} violation(s).")
        return 1
    print("Anti-slop diff check passed: this change adds no comment that only repeats the code.")
    return 0


def lint(root: pathlib.Path, strict: bool, only=None) -> int:
    baseline = _load_baseline(root)
    defaults = baseline["defaults"]
    max_file_lines = int(defaults.get("max_file_lines", DEFAULT_MAX_FILE_LINES))
    max_function_lines = int(defaults.get("max_function_lines", DEFAULT_MAX_FUNCTION_LINES))
    max_complexity = int(defaults.get("max_complexity", DEFAULT_MAX_COMPLEXITY))
    max_comments = int(defaults.get("max_comments", DEFAULT_MAX_COMMENTS))
    max_symbol_doc = int(defaults.get("max_symbol_doc_lines", DEFAULT_MAX_SYMBOL_DOC_LINES))
    max_header_doc = int(defaults.get("max_header_doc_lines", DEFAULT_MAX_HEADER_DOC_LINES))
    max_junk = int(defaults.get("max_junk_comments", DEFAULT_MAX_JUNK_COMMENTS))
    max_block = int(defaults.get("max_comment_block_lines", DEFAULT_MAX_COMMENT_BLOCK_LINES))
    file_baseline: dict = baseline["files"]
    function_baseline: dict = baseline["functions"]
    complexity_baseline: dict = baseline["complexity"]
    get_parent_baseline: dict = baseline["get_parent"]
    comment_baseline: dict = baseline["comments"]
    doc_header_baseline: dict = baseline["doc_header"]
    junk_baseline: dict = baseline["junk"]
    block_baseline: dict = baseline["comment_block"]

    errors: list[str] = []
    warnings: list[str] = []
    seen_files: set[str] = set()
    seen_functions: set[str] = set()
    seen_get_parent: set[str] = set()
    seen_comments: set[str] = set()
    seen_doc_header: set[str] = set()
    seen_junk: set[str] = set()
    seen_blocks: set[str] = set()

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
        _check_shipped_prints(rel, lines, errors)
        _check_core_purity(rel, path, lines, errors)
        _check_region_balance(rel, lines, errors)
        _check_input_accept(rel, lines, errors)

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
        seen_junk.add(rel)
        _check_junk(
            rel,
            lines,
            int(junk_baseline.get(rel, max_junk)),
            rel in junk_baseline,
            errors,
            warnings,
        )
        seen_blocks.add(rel)
        _check_comment_blocks(
            rel,
            lines,
            int(block_baseline.get(rel, max_block)),
            rel in block_baseline,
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
        _check_tree_ratchets(root, baseline, errors, warnings)
        _warn_stale(set(file_baseline), seen_files, "file", warnings)
        _warn_stale(set(function_baseline), seen_functions, "function", warnings)
        _warn_stale(set(complexity_baseline), seen_functions, "function", warnings)
        _warn_stale(set(get_parent_baseline), seen_get_parent, "file", warnings)
        _warn_stale(set(comment_baseline), seen_comments, "file", warnings)
        _warn_stale(set(doc_header_baseline), seen_doc_header, "file", warnings)
        _warn_stale(set(junk_baseline), seen_junk, "file", warnings)
        _warn_stale(set(block_baseline), seen_blocks, "file", warnings)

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
    parser.add_argument(
        "--diff",
        action="store_true",
        help=(
            "Judge what this change ADDS against HEAD instead of the whole tree: a narrated or "
            "code-restating comment (standalone or trailing) on an added line fails even when the "
            "file's ratchet has slack, and an untracked new script is judged before `git add`. "
            "The act-mode loop's check, not the gate."
        ),
    )
    parser.add_argument(
        "--staged",
        action="store_true",
        help="With --diff: judge the index (what a commit would carry) instead of the working tree.",
    )
    parser.add_argument(
        "--base",
        default=None,
        metavar="REF",
        help=(
            "With --diff: judge `<REF>...HEAD` (a pull request's base commit) instead of the "
            "working tree. A ref git cannot diff fails the check rather than skipping it."
        ),
    )
    args = parser.parse_args()
    if args.staged and args.base:
        parser.error("--staged compares the index against HEAD; --base compares a committed range.")
    if args.staged and not args.diff:
        parser.error("--staged only narrows --diff; pass --diff too.")
    if args.base and not args.diff:
        parser.error("--base only narrows --diff; pass --diff too.")
    if args.diff:
        return lint_diff(args.root.resolve(), args.staged, args.base)
    return lint(args.root.resolve(), args.strict, args.files)


if __name__ == "__main__":
    sys.exit(main())
