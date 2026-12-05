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
PO_EXTENSION = ".po"
## A byte-order mark a Windows editor may leave in front of the file. It is not whitespace
## to a stripper, so left in place it makes the first line unparseable and silently drops
## the header - or, for a single-entry file, the only entry.
BOM = "\ufeff"
## The header fields ``render_po`` writes itself. Anything else a catalog carries is the
## translator's tool talking, and is carried through a regeneration untouched.
GENERATED_HEADER_KEYS = (
    '"Language:', '"Plural-Forms:', '"Content-Type:', '"MIME-Version:', '"Content-Transfer-Encoding:',
)

## A game token the copy uses to stand in for a resolved number: ``[Value]``, the
## bracketed arithmetic forms ``[Value + 2]`` / ``[Value / 2 + 2]``, and the literal-led
## ``[8 + Highest Card in Hand]``. All three are substituted by ``SkillPreviewFormatter``,
## so all three have to be recognised - ``[8 + Highest Card in Hand]`` used to be invisible
## here, which meant a translation could drop it and pass every gate. Matching a ``Value``
## or a digit right after the bracket is what keeps them from colliding with lowercase
## BBCode.
GAME_TOKEN = re.compile(r"\[((?:[Vv]alue|\d+)[^\[\]]*)\]")
## A printf conversion the runtime resolves with ``"%d" % [...]``. The conversion
## letter (and any ``%`` escape) is the part that matters; the flags/width only decide
## padding. ``%%`` is matched so a literal percent is not read as a conversion, and the
## space flag is deliberately not accepted: prose writes "100% of the time", and reading
## the ``% o`` in it as an octal conversion would reject a correct translation.
PRINTF_TOKEN = re.compile(r"%(?:[-+#0]*\d*(?:\.\d+)?[diouxXeEfFgGscb%])")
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
    items = data / "items.json"
    for item_id, item in _sorted_items(_read_object(items)):
        _add(entries, f"item.{item_id}.name", item.get("display_name"),
             f"Item '{item_id}' name shown on its card.", _rel(items, base))
        _add(entries, f"item.{item_id}.desc", item.get("description"),
             f"Item '{item_id}' description.", _rel(items, base))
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
    """Reads a ``.po`` file into entries, comments, flags and raw blocks intact.

    ``msgid``/``msgstr``/``msgctxt`` may be written as several adjacent quoted chunks,
    which this joins back together (``"ab" "cd"`` -> ``abcd``). An entry ends at the next
    comment or keyword, so a ``#, fuzzy`` line written above an entry belongs to *that*
    entry rather than to the one before it - the mistake a naive reader makes, and the
    reason a stale translation would otherwise be shipped as if it were current.

    Two things exist for files this did not write. A leading ``BOM`` is dropped, because it
    makes the first line unparseable and silently loses whatever it held. And each entry
    carries the ``raw`` lines it was read from, so a regeneration can hand a translator's
    own block back untouched instead of re-wrapping it and dropping their comments.
    """
    entries: list[dict] = []
    current: dict | None = None
    field: str | None = None
    pending: list[str] = []
    block: list[str] = []
    after_msgstr = False
    for source_line in text.lstrip(BOM).splitlines():
        line = source_line.strip()
        if line.startswith("#"):
            if current is not None:
                current["raw"] = list(block)
                _flush(entries, current)
                current = None
                block = []
            flags = line[2:] if line.startswith("#,") else ""
            pending += [flag.strip() for flag in flags.split(",") if flag.strip()]
            field = None
            after_msgstr = False
            block.append(line)
            continue
        match = re.match(r"(msgid|msgstr|msgctxt)\s+(.*)$", line)
        if match is None:
            if line.startswith('"') and current is not None and field is not None:
                current[field] += _unescape(_unquote(line))
                block.append(line)
            continue
        name, rest = match.group(1), match.group(2)
        if current is not None and (name == "msgctxt" or (name == "msgid" and after_msgstr)):
            current["raw"] = list(block)
            _flush(entries, current)
            current = None
            block = []
        if current is None:
            current = {"msgid": "", "msgstr": "", "msgctxt": "", "flags": list(pending)}
            pending.clear()
        current[name] = _unescape(_unquote(rest))
        field = name
        after_msgstr = name == "msgstr"
        block.append(line)
    if current is not None:
        current["raw"] = list(block)
    _flush(entries, current)
    return entries


def _unquote(text: str) -> str:
    """Strips the one opening and one closing quote a ``.po`` line is wrapped in.

    ``str.strip('"')`` is the obvious spelling and the wrong one: it removes *every*
    leading and trailing quote, so a chunk that ends in an escaped quote (``"say \\""``)
    loses the backslash too and the next line reads a stray escape.
    """
    return re.sub(r'^"|"$', "", text.strip())


def parse_header(text: str) -> list[str]:
    """The extra ``"Key: value\\n"`` header lines a translator's tool added to a catalog.

    Crowdin, Weblate and Poedit all stamp a file with ``PO-Revision-Date``,
    ``Last-Translator``, ``X-Generator`` and friends. The game never reads them, but
    dropping them on every sync would put a diff nobody asked for in front of the next
    reviewer, so a regeneration carries them through verbatim.
    """
    extras: list[str] = []
    for raw in text.lstrip(BOM + "\r\n").split("\n"):
        line = raw.strip()
        if not line:
            break
        if not line.startswith('"'):
            continue
        if any(line.startswith(key) for key in GENERATED_HEADER_KEYS):
            continue
        extras.append(line)
    return extras


def skeleton(entries: list[dict]) -> list[tuple[str, str]]:
    """The ``(key, source)`` pairs a catalog answers, in order: its shape, not its answers.

    ``extract_localization --check`` compares this rather than the bytes, so a pull request
    is judged on whether the catalog still describes the strings the game draws, and not on
    how the translator's editor chose to wrap or annotate them.
    """
    return [(entry["msgctxt"] or entry["msgid"], entry["msgid"]) for entry in entries]


def _flush(entries: list[dict], current: dict | None) -> None:
    """Appends a finished entry, skipping the header (an empty ``msgid`` and ``msgctxt``)."""
    if current is None:
        return
    if current["msgid"] == "" and current["msgctxt"] == "":
        return
    entries.append(current)


def render_po(locale: str, entries: list[dict], header: list[str] | None = None) -> str:
    """Writes a locale catalog: header, then one block per entry, in the given key order.

    An entry carrying ``raw`` is emitted exactly as it was read, because it had not changed
    and re-rendering it would re-wrap the translator's lines and drop their comments for no
    reason. ``header`` carries through whatever a translator's tool added to the file.
    """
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
        *(header or []),
        '"MIME-Version: 1.0\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
    ]
    for entry in entries:
        lines.append("")
        raw = entry.get("raw")
        if raw:
            lines.extend(raw)
            continue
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


def _block_comment(raw: list[str]) -> str | None:
    """The ``#.`` translator note inside a raw block, or ``None`` when the block has none."""
    for line in raw:
        if line.startswith("#. "):
            return line[3:]
    return None


def merge_catalog(existing: list[dict], sources: list[dict]) -> list[dict]:
    """Merges the current source list into a locale catalog without dropping a translation.

    A key whose English source is unchanged keeps its ``msgstr`` verbatim, keeps whatever
    ``#, fuzzy`` a translator put on it, and keeps the block it was written in - so a sync
    produces a diff for the one string that moved rather than for the whole file. A key
    whose source changed keeps the old ``msgstr`` but gains ``, fuzzy`` and the new source,
    so the translator sees exactly what moved and the runtime ignores the stale text.

    Carrying an existing ``fuzzy`` forward matters as much as setting it: a translator marks
    an entry "needs work" in Weblate or Crowdin, and a merge that only *adds* the flag would
    clear it on the next unrelated data change and serve unconfirmed text to players.

    The one thing that forces a block to be re-rendered without touching the translation is
    a moved ``#.`` note - the line that names the tokens to keep. That note is generated, so
    a stale one has to give way, but it is not a reason to fall back to English.
    """
    by_key = {entry["msgctxt"]: entry for entry in existing}
    merged: list[dict] = []
    for source in sources:
        previous = by_key.get(source["key"])
        msgstr = ""
        flags: list[str] = []
        raw: list[str] = []
        if previous is not None:
            msgstr = previous.get("msgstr", "")
            raw = list(previous.get("raw") or [])
            source_changed = previous.get("msgid", "") != source["source"]
            if "fuzzy" in previous.get("flags", []) or (source_changed and msgstr):
                flags = ["fuzzy"]
            note = _block_comment(raw)
            if source_changed or (note is not None and note != source["comment"]):
                raw = []
        merged.append({
            "key": source["key"],
            "source": source["source"],
            "comments": [source["comment"]],
            "reference": source["reference"],
            "msgstr": msgstr,
            "flags": flags,
            "raw": raw,
        })
    return merged


def check_invariants(source: str, target: str) -> list[str]:
    """Every token the source resolves that the translation changed or dropped.

    Returns human-readable problems; empty means the translation is safe to format.

    The two families are compared differently on purpose. ``%d``/``%s`` are positional -
    GDScript's ``%`` reads them left to right - so a swapped pair is a real failure. A
    ``[Value ...]`` phrase and a ``{icon:...}`` are looked up by name, so a translation that
    moves one to suit its own word order (SOV languages have to) is still correct, and is
    compared as a multiset instead. Comparing named tokens in order would have rejected a
    perfectly good Japanese sentence for reordering two ``[Value]`` phrases.
    """
    problems: list[str] = []
    for label, pattern, ordered in (
        ("game token", GAME_TOKEN, False),
        ("printf specifier", PRINTF_TOKEN, True),
    ):
        expected = pattern.findall(source)
        found = pattern.findall(target)
        differs = expected != found if ordered else sorted(expected) != sorted(found)
        if differs:
            problems.append(f"{label} mismatch: source {expected} vs translation {found}")
    expected_icons = ICON_TOKEN.findall(source)
    found_icons = ICON_TOKEN.findall(target)
    if sorted(expected_icons) != sorted(found_icons):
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
    """Translated / fuzzy / untranslated counts, for the report CI prints per locale.

    Only ``fuzzy`` is an opinion about the *quality* of a translation. Every other gettext
    flag says something about how to format or route the string - ``c-format`` is what
    Weblate and Crowdin attach to a string containing ``%d`` - so treating the mere
    presence of a flag as "not a real translation" reported a finished locale as 0%
    translated and made the validator skip its checks.
    """
    fuzzy = sum(1 for entry in entries if "fuzzy" in entry.get("flags", []))
    translated = sum(1 for entry in entries if entry.get("msgstr") and "fuzzy" not in entry.get("flags", []))
    return {
        "total": len(entries),
        "translated": translated,
        "fuzzy": fuzzy,
        "untranslated": len(entries) - translated - fuzzy,
    }
