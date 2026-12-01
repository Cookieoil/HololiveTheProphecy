#!/usr/bin/env python3
"""End-to-end suite for Tools/extract_localization.py over a scratch repository.

    python Tools/extract_localization_test.py

Why this exists: the extractor is what a translator's pull request is built on, and its
two failure modes are both silent. A merge that overwrites instead of keeps destroys work
that has already been done, and a ``--check`` that cannot see a stale catalog lets the
game and the translation files drift apart until a player sees English in a translated
locale. So the whole tool is run here against a throwaway repository it writes itself:
write, verify, change a source, verify the change is *caught*, then verify the translator's
answer survived.

Standard library only, like every other suite in Tools/.
"""

from __future__ import annotations

import contextlib
import io
import json
import pathlib
import shutil
import tempfile

import extract_localization

WORK = pathlib.Path(tempfile.mkdtemp(prefix="extract-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def write(rel: str, text: str) -> None:
    path = WORK / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def write_json(rel: str, data: object) -> None:
    write(rel, json.dumps(data, indent="\t"))


def run(check_only: bool) -> int:
    """Runs the real tool over the scratch tree, swallowing its report."""
    with contextlib.redirect_stdout(io.StringIO()):
        return extract_localization.run(WORK, check_only)


def scene() -> None:
    """Lays out one whole scratch repository: data, the UI table and the locale record."""
    if WORK.is_dir():
        shutil.rmtree(WORK)
    write("Core/Localization/LanguageSettings.gd", "class_name LanguageSettings\n")
    write_json("Data/json/allies.json", {"striker": {"display_name": "Striker"}})
    write_json("Data/json/enemies.json", {"normal_enemy": {"display_name": "Normal Enemy"}})
    write_json("Data/json/skills.json", {"striker_1": {
        "display_name": "Skill 1 (odd)",
        "description": "Deal [Value] damage.",
        "merged_description": "Merged: draw 1 card.",
    }})
    write_json("Data/json/waves.json", {"waves": [
        {"wave_index": 0, "enemies": [{"unit_id": "normal_enemy"}]},
        {"wave_index": 1, "enemies": [
            {"unit_id": "normal_enemy", "display_name_override": "Sample Boss"}
        ]},
    ]})
    write_json("Data/Localization/ui_strings.json", {"strings": {"ui.options.title": "≡ SETTINGS"}})


def set_locales(locales: list[str]) -> None:
    """Rewrites the record's ALL_LOCALES array, the same shape the real file uses."""
    listing = ", ".join(f'"{locale}"' for locale in locales)
    write("Core/Localization/LanguageSettings.gd",
          f"class_name LanguageSettings\nconst ALL_LOCALES: Array[String] = [{listing}]\n")


# ------------------------------------------------------------------- a fresh write
scene()
set_locales(["en", "ja"])
check("a first run writes cleanly", run(False) == 0)
for name in ("messages.pot", "en.po", "ja.po"):
    check(f"a first run writes {name}", (WORK / "Data/Localization" / name).is_file())
check("a second run reports up to date", run(True) == 0)

pot = (WORK / "Data/Localization/messages.pot").read_text(encoding="utf-8")
check("the template carries the skill description", "Deal [Value] damage." in pot)
check("the template carries the wave override", "Sample Boss" in pot)
check("the template carries the UI label", "ui.options.title" in pot)
check("the template notes the [Value] token", "Keep these tokens unchanged: [Value]" in pot)


# ------------------------------------------------- a translator's answer survives
ja_path = WORK / "Data/Localization/ja.po"
translated = ja_path.read_text(encoding="utf-8").replace(
    'msgctxt "skill.striker_1.desc"\nmsgid "Deal [Value] damage."\nmsgstr ""',
    'msgctxt "skill.striker_1.desc"\nmsgid "Deal [Value] damage."\nmsgstr "[Value] damage."',
)
ja_path.write_text(translated, encoding="utf-8")
check("an edited catalog still validates as up to date", run(True) == 0)
run(False)
check("a regeneration keeps the translator's answer",
      "msgstr \"[Value] damage.\"" in ja_path.read_text(encoding="utf-8"))


# ------------------------------------------------------- a data change is caught
write_json("Data/json/skills.json", {"striker_1": {
    "display_name": "Skill 1 (odd)",
    "description": "Deal [Value+1] damage.",
    "merged_description": "Merged: draw 1 card.",
}})
check("--check fails once a source changed", run(True) == 1)
run(False)
regenerated = ja_path.read_text(encoding="utf-8")
check("the regenerated entry carries the new source", "Deal [Value+1] damage." in regenerated)
check("the stale translation is kept but marked fuzzy", "#, fuzzy" in regenerated)
check("the new source is what the catalog now shows",
      'msgid "Deal [Value+1] damage."' in regenerated)


# ------------------------------------------------------ a new locale is generated
set_locales(["en", "ja", "de"])
check("--check fails when a locale has no catalog yet", run(True) == 1)
run(False)
check("the new locale gets a catalog", (WORK / "Data/Localization/de.po").is_file())
check("the new catalog is empty but complete",
      (WORK / "Data/Localization/de.po").read_text(encoding="utf-8").count('msgstr ""') > 1)


# ------------------------------------------------------------------ a dropped key
write_json("Data/json/skills.json", {"striker_1": {"display_name": "Skill 1 (odd)"}})
run(False)
check("a removed source drops its entry",
      "skill.striker_1.desc" not in ja_path.read_text(encoding="utf-8"))


# -------------------------------------------------------------------- summary
shutil.rmtree(WORK, ignore_errors=True)
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        detail = " | ".join(line.strip() for line in detail.splitlines() if line.strip())
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
