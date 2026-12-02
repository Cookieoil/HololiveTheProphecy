#!/usr/bin/env python3
"""Validates every translation catalog against the English source it must match.

    python Tools/validate_localization.py

This is the gate that makes a machine-checked promise to the player: a translation can
never resolve a placeholder the source did not, and can never leave a BBCode tag open.
It runs in the CI ``validate`` job and in ``Tools/preflight.ps1``, so a translator's pull
request is checked before a human reads it.

What it refuses, and why each one is silent otherwise:

* **A dropped or retyped token.** ``%d`` turning into ``%s``, a lost ``%+d`` or a
  ``{icon:gloom}`` rewritten to ``{icon:glooms}`` raises inside ``%`` or draws a raw
  token - the game keeps running and shows the player garbage.
* **A dropped ``[Value]``.** The skill number is substituted by name; without it the
  tooltip reads "Deal damage" with no number at all.
* **Unbalanced or unknown BBCode.** ``[color=#fff]`` with no ``[/color]`` paints the
  rest of the tooltip; ``[bold]`` is not a tag Godot knows and draws literally.
* **A catalog that drifted from the source.** A key the game no longer emits, a missing
  key, or a ``.po`` whose ``msgid`` no longer matches ``messages.pot``.
* **A locale the game does not offer.** A ``de.po`` when ``de`` is not in
  ``LanguageSettings.ALL_LOCALES`` is never loaded and is therefore dead weight.

A translation may be incomplete: an empty or ``#, fuzzy`` ``msgstr`` is reported in the
completeness table and skipped, so partial work ships as English fallback rather than
failing the build.

Exit codes: 0 clean, 1 any violation.
"""

from __future__ import annotations

import argparse
import pathlib

import localization


def _load_pot(root: pathlib.Path) -> tuple[list[dict], list[str]]:
    """The committed template as entries, plus any drift from the live sources."""
    locales_dir = root / localization.DEFAULT_LOCALIZATION_DIR
    pot_path = locales_dir / localization.POT_NAME
    if not pot_path.is_file():
        return [], [f"{localization.POT_NAME} is missing; run Tools/extract_localization.py"]
    entries = localization.parse_po(pot_path.read_text(encoding="utf-8"))
    sources = localization.extract_sources(
        str(root / localization.DEFAULT_JSON_DIR),
        str(locales_dir / localization.UI_STRINGS_NAME),
        str(root),
    )
    if pot_path.read_text(encoding="utf-8") != localization.render_pot(sources):
        return entries, [
            (
                f"{localization.POT_NAME} is stale; run Tools/extract_localization.py "
                "(Data/json or ui_strings.json changed)"
            )
        ]
    return entries, []


def _check_translation(locale: str, key: str, source: str, entry: dict) -> list[str]:
    """Token and BBCode problems in one translated entry, empty unless it is translated.

    Only ``fuzzy`` skips the checks, because only ``fuzzy`` means the text is unconfirmed
    and therefore not shown. Every other flag is metadata a tool attached - ``c-format``
    sits on exactly the strings that contain ``%d`` - so treating any flag as "no
    translation here" both hid a broken token from the gate and reported a finished locale
    as 0% done.
    """
    target = entry.get("msgstr", "")
    if not target or "fuzzy" in entry.get("flags", []):
        return []
    problems = [f"{locale}: '{key}' {issue}" for issue in localization.check_invariants(source, target)]
    problems += [f"{locale}: '{key}' {issue}" for issue in localization.check_bbcode(target)]
    return problems


def _check_locale(path: pathlib.Path, locale: str, sources: dict[str, str]) -> tuple[list[str], dict]:
    """Every problem in one catalog, plus its completeness counts."""
    problems: list[str] = []
    entries = localization.parse_po(path.read_text(encoding="utf-8"))
    seen: set[tuple[str, str]] = set()
    for entry in entries:
        key = entry["msgctxt"] or entry["msgid"]
        if (key, entry["msgid"]) in seen:
            problems.append(f"{locale}: duplicate entry for '{key}'")
        seen.add((key, entry["msgid"]))
        if key not in sources:
            problems.append(f"{locale}: '{key}' is not in {localization.POT_NAME} (stale string)")
            continue
        if entry["msgid"] != sources[key]:
            problems.append(f"{locale}: '{key}' source changed but the catalog was not regenerated")
            continue
        problems += _check_translation(locale, key, sources[key], entry)
    present = {entry["msgctxt"] for entry in entries}
    problems += [f"{locale}: missing key '{key}'" for key in sources if key not in present]
    return problems, localization.completeness(entries)


def run(root: pathlib.Path) -> int:
    """Checks every catalog and prints a per-locale completeness table."""
    pot_entries, pot_problems = _load_pot(root)
    sources = {entry["msgctxt"]: entry["msgid"] for entry in pot_entries}
    locales_dir = root / localization.DEFAULT_LOCALIZATION_DIR
    locales = localization.read_locales(str(root / localization.LOCALE_SETTINGS_PATH))
    problems = list(pot_problems)
    problems += [f"{key}: {issue}" for key in sources for issue in localization.check_bbcode(sources[key])]
    expected = {f"{locale}.po" for locale in locales}
    for path in sorted(locales_dir.glob("*.po")):
        if path.name not in expected:
            problems.append(f"{path.name}: not a locale the game offers (see LanguageSettings.ALL_LOCALES)")
    for locale in locales:
        path = locales_dir / f"{locale}.po"
        if not path.is_file():
            problems.append(f"{locale}.po: missing catalog for a shipped locale")
            continue
        locale_problems, counts = _check_locale(path, locale, sources)
        problems += locale_problems
        print(
            f"  {locale:<6} {counts['translated']}/{counts['total']} translated, "
            f"{counts['fuzzy']} fuzzy, {counts['untranslated']} untranslated"
        )
    for problem in problems:
        print(f"FAIL {problem}")
    print(f"\n{len(locales)} locale(s), {len(sources)} string(s), {len(problems)} problem(s)")
    return 1 if problems else 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", default=".", help="repository root (default: current directory)")
    args = parser.parse_args(argv)
    return run(pathlib.Path(args.root).resolve())


if __name__ == "__main__":
    raise SystemExit(main())
