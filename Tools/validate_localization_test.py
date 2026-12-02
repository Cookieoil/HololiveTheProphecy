#!/usr/bin/env python3
"""End-to-end suite for Tools/validate_localization.py over a scratch repository.

    python Tools/validate_localization_test.py

Why this exists: this is the gate that stands between a translator's pull request and a
player, and every failure mode it guards is silent at runtime. A dropped ``[Value]``
leaves a number blank; a retyped ``%d`` raises inside ``%`` only on the code path that
formats it; an unclosed ``[color=`` paints the rest of a tooltip. The game keeps running
through all three. So the whole validator is run here against a throwaway repository,
one deliberate mistake at a time, and each mistake has to be the thing that fails the run.

Standard library only, like every other suite in Tools/.
"""

from __future__ import annotations

import contextlib
import io
import json
import pathlib
import re
import shutil
import tempfile

import extract_localization
import localization
import validate_localization

WORK = pathlib.Path(tempfile.mkdtemp(prefix="validate-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def run() -> tuple[int, str]:
    """Runs the real validator over the scratch tree, capturing what it printed."""
    buffer = io.StringIO()
    with contextlib.redirect_stdout(buffer):
        code = validate_localization.run(WORK)
    return code, buffer.getvalue()


def write(rel: str, text: str) -> None:
    path = WORK / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def write_json(rel: str, data: object) -> None:
    write(rel, json.dumps(data, indent="\t"))


def scene() -> None:
    """A throwaway repository: two locales, real data, catalogs already generated."""
    if WORK.is_dir():
        shutil.rmtree(WORK)
    write("Core/Localization/LanguageSettings.gd",
          'class_name LanguageSettings\nconst ALL_LOCALES: Array[String] = ["en", "ja"]\n')
    write_json("Data/json/allies.json", {"striker": {"display_name": "Striker"}})
    write_json("Data/json/enemies.json", {})
    write_json("Data/json/skills.json", {"striker_1": {
        "display_name": "Skill 1",
        "description": "Deal [Value] damage. %d cards left.",
        "merged_description": "Merged: draw 1 card.",
    }})
    write_json("Data/json/waves.json", {"waves": []})
    write_json("Data/Localization/ui_strings.json", {"strings": {"ui.options.title": "≡ SETTINGS"}})
    with contextlib.redirect_stdout(io.StringIO()):
        extract_localization.run(WORK, False)


def translate(locale: str, key: str, value: str) -> None:
    """Puts a translation into one catalog the way a translator's tool would."""
    path = WORK / f"Data/Localization/{locale}.po"
    text = path.read_text(encoding="utf-8")
    start = text.index(f'msgctxt "{key}"')
    value_at = text.index('msgstr "', start) + len('msgstr "')
    close = text.index('"', value_at)
    path.write_text(text[:value_at] + value + text[close:], encoding="utf-8")


def catalog_entries(locale: str) -> list[dict]:
    return localization.parse_po((WORK / f"Data/Localization/{locale}.po").read_text(encoding="utf-8"))


def write_catalog(locale: str, entries: list[dict]) -> None:
    """Rewrites a catalog from already-parsed entries, for the structural cases."""
    converted = [
        {"key": entry["msgctxt"], "source": entry["msgid"], "comments": [], "reference": "",
         "msgstr": entry["msgstr"], "flags": entry["flags"]}
        for entry in entries
    ]
    write(f"Data/Localization/{locale}.po", localization.render_po(locale, converted))


def mark_flag(locale: str, key: str, flag: str) -> None:
    """Inserts a ``#, <flag>`` line above an entry, the way a gettext tool would."""
    path = WORK / f"Data/Localization/{locale}.po"
    text = path.read_text(encoding="utf-8")
    path.write_text(text.replace(f'msgctxt "{key}"', f'#, {flag}\nmsgctxt "{key}"', 1), encoding="utf-8")


def mark_fuzzy(locale: str, key: str) -> None:
    """Inserts the ``#, fuzzy`` flag above an entry, the way a re-merge would."""
    mark_flag(locale, key, "fuzzy")


# ------------------------------------------------------------------- a clean tree
scene()
code, output = run()
check("a healthy catalog set passes", code == 0, output)
check("the report names each shipped locale", "en " in output and "ja " in output, output)


# ----------------------------------------------------------- a correct translation
scene()
translate("ja", "skill.striker_1.desc", "Deal [Value] damage. %d cards left.")
code, output = run()
check("a translation whose tokens are intact passes", code == 0, output)
check("the report counts the translation", re.search(r"ja\s+1/\d+ translated", output) is not None, output)


# ------------------------------------------------------------------ dropped tokens
scene()
translate("ja", "skill.striker_1.desc", "Deal damage. %d cards left.")
code, output = run()
check("a dropped [Value] fails the gate", code == 1, output)
check("the failure names the game token", "game token" in output, output)

scene()
translate("ja", "skill.striker_1.desc", "Deal [Value] damage. %s cards left.")
code, output = run()
check("a retyped %d fails the gate", code == 1 and "printf" in output, output)

scene()
translate("ja", "skill.striker_1.desc", "Deal [Value] damage. %d%+d cards left.")
code, output = run()
check("a lost %+d fails the gate", code == 1, output)


# ----------------------------------------------------------------- BBCode mistakes
scene()
translate("ja", "skill.striker_1.desc", "[b]Deal [Value] damage. %d cards left.")
code, output = run()
check("an unclosed BBCode tag fails the gate", code == 1 and "unclosed" in output, output)

scene()
translate("ja", "skill.striker_1.desc", "[bold]Deal [Value] damage. %d cards left.[/bold]")
code, output = run()
check("an unknown BBCode tag fails the gate", code == 1 and "unknown BBCode" in output, output)

scene()
translate("ja", "skill.striker_1.desc", "[b]Deal [Value] damage. %d cards left.[/b]")
check("a balanced BBCode translation passes", run()[0] == 0)


# ------------------------------------------------------------ a fuzzy entry is skipped
scene()
translate("ja", "skill.striker_1.desc", "Deal damage.")
mark_fuzzy("ja", "skill.striker_1.desc")
code, output = run()
check("a fuzzy entry is skipped, not failed", code == 0, output)
check("a fuzzy entry is reported as such", re.search(r"ja\s+\d+/\d+.*1 fuzzy", output) is not None, output)


# ------------------------------------------- a gettext flag is metadata, not a verdict
# Weblate and Crowdin attach `#, c-format` to exactly the strings that carry `%d`. Treating
# any flag as "no translation here" both hid a broken token from this gate and reported a
# finished locale as 0% translated.
scene()
translate("ja", "skill.striker_1.desc", "Deal damage. %d cards left.")
mark_flag("ja", "skill.striker_1.desc", "c-format")
code, output = run()
check("a c-format flag does not hide a dropped [Value]", code == 1 and "game token" in output, output)

scene()
translate("ja", "skill.striker_1.desc", "Deal [Value] damage. %d cards left.")
mark_flag("ja", "skill.striker_1.desc", "c-format")
code, output = run()
check("a c-format entry counts as translated",
      code == 0 and re.search(r"ja\s+1/\d+ translated", output) is not None, output)


# ------------------------------------------------------------------ structural drift
scene()
write("Data/Localization/kl.po", 'msgctxt "x"\nmsgid "x"\nmsgstr ""\n')
code, output = run()
check("a catalog for a locale the game does not offer fails",
      code == 1 and "kl.po" in output, output)

scene()
(WORK / "Data/Localization/ja.po").unlink()
code, output = run()
check("a missing locale catalog fails", code == 1 and "ja.po" in output, output)

scene()
write_catalog("ja", [e for e in catalog_entries("ja") if e["msgctxt"] != "ui.options.title"])
code, output = run()
check("a missing key fails the gate", code == 1 and "missing key" in output, output)

scene()
write_catalog("ja", catalog_entries("ja") + [
    {"msgctxt": "skill.ghost.name", "msgid": "Ghost", "msgstr": "", "flags": []}
])
code, output = run()
check("a key the source does not emit fails", code == 1 and "stale string" in output, output)

scene()
duplicated = catalog_entries("ja")
write_catalog("ja", duplicated + [dict(duplicated[0])])
code, output = run()
check("a duplicated entry fails", code == 1 and "duplicate" in output, output)

scene()
write_json("Data/json/skills.json", {"striker_1": {"display_name": "Renamed",
                                                   "description": "Deal [Value] damage. %d cards left."}})
code, output = run()
check("a stale messages.pot fails the gate", code == 1 and "stale" in output, output)


# -------------------------------------------------------------------- the record
def _raises(function) -> bool:
    """True when calling ``function`` exits via the ``ValueError`` a bad record raises."""
    try:
        function()
    except ValueError:
        return True
    except Exception:  # noqa: BLE001 - any other type is a failed check
        return False
    return False


scene()
(WORK / "Core/Localization/LanguageSettings.gd").write_text("class_name LanguageSettings\n", encoding="utf-8")
check("an unreadable locale record is an error rather than a silent pass",
      _raises(run), "expected a ValueError")


# -------------------------------------------------------- the repository itself
shutil.rmtree(WORK, ignore_errors=True)
repo_root = pathlib.Path(__file__).resolve().parent.parent
check("this repository passes its own localization gate",
      validate_localization.run(repo_root) == 0,
      "run `python Tools/validate_localization.py` for the detail")


# -------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, raw_detail in results:
    if not ok:
        detail = " | ".join(line.strip() for line in raw_detail.splitlines() if line.strip())
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
