#!/usr/bin/env python3
"""Pure library behind the localization tooling: extraction, ``.po`` IO and checks.

The game ships its copy in two places. Game data lives in ``Data/json/`` next to the
numbers it describes, and the interface's own labels live in ``Data/Localization/
ui_strings.json`` until each scene is wired to ``tr()``. Both are English source text;
the translators who turn them into the ten shipped locales never touch this repository,
so the artifacts they edit (``Data/Localization/<locale>.po``) have to be generated,
merged and checked by a machine.

Three things here are load-bearing:

* **The source cannot drift.** ``extract_sources`` reads the JSON the game actually
  loads, so a renamed skill or a reworded description shows up as a changed catalog
  instead of a stale one nobody notices.
* **A merge never loses a translation.** ``merge_catalog`` keeps every ``msgstr`` and
  marks an entry ``fuzzy`` only when its English source changed, which is exactly the
  one case where a human has to look again.
* **A translation cannot crash the game.** Every placeholder the runtime resolves -
  ``[Value]``, ``%d``/``%s``/``%+d``, ``{icon:...}`` - and every BBCode tag is compared
  against the source, so a dropped format specifier fails the build instead of raising
  inside ``%`` or drawing a raw ``[color=`` to the player.

Standard library only, like every other tool in ``Tools/``: these run inside the same
pre-flight a contributor runs on a laptop and inside the CI ``validate`` job, and a
verification tool nobody can run is worse than no tool at all.
"""

from __future__ import annotations

import json
import pathlib
import re

DEFAULT_JSON_DIR = "Data/json"
DEFAULT_LOCALIZATION_DIR = "Data/Localization"
POT_NAME = "messages.pot"
UI_STRINGS_NAME = "ui_strings.json"
LOCALE_SETTINGS_PATH = "Core/Localization/LanguageSettings.gd"

## A game token the copy uses to stand in for a resolved number. The bracketed
## arithmetic forms (``[Value]``, ``[Value + 2]``, ``[Value / 2 + 2]``) all start with a
## capitalised word, which is what keeps them from colliding with a lowercase BBCode tag.
GAME_TOKEN = re.compile(r"\[([A-Z][^\[\]]*)\]")
## A printf conversion the runtime resolves with ``"%d" % [...]``. The conversion
## letter (and any ``%`` escape) is the part that matters; the flags/width only decide
## padding. ``%%`` is matched so a literal percent is not read as a conversion.
PRINTF_TOKEN = re.compile(r"%(?:[-+ #0]*\d*(?:\.\d+)?[diouxXeEfFgGscb%])")
## An inline tooltip icon token consumed by ``TooltipIconCatalog``. The type and the id
## are both significant: ``{icon:gloom}`` and ``{icon_only:gloom}`` render differently.
ICON_TOKEN = re.compile(r"\{(icon_only|icon|kw):([^{}]+)\}")
## Any opening or closing BBCode tag. Mirrors ``TooltipIconCatalog.BBC_TAG_NAMES`` so a
## tag the renderer would draw literally is caught here first.
BBCODE_TAG = re.compile(r"\[(/?)([a-z_]+)(?:=[^\]]*)?\]")
ALLOWED_BBCODE = frozenset({
    "b", "i", "u", "s", "color", "font_size", "img", "center", "left", "right",
    "bgcolor", "fgcolor", "outline_size", "outline_color", "font", "url", "code",
    "p", "indent", "ul", "ol", "table", "cell", "dropcap", "lang",
})
## Per-locale gettext header plural rule. The four languages with a single plural form
## are named; everything else falls back to the Germanic two-form default.
SINGLE_PLURAL_LOCALES = frozenset({"ja", "ko", "zh_CN", "vi"})
PLURAL_TWO = "nplurals=2; plural=(n != 1);"
PLURAL_ONE = "nplurals=1; plural=0;"


def _escape(text: str) -> str:
    """Escapes a string the way a ``.po`` file stores it, on one logical line."""
    return (
        text.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\n", "\\n")
        .replace("\t", "\\t")
        .replace("\r", "\\r")
    )


def _unescape(text: str) -> str:
    """Reverses ``_escape`` for the subset of escapes ``.po`` files use."""
    out: list[str] = []
    index = 0
    length = len(text)
    while index < length:
        char = text[index]
        if char != "\\" or index + 1 >= length:
            out.append(char)
            index += 1
            continue
        nxt = text[index + 1]
        out.append({"n": "\n", "t": "\t", "r": "\r", '"': '"', "\\": "\\"}.get(nxt, nxt))
        index += 2
    return "".join(out)


def _wrap(escaped: str, limit: int = 76) -> list[str]:
    """Splits an escaped string into ``.po`` chunks without ever cutting an escape.

    Adjacent quoted chunks concatenate, so ``"ab" "cd"`` reads back as ``abcd``. A
    chunk boundary dropped in the middle of ``\\n`` or ``\\"`` would change the value,
    so an escape is copied as a unit and a newline forces a break.
    """
    if len(escaped) <= limit:
        return [escaped]
    chunks: list[str] = []
    current = ""
    index = 0
    length = len(escaped)
    while index < length:
        if escaped[index] == "\\" and index + 1 < length:
            piece = escaped[index:index + 2]
            index += 2
        else:
            piece = escaped[index]
            index += 1
        if piece == "\\n":
            chunks.append(current + piece)
            current = ""
            continue
        current += piece
        if len(current) >= limit:
            chunks.append(current)
            current = ""
    chunks.append(current)
    return chunks


def _format_field(name: str, value: str) -> str:
    """Renders one ``msgid``/``msgstr``/``msgctxt`` line, multi-line when it must be."""
    chunks = _wrap(_escape(value))
    if len(chunks) == 1:
        return f'{name} "{chunks[0]}"'
    return "\n".join([f'{name} ""'] + [f'"{chunk}"' for chunk in chunks])


def read_locales(path: str = LOCALE_SETTINGS_PATH) -> list[str]:
    """The locale ids the settings record ships, read out of the GDScript that owns them.

    Reading ``LanguageSettings.ALL_LOCALES`` here rather than re-listing it keeps the
    selector, the catalogs and the validator from drifting apart: adding a locale to the
    game is one edit, not three.
    """
    text = pathlib.Path(path).read_text(encoding="utf-8")
    match = re.search(r"ALL_LOCALES:\s*Array\[String\]\s*=\s*\[(.*?)\]", text, re.S)
    if match is None:
        raise ValueError(f"ALL_LOCALES not found in {path}")
    return re.findall(r'"([^"]+)"', match.group(1))


def _to_int(value: object, fallback: int) -> int:
    """JSON numbers arrive as ``int`` or ``float``; both coerce to a stable key."""
    if isinstance(value, bool):
        return fallback
    if isinstance(value, (int, float)):
        return int(value)
    return fallback


def tokens_of(text: str) -> list[str]:
    """Every runtime-resolved token in ``text``, as ``[Value]``/``%d``/``{icon:id}``.

    One function because the extraction comment, the merge and the validator all have to
    agree on what a token is; three copies of the pattern would eventually disagree, and
    that disagreement would be a player seeing a raw ``%s``.
    """
    found: list[str] = []
    found += [f"[{name}]" for name in GAME_TOKEN.findall(text)]
    found += PRINTF_TOKEN.findall(text)
    found += [f"{{{kind}:{ident}}}" for kind, ident in ICON_TOKEN.findall(text)]
    return found


def extract_sources(
    json_dir: str = DEFAULT_JSON_DIR, ui_strings_path: str = "", root: str = ""
) -> list[dict]:
    """The English source catalog: one entry per translatable key, sorted by key.

    Each entry is ``{"key", "source", "comment", "reference"}``. ``comment`` is the
    ``#.`` note a translator reads in Weblate/Crowdin (where the string sits and which
    tokens it must keep); ``reference`` is the ``#:`` file it came from, written relative
    to ``root`` so a regenerated catalog is identical on every machine.
    """
    base = pathlib.Path(root) if root else pathlib.Path.cwd()
    data = pathlib.Path(json_dir)
    entries: list[dict] = []
    for name in ("allies.json", "enemies.json"):
        for unit_id, unit in _sorted_items(_read_object(data / name)):
            _add(entries, f"unit.{unit_id}.name", unit.get("display_name"),
                 f"Unit '{unit_id}' display name.", _rel(data / name, base))
    skills = data / "skills.json"
    for skill_id, skill in _sorted_items(_read_object(skills)):
        _add(entries, f"skill.{skill_id}.name", skill.get("display_name"),
             f"Skill '{skill_id}' name shown on the card and tooltip.", _rel(skills, base))
        _add(entries, f"skill.{skill_id}.desc", skill.get("description"),
             f"Skill '{skill_id}' description.", _rel(skills, base))
        _add(entries, f"skill.{skill_id}.merged_desc", skill.get("merged_description"),
             f"Skill '{skill_id}' description shown once the card is merged.", _rel(skills, base))
    waves = data / "waves.json"
    entries += _wave_entries(_read_object(waves), _rel(waves, base))
    entries += _ui_entries(ui_strings_path, base)
    return sorted(entries, key=lambda entry: entry["key"])


def _rel(path: pathlib.Path, base: pathlib.Path) -> str:
    """``path`` relative to ``base`` when it is inside it, else the path as written."""
    try:
        return path.resolve().relative_to(base.resolve()).as_posix()
    except ValueError:
        return path.as_posix()


def _wave_entries(waves: dict, reference: str) -> list[dict]:
    """One entry per ``display_name_override``, keyed by wave and enemy position."""
    entries: list[dict] = []
    raw_waves = waves.get("waves")
    if not isinstance(raw_waves, list):
        return entries
    for wave in raw_waves:
        if not isinstance(wave, dict):
            continue
        index = _to_int(wave.get("wave_index"), -1)
        enemies = wave.get("enemies")
        if index < 0 or not isinstance(enemies, list):
            continue
        for position, enemy in enumerate(enemies):
            if not isinstance(enemy, dict):
                continue
            _add(entries, f"wave.{index}.enemy.{position}.name",
                 enemy.get("display_name_override"),
                 f"Wave {index}, enemy {position} name override.", reference)
    return entries


def _ui_entries(ui_strings_path: str, base: pathlib.Path) -> list[dict]:
    """Interface labels from ``ui_strings.json``, keyed exactly as written there."""
    path = pathlib.Path(ui_strings_path) if ui_strings_path else base / DEFAULT_LOCALIZATION_DIR / UI_STRINGS_NAME
    strings = _read_object(path).get("strings", {})
    entries: list[dict] = []
    for key, source in _sorted_items(strings):
        _add(entries, key, source, "Interface label.", _rel(path, base))
    return entries


def _add(entries: list[dict], key: str, source: object, comment: str, reference: str) -> None:
    """Appends one entry when the source is a non-empty string, noting any tokens."""
    if not isinstance(source, str) or source.strip() == "":
        return
    tokens = tokens_of(source)
    note = comment
    if tokens:
        note = f"{comment} Keep these tokens unchanged: {' '.join(sorted(set(tokens)))}"
    entries.append({"key": key, "source": source, "comment": note, "reference": reference})


def _read_object(path: pathlib.Path) -> dict:
    """Reads a JSON file whose root is an object, or ``{}`` when it is missing."""
    if not path.is_file():
        return {}
    parsed = json.loads(path.read_text(encoding="utf-8"))
    return parsed if isinstance(parsed, dict) else {}


def _sorted_items(mapping: object) -> list[tuple[str, object]]:
    """A JSON object's items in key order, so a regenerated catalog is byte-stable."""
    if not isinstance(mapping, dict):
        return []
    return sorted(mapping.items(), key=lambda item: str(item[0]))


def render_pot(entries: list[dict]) -> str:
    """The translation template: an empty ``msgstr`` per key, with translator notes."""
    lines = [
        "# Hololive: The Prophecy translation template.",
        "# Generated by Tools/extract_localization.py - do not edit by hand.",
        "# Translators: keep [Value], %d/%s and {icon:...} tokens exactly as written.",
        'msgid ""',
        'msgstr ""',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"MIME-Version: 1.0\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
    ]
    for entry in entries:
        lines.append("")
        lines.append(f"#. {entry['comment']}")
        lines.append(f"#: {entry['reference']}")
        lines.append(_format_field("msgctxt", entry["key"]))
        lines.append(_format_field("msgid", entry["source"]))
        lines.append('msgstr ""')
    return "\n".join(lines) + "\n"


def parse_po(text: str) -> list[dict]:
    """Reads a ``.po`` file into entries, comments and flags intact.

    ``msgid``/``msgstr``/``msgctxt`` may be written as several adjacent quoted chunks,
    which this joins back together (``"ab" "cd"`` -> ``abcd``). An entry ends at the next
    comment or keyword, so a ``#, fuzzy`` line written above an entry belongs to *that*
    entry rather than to the one before it - the mistake a naive reader makes, and the
    reason a stale translation would otherwise be shipped as if it were current.
    """
    entries: list[dict] = []
    current: dict | None = None
    field: str | None = None
    pending: list[str] = []
    after_msgstr = False
    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("#"):
            if current is not None:
                _flush(entries, current)
                current = None
            flags = line[2:] if line.startswith("#,") else ""
            pending += [flag.strip() for flag in flags.split(",") if flag.strip()]
            field = None
            after_msgstr = False
            continue
        match = re.match(r"(msgid|msgstr|msgctxt)\s+(.*)$", line)
        if match is None:
            if line.startswith('"') and current is not None and field is not None:
                current[field] += _unescape(line.strip('"'))
            continue
        name, rest = match.group(1), match.group(2)
        if current is not None and (name == "msgctxt" or (name == "msgid" and after_msgstr)):
            _flush(entries, current)
            current = None
        if current is None:
            current = {"msgid": "", "msgstr": "", "msgctxt": "", "flags": list(pending)}
            pending.clear()
        current[name] = _unescape(re.sub(r'^"|"$', "", rest))
        field = name
        after_msgstr = name == "msgstr"
    _flush(entries, current)
    return entries


def _flush(entries: list[dict], current: dict | None) -> None:
    """Appends a finished entry, skipping the header (an empty ``msgid`` and ``msgctxt``)."""
    if current is None:
        return
    if current["msgid"] == "" and current["msgctxt"] == "":
        return
    entries.append(current)


def render_po(locale: str, entries: list[dict]) -> str:
    """Writes a locale catalog: header, then one block per entry, in the given key order."""
    plural = PLURAL_ONE if locale in SINGLE_PLURAL_LOCALES else PLURAL_TWO
    lines = [
        "# Hololive: The Prophecy localization catalog.",
        "# Generated by Tools/extract_localization.py - translators edit this via Weblate/Crowdin.",
        "# Translators: keep [Value], %d/%s and {icon:...} tokens exactly as written.",
        'msgid ""',
        'msgstr ""',
        f'"Language: {locale}\\n"',
        f'"Plural-Forms: {plural}\\n"',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"MIME-Version: 1.0\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
    ]
    for entry in entries:
        lines.append("")
        for comment in entry.get("comments", []):
            lines.append(f"#. {comment}")
        if entry.get("reference"):
            lines.append(f"#: {entry['reference']}")
        if entry.get("flags"):
            lines.append("#, " + ", ".join(entry["flags"]))
        lines.append(_format_field("msgctxt", entry["key"]))
        lines.append(_format_field("msgid", entry["source"]))
        lines.append(_format_field("msgstr", entry.get("msgstr", "")))
    return "\n".join(lines) + "\n"


def merge_catalog(existing: list[dict], sources: list[dict]) -> list[dict]:
    """Merges the current source list into a locale catalog without dropping a translation.

    A key whose English source is unchanged keeps its ``msgstr`` verbatim. A key whose
    source changed keeps the old ``msgstr`` but gains ``, fuzzy`` and the new source, so
    the translator sees exactly what moved and the runtime ignores the stale text.
    """
    by_key = {entry["msgctxt"]: entry for entry in existing}
    merged: list[dict] = []
    for source in sources:
        previous = by_key.get(source["key"])
        msgstr = ""
        flags: list[str] = []
        if previous is not None:
            msgstr = previous.get("msgstr", "")
            if previous.get("msgid", "") != source["source"] and msgstr:
                flags = ["fuzzy"]
        merged.append({
            "key": source["key"],
            "source": source["source"],
            "comments": [source["comment"]],
            "reference": source["reference"],
            "msgstr": msgstr,
            "flags": flags,
        })
    return merged


def check_invariants(source: str, target: str) -> list[str]:
    """Every token the source resolves that the translation changed or dropped.

    Returns human-readable problems; empty means the translation is safe to format.
    The runtime resolves the tokens in order, so a reordered ``%d``/``%s`` pair is a
    real failure and not a cosmetic one.
    """
    problems: list[str] = []
    for label, pattern in (("game token", GAME_TOKEN), ("printf specifier", PRINTF_TOKEN)):
        expected = pattern.findall(source)
        found = pattern.findall(target)
        if expected != found:
            problems.append(f"{label} mismatch: source {expected} vs translation {found}")
    expected_icons = ICON_TOKEN.findall(source)
    found_icons = ICON_TOKEN.findall(target)
    if expected_icons != found_icons:
        problems.append(f"icon token mismatch: source {expected_icons} vs translation {found_icons}")
    return problems


def check_bbcode(text: str) -> list[str]:
    """Reports unknown tags and unbalanced or improperly nested pairs in ``text``.

    A dropped ``[/color]`` draws the rest of the tooltip in that colour; a stray ``[b``
    draws literally. Neither raises, so this is the only place either is caught.
    """
    problems: list[str] = []
    stack: list[str] = []
    for closing, name in BBCODE_TAG.findall(text):
        if name not in ALLOWED_BBCODE:
            problems.append(f"unknown BBCode tag [{name}]")
            continue
        if not closing:
            stack.append(name)
            continue
        if not stack:
            problems.append(f"closing [/{name}] with no opener")
        elif stack[-1] != name:
            problems.append(f"[/{name}] closes [{stack[-1]}] instead")
        else:
            stack.pop()
    problems += [f"unclosed [{name}]" for name in stack]
    return problems


def completeness(entries: list[dict]) -> dict:
    """Translated / fuzzy / untranslated counts, for the report CI prints per locale."""
    translated = sum(1 for entry in entries if entry.get("msgstr") and not entry.get("flags"))
    fuzzy = sum(1 for entry in entries if "fuzzy" in entry.get("flags", []))
    return {
        "total": len(entries),
        "translated": translated,
        "fuzzy": fuzzy,
        "untranslated": len(entries) - translated - fuzzy,
    }
