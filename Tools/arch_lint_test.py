#!/usr/bin/env python3
"""Regression suite for Tools/arch_lint.py - the layer-direction gate itself.

    python Tools/arch_lint_test.py

Why this exists: the gate is green across the whole repository today, and a gate that is green
is exactly the one that can silently stop gating. Its two failure directions matter in
opposite ways - too eager turns a legitimate downward reference into a red build, too lax
reports "passed" over the `res://Scenes/` path that made a headless suite need a SceneTree.
Both are pinned here, first as end-to-end runs against a scratch tree this suite writes, then
against the repository itself.

Run it after touching the layer lists or the tree-path rule.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("arch_lint.py")
REPO_ROOT = MODULE.resolve().parent.parent
WORK = Path(tempfile.mkdtemp(prefix="arch-lint-test-"))

spec = importlib.util.spec_from_file_location("arch_lint", MODULE)
arch_lint = importlib.util.module_from_spec(spec)
spec.loader.exec_module(arch_lint)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def clear() -> None:
    if not WORK.is_dir():
        WORK.mkdir(parents=True, exist_ok=True)
        return
    for child in WORK.iterdir():
        if child.is_dir():
            shutil.rmtree(child)
        else:
            child.unlink()


def scene(scripts: dict) -> None:
    """Lays out one whole tree, so every run is judged end to end."""
    clear()
    for rel, text in scripts.items():
        path = WORK / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")


def run() -> tuple[int, str]:
    buffer = io.StringIO()
    with contextlib.redirect_stdout(buffer):
        code = arch_lint.lint(WORK)
    return code, buffer.getvalue()


def non_blank(text: str) -> str:
    for line in text.splitlines():
        if line.strip():
            return line.strip()
    return ""


CLEAN_SCRIPT = "extends RefCounted\n\n\nfunc value() -> int:\n\treturn 1\n"


# ------------------------------------------------------------------------ units
check(
    "a pure-logic layer may not name a view",
    arch_lint._layers_for(("Core", "Card.gd")) == ("Managers", "Scenes", "Shaders"),
    str(arch_lint._layers_for(("Core", "Card.gd"))),
)
check(
    "a manager may not name a view but may name the core",
    arch_lint._layers_for(("Managers", "GameManager.gd")) == ("Scenes", "Shaders"),
    str(arch_lint._layers_for(("Managers", "GameManager.gd"))),
)
check(
    "a scene script is not judged for what it names",
    arch_lint._layers_for(("Scenes", "HUD", "Bar.gd")) == (),
    str(arch_lint._layers_for(("Scenes", "HUD", "Bar.gd"))),
)


# -------------------------------------------------------------- end to end, clean
scene({"Core/Card.gd": CLEAN_SCRIPT, "Managers/GameManager.gd": CLEAN_SCRIPT})
code, output = run()
check("a tree with no upward reference passes", code == 0 and "passed" in output, output)

scene({"Managers/GameManager.gd": 'const CARD: String = "res://Core/Card.gd"\n'})
code, output = run()
check("a manager naming the core still passes", code == 0, output)

scene({"Scenes/HUD/Bar.gd": 'const SELF: String = "res://Scenes/HUD/Bar.tscn"\n'})
code, output = run()
check("a scene naming its own layer still passes", code == 0, output)


# ----------------------------------------------------------- end to end, violations
scene({"Core/Card.gd": 'const VIEW: String = "res://Scenes/HUD/Bar.tscn"\n'})
code, output = run()
check(
    "a core script preloading a scene fails with the fix",
    code == 1 and "a layer above it" in output and "FIX:" in output,
    output,
)

scene({"Core/Card.gd": 'const BUS: String = "res://Managers/EventBus.gd"\n'})
code, output = run()
check("a core script naming a manager fails", code == 1 and "Managers/" in output, output)

scene({"Skills/Burn.gd": 'const VIEW: String = "res://Shaders/burn.gdshader"\n'})
code, output = run()
check("a skill naming a shader fails", code == 1 and "Shaders/" in output, output)

scene({"Core/Card.gd": "## The view lives in res://Scenes/HUD/Bar.tscn.\n" + CLEAN_SCRIPT})
code, output = run()
check(
    "a doc comment naming a layer is the same promise as a preload",
    code == 1 and "Bar.tscn" in output,
    output,
)

scene({"Core/Card.gd": 'const PATH: Dictionary = {"core": "res://Core/Card.gd", "view": "res://Scenes/HUD/Bar.tscn"}\n'})
code, output = run()
check(
    "the message quotes the forbidden path, not an allowed one earlier on the line",
    code == 1 and "`res://Scenes/HUD/Bar.tscn`" in output,
    output,
)

scene({"Scenes/HUD/Bar.gd": 'func go(tree: SceneTree) -> void:\n\ttree.get_node("/root/Game")\n'})
code, output = run()
check(
    "a hardcoded absolute tree path fails with the fix",
    code == 1 and "absolute tree path" in output and "FIX:" in output,
    output,
)

scene({"GDTest/TreeTest.gd": 'func go(tree: SceneTree) -> void:\n\ttree.get_node("/root/Game")\n'})
code, output = run()
check("a test may walk the tree it built", code == 0, output)

scene({"Scenes/HUD/Bar.gd": '# The old path was "/root/Game" before the reparent.\n' + CLEAN_SCRIPT})
code, output = run()
check("a comment quoting the old path is not a use", code == 0, output)


# The art rule: a view may not synthesize a glyph an artist cannot swap.
DRAWN_ICON = "func glyph() -> void:\n\timage.set_pixel(1, 1, Color.WHITE)\n"

scene({"Scenes/BattleUnit/Bar.gd": DRAWN_ICON})
code, output = run()
check(
    "a view drawing its own glyph fails with the authored-texture fix",
    code == 1 and "draws a glyph in code" in output and "icon.svg" in output,
    output,
)

scene({"Scenes/HUD/SettingsRowChrome.gd": DRAWN_ICON})
code, output = run()
check("the allowlisted slider thumb may still draw its disc", code == 0, output)

scene({"Scenes/BattleUnit/SettingsRowChrome.gd": DRAWN_ICON})
code, output = run()
check(
    "the allowlist lands on the path, not on the file name",
    code == 1 and "draws a glyph in code" in output,
    output,
)

DRAWN_ICON_VEC = "func glyph() -> void:\n\timage.set_pixelv(Vector2i(1, 1), Color.WHITE)\n"

scene({"Scenes/BattleUnit/Bar.gd": DRAWN_ICON_VEC})
code, output = run()
check(
    "a view writing a pixel through the vector overload fails too",
    code == 1 and "draws a glyph in code" in output,
    output,
)

scene({"Scenes/BattleUnit/Bar.gd": "# A hand-rolled mask used set_pixel() once; icon.svg replaced it.\n" + CLEAN_SCRIPT})
code, output = run()
check("a comment naming set_pixel is not a call", code == 0, output)

scene({"Tools/PixelTool.gd": DRAWN_ICON})
code, output = run()
check("tooling may draw pixels for a capture or a fixture", code == 0, output)


# The z-band rule: a shipped view names its band in UiLayers instead of an integer.
LAYER_ASSIGNMENT = "func mount(layer: CanvasLayer) -> void:\n\tlayer.layer = 25\n"

scene({"Scenes/HUD/Bar.gd": LAYER_ASSIGNMENT})
code, output = run()
check(
    "a view assigning a raw CanvasLayer band fails with the table fix",
    code == 1 and "raw integer" in output and "UiLayers" in output,
    output,
)

scene({"Scenes/HUD/Bar.gd": "const MOUNT_LAYER: int = 25\n" + CLEAN_SCRIPT})
code, output = run()
check(
    "a bare layer constant fails too, so the band cannot hide in a const",
    code == 1 and "raw integer" in output,
    output,
)

scene({"Scenes/HUD/Bar.gd": "const MOUNT_LAYER: int = UiLayers.SETTINGS\n" + CLEAN_SCRIPT})
code, output = run()
check("a band named through UiLayers passes", code == 0, output)

scene({"Scenes/HUD/UiLayers.gd": "const SETTINGS: int = 25\n" + CLEAN_SCRIPT})
code, output = run()
check("the band table itself spells the numbers", code == 0, output)

scene({"Scenes/HUD/Bar.gd": "# layer.layer = 25 was the old band.\n" + CLEAN_SCRIPT})
code, output = run()
check("a comment quoting the old band is not an assignment", code == 0, output)

scene({"GDTest/LayerTest.gd": LAYER_ASSIGNMENT})
code, output = run()
check("a suite may still drive a layer index", code == 0, output)


# The palette rule: shared colour tokens come from UiPalette, not from a widget that declares one.
scene({"Scenes/HUD/Bar.gd": "const BG: Color = DebugMenuPopup.PANEL_BG\n"})
code, output = run()
check(
    "a view borrowing a colour off the debug palette fails with the palette fix",
    code == 1 and "UiPalette.PANEL_BG" in output and "FIX:" in output,
    output,
)

scene({"Scenes/HUD/Bar.gd": "const HOVER: Color = HotkeysTabView.KEYCAP_HOVER_BG\n"})
code, output = run()
check("a view borrowing a keycap colour off the bindings page fails", code == 1, output)

scene({"Scenes/HUD/Bar.gd": "const HINT: Color = HudTooltip.TITLE_COLOR\n"})
code, output = run()
check("a view borrowing an ink off the tooltip slab fails", code == 1, output)

scene({"Scenes/HUD/Bar.gd": "const BODY: Color = HudTooltip.BODY_COLOR\n"})
code, output = run()
check(
    "the tooltip body name is pointed at the readout token it aliases",
    code == 1 and "UiPalette.READOUT_COLOR" in output and "UiPalette.BODY_COLOR" not in output,
    output,
)

scene({"Scenes/HUD/Bar.gd": "const WIDTH: int = HotkeysTabView.KEYCAP_BORDER_WIDTH\n"})
code, output = run()
check("geometry borrowed from the bindings page is not a colour token", code == 0, output)

scene({"Scenes/HUD/Bar.gd": "const BG: Color = UiPalette.PANEL_BG\n"})
code, output = run()
check("reading the palette table directly passes", code == 0, output)

scene({"Scenes/HUD/HotkeysTabView.gd": "const KEYCAP_BG: Color = UiPalette.KEYCAP_BG\n"})
code, output = run()
check("the declaring widget may keep its own alias", code == 0, output)

scene({"Scenes/HUD/Bar.gd": "# DebugMenuPopup.PANEL_BG was the old import.\n" + CLEAN_SCRIPT})
code, output = run()
check("a comment naming the old token is not a borrow", code == 0, output)

scene({"GDTest/PaletteTest.gd": "var bg: Color = DebugMenuPopup.PANEL_BG\n"})
code, output = run()
check("a suite pinning the widget alias may still read it", code == 0, output)


# ------------------------------------------------------------- end to end, empty
clear()
code, output = run()
check(
    "a tree with no script fails instead of reporting a green zero",
    code == 1 and "never judged" in output,
    output,
)


# -------------------------------------------------------- the repository itself
clear()
shutil.rmtree(WORK, ignore_errors=True)
check(
    "this repository passes its own gate",
    arch_lint.lint(REPO_ROOT) == 0,
    "run `python Tools/arch_lint.py` for the detail",
)
palette_source = (REPO_ROOT / "Scenes/HUD/UiPalette.gd").read_text(encoding="utf-8")
suggested = {
    arch_lint.PALETTE_TOKEN_TARGETS.get(name, name) for name in arch_lint.PALETTE_TOKEN_NAMES
}
missing = sorted(name for name in suggested if f"const {name}:" not in palette_source)
check(
    "every token the palette fix names exists in UiPalette.gd",
    not missing,
    ", ".join(missing),
)


# -------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {non_blank(detail)}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)

