#!/usr/bin/env python3
"""Regression suite for Tools/hydrate.py - pre-edit task context hydration.

    python Tools/hydrate_test.py

Pins:
  * `--feature` resolves rows from `.agents/feature-map.md`, pulls their owning scripts, triggered
    `.cline/rules/*.md` branch rules, relevant ADRs and affected suites in one packet,
  * multi-target invocation combines script paths and symbol names,
  * `--json` emits valid JSON with the same structured fields,
  * missing arguments exit 2, unknown targets exit 1 honestly.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import shutil
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("hydrate.py")
WORK = Path(tempfile.mkdtemp(prefix="hydrate-test-"))

spec = importlib.util.spec_from_file_location("hydrate", MODULE)
hydrate_mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(hydrate_mod)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def make_tree() -> Path:
    root = WORK / "repo"
    if root.exists():
        shutil.rmtree(root)
    files = {
        ".agents/feature-map.md": (
            "# Feature map\n\n"
            "| Area (player's words) | Player does | Playtest targets | Owning scripts | Existing proof |\n"
            "| --- | --- | --- | --- | --- |\n"
            "| Card hand | drags cards | `card:0` | `Scenes/Cards/CardUI.gd` | `GDTest/CardUIPlaytestTest.gd` |\n"
            "| Options window | switches tabs | `#SettingsButton` | `Scenes/HUD/*TabView.gd` | `GDTest/SettingsTest.gd` |\n"
        ),
        ".agents/adr/0001-pure-core-logic.md": "# ADR 1\n",
        ".agents/adr/0004-real-input-ui-verification.md": "# ADR 4\n",
        ".cline/rules/ui.md": "---\npaths:\n  - \"Scenes/**\"\n  - \"Shaders/**\"\n---\n# UI\n",
        ".cline/rules/data.md": "---\npaths:\n  - \"Data/json/**\"\n---\n# Data\n",
        "Core/Card.gd": "class_name Card\nfunc calc_value() -> int:\n\treturn 1\n",
        "Scenes/Cards/CardUI.gd": "extends Control\nfunc show_card(c: Card) -> void:\n\tc.calc_value()\n",
        "Scenes/HUD/SoundTabView.gd": "extends Control\nfunc set_volume() -> void:\n\tpass\n",
        "GDTest/CardTest.gd": "extends GdUnitTestSuite\nfunc test_card() -> void:\n\tvar c := Card.new()\n\tc.calc_value()\n",
        "GDTest/CardUIPlaytestTest.gd": "extends GdUnitTestSuite\nconst S = preload(\"res://Scenes/Cards/CardUI.gd\")\n",
        "GDTest/SettingsTest.gd": "extends GdUnitTestSuite\nconst T = preload(\"res://Scenes/HUD/SoundTabView.gd\")\n",
        "Docs/symbols.tsv": "# name\tkind\tlocation\ncalc_value\tfunc\tCore/Card.gd:2-3\n",
        "Docs/map/Core/Card.md": "# `Core/Card.gd` — class Card\n> Pure card model.\nUsed by: Scenes/Cards/CardUI.gd\nPublic API:\n- L2-3 `calc_value() -> int` — Returns card value.\n",
        "Docs/map/Scenes/Cards/CardUI.md": "# `Scenes/Cards/CardUI.md` — extends Control\n> Renders a card.\nPublic API:\n- L2-3 `show_card(c: Card) -> void` — Displays card.\n",
        "Docs/map/Scenes/HUD/SoundTabView.md": "# `Scenes/HUD/SoundTabView.gd` — extends Control\n> Sound settings tab.\nPublic API:\n- L2-3 `set_volume() -> void` — Sets bus volume.\n",
    }
    for rel, text in files.items():
        (root / rel).parent.mkdir(parents=True, exist_ok=True)
        (root / rel).write_text(text, encoding="utf-8")
    return root


def run_cli(root: Path, *args: str) -> tuple[int, str, str]:
    stdout, stderr = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
        code = hydrate_mod.main([*args, "--root", str(root)])
    return code, stdout.getvalue(), stderr.getvalue()


tree = make_tree()

code, out, err = run_cli(tree, "--feature", "card hand")
check("--feature resolves matching row, owning script, UI rule, ADR 0004 and suite",
      code == 0
      and "Card hand" in out
      and "Scenes/Cards/CardUI.gd" in out
      and ".cline/rules/ui.md" in out
      and "0004-real-input-ui-verification.md" in out
      and "CardUIPlaytestTest" in out
      and "gate 13" in out,
      out + err)

code, out, err = run_cli(tree, "Core/Card.gd", "calc_value")
check("combining script and symbol targets surfaces both and ADR 0001",
      code == 0
      and "Core/Card.gd" in out
      and "calc_value (func)" in out
      and "0001-pure-core-logic.md" in out
      and "CardTest" in out,
      out + err)

code, out, err = run_cli(tree, "--feature", "card hand", "--json")
payload = json.loads(out) if code == 0 else {}
check("--json produces structured JSON with rules, adrs and suites",
      code == 0
      and ".cline/rules/ui.md" in payload.get("rules", [])
      and "CardUIPlaytestTest" in payload.get("suites", []),
      out + err)

code, _, err = run_cli(tree)
check("invoking with no targets exits 2", code == 2 and "provide at least one" in err, err)

code, _, err = run_cli(tree, "NonExistentSymbolXYZ")
check("unknown target exits 1 honestly", code == 1 and "no feature, script or symbol" in err, err)

code, out, err = run_cli(tree, "--feature", "options window")
check("wildcard script globs in feature-map (`*TabView.gd`) expand to matching scripts",
      code == 0 and "Scenes/HUD/SoundTabView.gd" in out and "SettingsTest" in out, out + err)

# Every ADR in the real repo must be reachable: hinted by a path prefix, or exempted with a reason.
# Otherwise a merged branch adds `0008-*.md` that no hydration packet ever surfaces, and nothing says so.
repo_root = Path(__file__).resolve().parent.parent
adr_dir = repo_root / ".agents" / "adr"
if adr_dir.is_dir():
    hinted = {adr for _, adr in hydrate_mod.ADR_HINTS} | set(hydrate_mod.ADR_UNHINTED)
    orphans = sorted(
        f".agents/adr/{path.name}"
        for path in adr_dir.glob("*.md")
        if path.name.lower() != "readme.md" and f".agents/adr/{path.name}" not in hinted
    )
    check("every ADR is either hinted by a path prefix or exempted in ADR_UNHINTED",
          not orphans, ", ".join(orphans))
else:
    check("the ADR directory is present to check", False, str(adr_dir))

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
