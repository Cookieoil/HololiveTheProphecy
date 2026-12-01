#!/usr/bin/env python3
"""Regression suite for Tools/localization.py - the extraction, ``.po`` IO and checks.

    python Tools/localization_test.py

Why this exists: the catalog generator is the one thing standing between a translator in
a browser and a wrong string in the shipped game, and every failure it can have is quiet.
A ``.po`` reader that drops an escape sequence corrupts a translation on the next merge;
a merge that overwrites rather than keeps destroys a translator's work; a token check
that compares the wrong thing passes a tooltip that crashes the moment it formats. None
of those raise. So the tricky cases are pinned here, then run end to end against the
repository itself.

Standard library only, like every other suite in Tools/.
"""

from __future__ import annotations

import pathlib

import localization

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def non_blank(text: str) -> str:
    return " | ".join(line.strip() for line in text.splitlines() if line.strip())


# ------------------------------------------------------------------- tokenising
check("a bare game token is found", localization.tokens_of("Deal [Value] damage.") == ["[Value]"])
check("bracket arithmetic stays one token",
      localization.tokens_of("Deal [Value + 2] damage.") == ["[Value + 2]"])
check("a chained bracket expression stays one token",
      localization.tokens_of("[Value / 2 + 2] Shield") == ["[Value / 2 + 2]"])
check("printf specifiers are found",
      localization.tokens_of("%s • %d (%d%+d) Value") == ["%s", "%d", "%d", "%+d"])
check("a literal percent is one token", localization.tokens_of("100%% done") == ["%%"])
check("icon tokens keep their type and id",
      localization.tokens_of("{icon:gloom}") == ["{icon:gloom}"])
check("icon_only is not confused with icon",
      localization.tokens_of("{icon_only:gloom}") == ["{icon_only:gloom}"])
check("a non-token is not a token", not localization.tokens_of("just words"))


# --------------------------------------------------------------------- escaping
for sample in ["plain", 'a "quote"', "two\nlines", "tab\there", "back\\slash", "mix\\\"\n\t"]:
    check(f"escape round-trips {sample!r}",
          localization._unescape(localization._escape(sample)) == sample, sample)
check("a newline is written as an escape, not a real break",
      "\n" not in localization._escape("a\nb"))

wrapped = localization._wrap("a" * 100)
check("a long string is split", len(wrapped) > 1)
check("wrapping never cuts an escape",
      "".join(wrapped) == "a" * 100, str(len(wrapped)))
check("a wrapped escape sequence rejoins",
      "".join(localization._wrap("x\\n" + "y" * 80)) == "x\\n" + "y" * 80)


# ------------------------------------------------------------------- .po writing
entries = [
    {"key": "skill.striker_1.desc", "source": "Deal [Value] damage.", "comments": ["Skill striker_1."],
     "reference": "Data/json/skills.json", "msgstr": "Deal [Value] damage!", "flags": []},
]
text = localization.render_po("ja", entries)
check("a rendered catalog carries its locale", '"Language: ja\\n"' in text)
check("a CJK locale gets one plural form", localization.PLURAL_ONE in text)
check("a Latin locale gets two plural forms", localization.PLURAL_TWO in localization.render_po("de", entries))
check("a rendered entry keeps its comment", "#. Skill striker_1." in text)
check("a rendered entry keeps its reference", "#: Data/json/skills.json" in text)

parsed = localization.parse_po(text)
check("one entry round-trips", len(parsed) == 1, str(parsed))
check("the key survives the round trip", parsed[0]["msgctxt"] == "skill.striker_1.desc")
check("the source survives the round trip", parsed[0]["msgid"] == "Deal [Value] damage.")
check("the translation survives the round trip", parsed[0]["msgstr"] == "Deal [Value] damage!")
check("the header is not an entry",
      all(entry["msgctxt"] for entry in parsed), str(parsed))


# --------------------------------------------------------------- .po edge cases
multiline = (
    'msgctxt "k"\nmsgid ""\n"line one\\n"\n"line two"\nmsgstr ""\n"translated\\n"\n"too"\n'
)
multi = localization.parse_po(multiline)[0]
check("adjacent chunks join into one value", multi["msgid"] == "line one\nline two", repr(multi["msgid"]))
check("a multi-line translation joins too", multi["msgstr"] == "translated\ntoo", repr(multi["msgstr"]))
check("fuzzy is read off the entry",
      "fuzzy" in localization.parse_po('#, fuzzy\nmsgctxt "k"\nmsgid "a"\nmsgstr "b"\n')[0]["flags"])

long_source = "word " * 40
long_text = localization.render_po("fr", [
    {"key": "k", "source": long_source.strip(), "comments": [], "reference": "x", "msgstr": "", "flags": []}
])
check("a long source splits but reads back whole",
      localization.parse_po(long_text)[0]["msgid"] == long_source.strip())


# ------------------------------------------------------------------- merging
sources = [
    {"key": "a", "source": "Alpha", "comment": "note a", "reference": "f.json"},
    {"key": "b", "source": "Beta", "comment": "note b", "reference": "f.json"},
]
existing = [
    {"msgctxt": "a", "msgid": "Alpha", "msgstr": "Aaa", "flags": []},
    {"msgctxt": "b", "msgid": "Beta", "msgstr": "Bbb", "flags": []},
    {"msgctxt": "gone", "msgid": "Gone", "msgstr": "Ggg", "flags": []},
]
merged = localization.merge_catalog(existing, sources)
by_key = {entry["key"]: entry for entry in merged}
check("a merge drops a removed key", "gone" not in by_key)
check("a merge keeps a translation whose source is unchanged", by_key["a"]["msgstr"] == "Aaa")
check("an unchanged entry is not fuzzy", by_key["a"]["flags"] == [])

changed = localization.merge_catalog(existing, [
    {"key": "a", "source": "Alpha v2", "comment": "note a", "reference": "f.json"},
])
check("a changed source keeps the old translation", changed[0]["msgstr"] == "Aaa")
check("a changed source marks the entry fuzzy", changed[0]["flags"] == ["fuzzy"])
check("a changed source takes the new text", changed[0]["source"] == "Alpha v2")

added = localization.merge_catalog([], sources)
check("a merge adds every source key", len(added) == 2)
check("an added key starts untranslated", added[0]["msgstr"] == "")


# ---------------------------------------------------------------- token checks
check("identical text has no token problem", not localization.check_invariants("Hi %d", "Hi %d"))
check("a dropped [Value] is reported",
      bool(localization.check_invariants("Deal [Value] damage.", "Deal damage.")))
check("a retyped %d is reported",
      bool(localization.check_invariants("%d damage", "%s damage")))
check("a lost %+d is reported",
      bool(localization.check_invariants("%d%+d", "%d")))
check("a reordered %d/%s pair is reported",
      bool(localization.check_invariants("%d then %s", "%s then %d")))
check("a renamed icon id is reported",
      bool(localization.check_invariants("{icon:gloom}", "{icon:glooms}")))
check("a translated sentence around intact tokens passes",
      not localization.check_invariants("Deal [Value] damage to an enemy.",
                                        "Infilge [Value] dégâts à un ennemi."))


# ----------------------------------------------------------------- BBCode checks
check("balanced BBCode passes", not localization.check_bbcode("[b]bold[/b]"))
check("a coloured run passes", not localization.check_bbcode("[color=#FDE68A]gold[/color]"))
check("nested tags pass", not localization.check_bbcode("[b][color=#fff]x[/color][/b]"))
check("an unclosed tag is reported", bool(localization.check_bbcode("[b]bold")))
check("a mismatched close is reported", bool(localization.check_bbcode("[b]x[/i]")))
check("a close with no opener is reported", bool(localization.check_bbcode("x[/b]")))
check("an unknown tag is reported", bool(localization.check_bbcode("[bold]x[/bold]")))
check("plain text has no problem", not localization.check_bbcode("just words"))


# ------------------------------------------------------------------ the record
locales = localization.read_locales(str(REPO_ROOT / localization.LOCALE_SETTINGS_PATH))
check("the shipped locale list is read from the record",
      locales == ["en", "zh_CN", "ru", "es", "pt", "de", "fr", "ja", "ko", "vi"], str(locales))

counts = localization.completeness([
    {"msgstr": "x", "flags": []},
    {"msgstr": "y", "flags": ["fuzzy"]},
    {"msgstr": "", "flags": []},
])
check("completeness counts translated",
      counts == {"total": 3, "translated": 1, "fuzzy": 1, "untranslated": 1}, str(counts))


# ---------------------------------------------------- the repository's own source
repo_sources = localization.extract_sources(
    str(REPO_ROOT / localization.DEFAULT_JSON_DIR),
    str(REPO_ROOT / localization.DEFAULT_LOCALIZATION_DIR / localization.UI_STRINGS_NAME),
    str(REPO_ROOT),
)
repo_keys = {entry["key"] for entry in repo_sources}
for expected in ("skill.striker_1.desc", "skill.striker_1.merged_desc", "unit.striker.name",
                 "wave.1.enemy.0.name", "ui.options.tab.general"):
    check(f"the repository source has {expected}", expected in repo_keys)
check("every reference is repository-relative",
      all(not entry["reference"].startswith(("/", "C:")) for entry in repo_sources),
      str([e["reference"] for e in repo_sources if e["reference"].startswith(("/", "C:"))][:3]))
check("keys are sorted, so a regeneration is byte-stable",
      [entry["key"] for entry in repo_sources] == sorted(repo_keys))
check("a non-empty source carries a translator comment",
      all(entry["comment"] for entry in repo_sources))


# -------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {non_blank(detail)}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
