#!/usr/bin/env python3
"""Generates the translation template and merges it into every locale catalog.

    python Tools/extract_localization.py          # refresh messages.pot + the .po files
    python Tools/extract_localization.py --check   # fail if the committed files are stale

The English source is ``Data/json/*.json`` plus ``Data/Localization/ui_strings.json``.
Running this regenerates ``Data/Localization/messages.pot`` and folds any new or changed
string into ``Data/Localization/<locale>.po`` for every locale the game ships, keeping
whatever a translator already wrote. The sync workflow runs it on every data change, so
Weblate/Crowdin always pull the copy the merge actually shipped.

``--check`` is the CI guard: it re-renders in memory and compares against the committed
files, so a data edit that forgot to regenerate the catalogs fails the build instead of
leaving translators working from text the game no longer shows.

Exit codes: 0 up to date (or written), 1 stale under ``--check``.
"""

from __future__ import annotations

import argparse
import pathlib
import sys

import localization


def build(root: pathlib.Path) -> dict[str, str]:
    """Every generated file's text, keyed by path relative to ``root``.

    Returning the whole set rather than writing as it goes is what lets ``--check`` be
    the same code path as the write: a guard that computes the answer differently from
    the writer is a guard that can disagree with it.
    """
    json_dir = root / localization.DEFAULT_JSON_DIR
    locales_dir = root / localization.DEFAULT_LOCALIZATION_DIR
    sources = localization.extract_sources(
        str(json_dir), str(locales_dir / localization.UI_STRINGS_NAME), str(root)
    )
    generated = {str(locales_dir.relative_to(root) / localization.POT_NAME): localization.render_pot(sources)}
    for locale in localization.read_locales(str(root / localization.LOCALE_SETTINGS_PATH)):
        existing: list[dict] = []
        path = locales_dir / f"{locale}.po"
        if path.is_file():
            existing = localization.parse_po(path.read_text(encoding="utf-8"))
        merged = localization.merge_catalog(existing, sources)
        generated[str(path.relative_to(root))] = localization.render_po(locale, merged)
    return generated


def run(root: pathlib.Path, check: bool) -> int:
    """Writes the catalogs (or verifies them) and prints a one-line-per-file summary."""
    generated = build(root)
    stale: list[str] = []
    for relative, text in generated.items():
        path = root / relative
        current = path.read_text(encoding="utf-8") if path.is_file() else None
        if current == text:
            print(f"  ok      {relative}")
            continue
        if check:
            print(f"  STALE   {relative}")
            stale.append(relative)
            continue
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        print(f"  wrote   {relative}")
    if stale:
        print(
            "\nLocalization catalogs are out of date. Run `python Tools/extract_localization.py` "
            "and commit the result."
        )
        return 1
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", default=".", help="repository root (default: current directory)")
    parser.add_argument(
        "--check",
        action="store_true",
        help="exit 1 when the committed catalogs do not match the sources, writing nothing",
    )
    args = parser.parse_args(argv)
    return run(pathlib.Path(args.root).resolve(), args.check)


if __name__ == "__main__":
    raise SystemExit(main())
