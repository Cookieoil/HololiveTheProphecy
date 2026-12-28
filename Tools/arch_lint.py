#!/usr/bin/env python3
"""Architecture gate: the layer direction, tree-path and authored-art rules prose states without
a gate.

The art rule exists because a view once grew its own icon: a GDScript pixel mask (`set_pixel`)
standing in for an asset nobody drew, which reads as an invented glyph on screen and cannot be
swapped by an artist. Every UI icon must arrive as an authored `Texture2D`.

`AGENTS.md` and `.agents/adr/0001-pure-core-logic.md` say the pure-logic layers point only
downward, and that no script reaches into a hardcoded tree path. Those sentences are enforced
today only in prose: `Tools/line_godot_slop.py` bans a `Core/` script that *extends* a Node,
but it cannot see a `Core/` script that preloads a scene, and nothing at all sees a
`get_node("/root/...")` shortcut or a `Skills/` script that reaches for a view. A wrong
reference there still compiles, still passes every test that does not exercise that branch, and
only shows up as a headless suite that suddenly needs a SceneTree - three layers away from the
line that caused it.

Why a separate file instead of another rule in the anti-slop lint: that gate is the ratchet over
sizes, branches and comment shapes, and its per-file baselines are the reason a rule there can
only ever tighten. These invariants hold at zero findings across the whole repository, so they
belong in a gate that is simply green - and a second copy of the slop rules would be a cache
that goes stale, which is why nothing here repeats them.

What counts as a reference: a `res://` path literal in code or a `#` comment (a doc comment
that points at a layer is the same promise as a preload), matched by directory, not by file, so
a rename inside the layer cannot hide it. What is deliberately ignored: `addons/`, `Trash/`,
generated captures and anything under `Tools/` or `GDTest/`, which inspect the tree on purpose.

Two UI-table rules: a shipped view may not assign a CanvasLayer band as a raw integer
(`Scenes/HUD/UiLayers.gd` is the table), and may not borrow a shared colour token off the widget
that declares one (`Scenes/HUD/UiPalette.gd` is the table). A literal band and a
`DebugMenuPopup.PANEL_BG` are both how a view ends up coupled to a sibling it never owned.

Usage:
    python Tools/arch_lint.py            # repo root inferred from this file
    python Tools/arch_lint.py --root .   # explicit root

Exit codes: 0 clean, 1 at least one violation.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys

# Generated output, third-party code and scratch space are never linted.
EXCLUDED_PARTS = {"addons", ".godot", "Trash", "bin", "reports", "__pycache__", "Playground"}

# Tools and tests drive the tree deliberately (the playtest walks the live scene, the
# fixtures build one), so only the shipped layers are judged for a hardcoded tree path.
TREE_PATH_EXEMPT_PARTS = {"Tools", "GDTest"}

## The layers that may point only downward. `Core/` is the pure-logic base the headless suite
## covers, and `Skills/` is effect logic in the same shape, so neither may name a global
## manager or a view.
PURE_LAYERS = ("Core", "Skills")
PURE_FORBIDDEN = ("Managers", "Scenes", "Shaders")

## `Managers/` is the global layer above the core. It may name the core, but a manager that
## preloads a scene drags the whole UI into every headless run that boots the autoloads.
MANAGER_LAYER = "Managers"
MANAGER_FORBIDDEN = ("Scenes", "Shaders")

## `get_node("/root/...")` hardcodes the tree a node happens to sit in, so it breaks silently
## when the scene is reparented or embedded under a second root. Signal Up, Call Down exists
## to remove the need for it.
ABSOLUTE_TREE_PATH = re.compile(r"""["']/root/""")

## A shipped view may not draw its own art. `set_pixel()` inside `Scenes/` is how a synthesized
## icon gets born: a hand-written pixel mask standing in for an asset nobody authored, which an
## artist cannot swap from the Inspector and which never matches the hand-drawn set. The one
## allowlisted file draws an anti-aliased slider thumb - chrome geometry, not a semantic icon -
## and is named here rather than exempted by a rule.
PROCEDURAL_PIXEL = re.compile(r"""\bset_pixelv?\s*\(""")
ART_DRAWING_LAYER = "Scenes"
ART_DRAWING_ALLOWED = {"Scenes/HUD/SettingsRowChrome.gd"}

## The shipped view layer. Every UI-table invariant below is judged only here: the tooling and
## the suites drive the tree deliberately, and the pure-logic layers have their own rules.
VIEW_LAYER = "Scenes"

## A view may not pick its own CanvasLayer band as a raw integer: the z-order table is
## `Scenes/HUD/UiLayers.gd`, and a literal here is a band no other window can read. The `.tscn`
## scenes are exempt because the editor writes their layer values.
CANVAS_LAYER_LITERAL = re.compile(
    r"""\.layer\s*=\s*-?\d+\b|const\s+\w*LAYER\w*\s*:\s*int\s*=\s*-?\d+\b"""
)
LAYER_TABLE_SCRIPT = "Scenes/HUD/UiLayers.gd"

## A view may not read a shared colour token off the widget that happens to declare one: the
## debug palette, the bindings page and the tooltip slab keep those names only for the suites
## that pin them (`GDTest/` is exempt). Production UI reads `UiPalette` instead.
PALETTE_TABLE_SCRIPT = "Scenes/HUD/UiPalette.gd"
PALETTE_TOKEN_OWNERS = ("DebugMenuPopup", "HotkeysTabView", "HudTooltip")
PALETTE_TOKEN_NAMES = (
    "BODY_COLOR",
    "BOLT_ON_BG",
    "BOLT_ON_BORDER",
    "CAPTION_COLOR",
    "CAPTURE_COLOR",
    "KEYCAP_ACTIVE_BORDER",
    "KEYCAP_BG",
    "KEYCAP_BORDER",
    "KEYCAP_HOVER_BG",
    "KEYCAP_PRESSED_BG",
    "LOCKED_COLOR",
    "OVERFLOW_COLOR",
    "PANEL_BG",
    "PANEL_BORDER",
    "QUICK_CAST_ON_COLOR",
    "READY_COLOR",
    "READOUT_COLOR",
    "SECTION_COLOR",
    "TITLE_COLOR",
)
## The palette token a borrowed name maps to, where the widget's own name differs.
PALETTE_TOKEN_TARGETS: dict[str, str] = {"BODY_COLOR": "READOUT_COLOR"}
BORROWED_PALETTE_TOKEN = re.compile(
    r"""\b("""
    + "|".join(PALETTE_TOKEN_OWNERS)
    + r""")\s*\.\s*("""
    + "|".join(PALETTE_TOKEN_NAMES)
    + r""")\b"""
)

COMMENT_LINE = re.compile(r"^[ \t]*#")

## The whole `res://` literal on a line, for the message: the layer prefix is what fires the
## rule, but the file it names is what the fix has to move.
FULL_PATH = re.compile(r"""res://[^\s"'`,)]+""")


def _layer_reference(layer: str) -> re.Pattern[str]:
    """The `res://` path literal that names one layer's directory."""
    return re.compile(r"""res://""" + re.escape(layer) + r"/")


def _iter_scripts(root: pathlib.Path):
    for path in sorted(root.rglob("*.gd")):
        if EXCLUDED_PARTS.intersection(path.parts):
            continue
        yield path


def _rel(path: pathlib.Path, root: pathlib.Path) -> str:
    return path.relative_to(root).as_posix()


def _layers_for(parts: tuple[str, ...]) -> tuple[str, ...]:
    """The `res://` layers this script may not name, by its top directory."""
    if parts and parts[0] in PURE_LAYERS:
        return PURE_FORBIDDEN
    if parts and parts[0] == MANAGER_LAYER:
        return MANAGER_FORBIDDEN
    return ()


def _check_layers(rel: str, parts: tuple[str, ...], lines: list[str], errors: list[str]) -> None:
    """Fails a pure-logic or manager script that names a layer above it."""
    forbidden = _layers_for(parts)
    if not forbidden:
        return
    patterns = [(layer, _layer_reference(layer)) for layer in forbidden]
    for line_no, line in enumerate(lines, start=1):
        for layer, pattern in patterns:
            match = pattern.search(line)
            if not match:
                continue
            # The whole `res://...` literal, not just the layer prefix: the file it names is
            # what the fix has to move, and a message quoting `res://Scenes/` alone sends the
            # reader looking for which of the layer's files it was. Search from the offending
            # prefix, not the start of the line, or a legitimate path earlier on the same line
            # gets quoted instead of the forbidden one.
            target = FULL_PATH.search(line, match.start())
            named = target.group(0) if target else match.group(0)
            errors.append(
                f"{rel}:{line_no}: ERROR: `{parts[0]}/` names `{named}`, a layer above it. "
                f"The dependency points upward, so a headless run of this script now needs "
                f"the {layer} layer loaded.\n"
                f"  FIX: keep the reference out of `{parts[0]}/` - emit a typed EventBus "
                f"signal (or return a typed value) instead of naming the {layer} path."
            )


def _check_tree_paths(rel: str, parts: tuple[str, ...], lines: list[str], errors: list[str]) -> None:
    """Fails a hardcoded `/root/...` node path outside the tooling."""
    if TREE_PATH_EXEMPT_PARTS.intersection(parts):
        return
    for line_no, line in enumerate(lines, start=1):
        if COMMENT_LINE.match(line):
            continue
        if not ABSOLUTE_TREE_PATH.search(line):
            continue
        errors.append(
            f"{rel}:{line_no}: ERROR: a hardcoded absolute tree path (`\"/root/...\"`). It "
            f"breaks silently when the scene is reparented or embedded under a second root.\n"
            f"  FIX: inject the node via `@export`/`@onready` from a parent that owns the "
            f"tree, or emit a typed signal - never reach for `get_node(\"/root/...\")`."
        )


def _check_procedural_art(
    rel: str, parts: tuple[str, ...], lines: list[str], errors: list[str]
) -> None:
    """Fails a shipped view that draws pixels instead of loading an authored texture."""
    if not parts or parts[0] != ART_DRAWING_LAYER or rel in ART_DRAWING_ALLOWED:
        return
    for line_no, line in enumerate(lines, start=1):
        if COMMENT_LINE.match(line) or not PROCEDURAL_PIXEL.search(line):
            continue
        errors.append(
            f"{rel}:{line_no}: ERROR: `set_pixel()` draws a glyph in code, so no artist can "
            f"swap it and it cannot match the hand-drawn icon set.\n"
            f"  FIX: load an authored `Texture2D` - `res://Scenes/BattleScene/Assets/icon.svg` "
            f"while the icon is a placeholder, or a catalog entry - into an `@export` slot."
        )


def _check_canvas_layer_literals(
    rel: str, parts: tuple[str, ...], lines: list[str], errors: list[str]
) -> None:
    """Fails a shipped view that hands a CanvasLayer a raw integer band."""
    if not parts or parts[0] != VIEW_LAYER or rel == LAYER_TABLE_SCRIPT:
        return
    for line_no, line in enumerate(lines, start=1):
        if COMMENT_LINE.match(line) or not CANVAS_LAYER_LITERAL.search(line):
            continue
        errors.append(
            f"{rel}:{line_no}: ERROR: a CanvasLayer band as a raw integer. The z-order table "
            f"is `{LAYER_TABLE_SCRIPT}`, so a literal here is a band no other window can read.\n"
            f"  FIX: name the band in `{LAYER_TABLE_SCRIPT}` and assign `UiLayers.<BAND>`."
        )


def _check_borrowed_palette(
    rel: str, parts: tuple[str, ...], path: pathlib.Path, lines: list[str], errors: list[str]
) -> None:
    """Fails a view that reads a shared colour token off the widget that declares it."""
    if not parts or parts[0] != VIEW_LAYER:
        return
    for line_no, line in enumerate(lines, start=1):
        if COMMENT_LINE.match(line):
            continue
        match = BORROWED_PALETTE_TOKEN.search(line)
        if not match or path.stem == match.group(1):
            continue
        target = PALETTE_TOKEN_TARGETS.get(match.group(2), match.group(2))
        errors.append(
            f"{rel}:{line_no}: ERROR: `{match.group(0)}` borrows a shared colour token off "
            f"{match.group(1)}, so shipped UI depends on that widget's surface.\n"
            f"  FIX: read `UiPalette.{target}` from `{PALETTE_TABLE_SCRIPT}` instead."
        )


def lint(root: pathlib.Path) -> int:
    """Judge every first-party script; returns 0 when the invariants hold."""
    errors: list[str] = []
    checked = 0
    for path in _iter_scripts(root):
        rel = _rel(path, root)
        parts = tuple(rel.split("/"))
        checked += 1
        lines = path.read_text(encoding="utf-8").splitlines()
        _check_layers(rel, parts, lines, errors)
        _check_tree_paths(rel, parts, lines, errors)
        _check_procedural_art(rel, parts, lines, errors)
        _check_canvas_layer_literals(rel, parts, lines, errors)
        _check_borrowed_palette(rel, parts, path, lines, errors)

    if checked == 0:
        errors.append(
            "no first-party script was read, so the invariants were never judged.\n"
            "  FIX: run from the repository root (`python Tools/arch_lint.py --root .`)."
        )

    if errors:
        print("\n".join(errors))
        print(f"\nArchitecture lint failed: {len(errors)} violation(s) over {checked} script(s).")
        return 1
    print(f"Architecture lint passed ({checked} script(s) checked).")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    args = parser.parse_args()
    return lint(args.root.resolve())


if __name__ == "__main__":
    sys.exit(main())

