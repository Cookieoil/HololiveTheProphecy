# Translating Hololive: The Prophecy

Thank you for helping. **You do not need Godot, Python, or any programming knowledge** — the
whole job is filling in text in one file, and you can start in under a minute.

> **Choose your language:** [English](Translating/en.md) · [简体中文](Translating/zh_CN.md) ·
> [Русский](Translating/ru.md) · [Español](Translating/es.md) · [Português](Translating/pt.md) ·
> [Deutsch](Translating/de.md) · [Français](Translating/fr.md) · [日本語](Translating/ja.md) ·
> [한국어](Translating/ko.md) · [Tiếng Việt](Translating/vi.md)
>
> Each of those pages repeats the essentials and links straight to that locale's catalog. This page is
> the full reference.

---

## 1. What you are translating

| File | What it is |
| --- | --- |
| `Data/Localization/messages.pot` | The **template** — one entry per string in the game, in English. Read-only reference; never edit it. |
| `Data/Localization/<locale>.po` | **Your file.** It holds the same entries with an empty `msgstr ""` waiting for your translation. |

There are **78 strings** per locale, and the game ships ten locales: `en`, `zh_CN`, `ru`, `es`,
`pt`, `de`, `fr`, `ja`, `ko`, `vi`.

Your file is `Data/Localization/` + your locale code + `.po`. For Vietnamese that is
`Data/Localization/vi.po`.

Every entry looks like this:

```po
#. Skill 'buff_1' description. Keep these tokens unchanged: [Value + Highest Card in Hand / 2]
#: Data/json/skills.json
msgctxt "skill.buff_1.desc"
msgid "Deal [Value + Highest Card in Hand / 2] damage to an enemy."
msgstr ""
```

- `#.` — a note for you, naming the tokens to keep and where the string appears.
- `msgctxt` — the internal key. **Never change it.**
- `msgid` — the English source. **Never change it.**
- `msgstr` — **this is the only line you write.**

---

## 2. Start in under a minute

### Option A — translate in the browser (fastest, nothing to install)

Open the edit link for your language, sign in to GitHub (it makes you a copy automatically), fill
in the `msgstr` lines, then press **Commit changes…** → **Propose changes** → **Create pull
request**. That is the whole workflow.

- [English](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/en.po)
- [简体中文](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/zh_CN.po)
- [Русский](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/ru.po)
- [Español](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/es.po)
- [Português](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/pt.po)
- [Deutsch](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/de.po)
- [Français](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/fr.po)
- [日本語](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/ja.po)
- [한국어](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/ko.po)
- [Tiếng Việt](https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/vi.po)

### Option B — translate in Poedit (best for long sessions)

[Poedit](https://poedit.net/) is a free editor built for exactly this file format: English on the
left, your translation on the right, and it warns you if you dropped a token.

1. Install [Poedit](https://poedit.net/).
2. Download your catalog (right-click → **Save as**):
   `https://raw.githubusercontent.com/Cookieoil/HololiveTheProphecy/main/Data/Localization/<locale>.po`
3. Open it, translate, press **Save**.
4. Send the saved file back to the maintainer, or upload it to `Data/Localization/<locale>.po` in
   a pull request.

### Option C — a spreadsheet round-trip

Weblate and Crowdin (and `msgcat`/`msgmerge` from the `gettext` package) can export a `.po` as
`.xlsx`/`.csv` and import it back, if you would rather work in a spreadsheet.

---

## 3. The rules — what must survive translation

Your pull request is checked automatically. These are the only things that can fail, and each one
is silent in-game if it slips through — the game keeps running and shows the player something
wrong — which is exactly why they are checked.

### 1. Keep the `[Value …]` tokens exactly as written

Each one is replaced with a number at runtime. Do not translate inside the brackets, do not add or
remove spaces inside them, do not retype the arithmetic. These are every form in the game:

| Form | What it is |
| --- | --- |
| `[Value]` | this card's own Value |
| `[Value + 2]` · `[Value - 1]` · `[Value - 2]` · `[Value * 2]` · `[Value / 2]` · `[Value / 2 + 1]` · `[Value / 2 + 2]` | arithmetic on it |
| `[Value + Shield]` | its Value plus its Shield |
| `[Value + Highest Card in Hand / 2]` | its Value plus half of your highest card in hand |
| `[8 + Highest Card in Hand]` | a fixed 8 plus half of your highest card in hand |
| `[Value / 2 + 1] [Value / 2]` | two tokens in one string — keep both |

**You may move a token anywhere in the sentence** to fit natural word order, including to a
position English does not use. Only the token's own spelling is fixed.

### 2. Keep `%d`, `%s` and `%+d` — same count, same order

GDScript fills them in left to right: `%d` is a whole number, `%s` is text, `%+d` always prints a
sign. Three strings use them:

```po
msgid "Skill %d (%s)"            #  →  Skill 2 (even)
msgid "%s  •  %d Value"          #  →  Sword  •  5 Value
msgid "%s  •  %d (%d%+d) Value"  #  →  Sword  •  5 (4+1) Value
```

Note the two spaces either side of `•` in the source — keep them. And `%+d` must stay `%+d`:
retyped as `%d`, the sign disappears and a negative bonus prints as `41` instead of `4-1`.

### 3. Never edit `msgctxt` or `msgid`, and never add or delete an entry

- `msgctxt` is the key the game looks up. Change it and the string vanishes from the game.
- **Add no strings by hand.** A string the game should draw is added to the English source and the
  catalogs are regenerated for every locale at once. A hand-added entry is deleted by the next
  regeneration.
- Do not reorder or delete entries. A deleted entry simply shows English.

### 4. Rare — BBCode and icon tokens

No string uses these today. If you ever meet one, keep it verbatim and balanced: `[b]…[/b]`,
`[i]…[/i]`, `[color=#ffcc00]…[/color]`, `[font_size=12]…[/font_size]`, `{icon:gloom}`,
`{icon_only:gloom}`, `{kw:gloom}`. The tag name and its value both matter, and every opening tag
needs its closing tag.

### A worked example, end to end

A real entry from the game:

```po
#. Skill 'buff_1' description. Keep these tokens unchanged: [Value + Highest Card in Hand / 2]
#: Data/json/skills.json
msgctxt "skill.buff_1.desc"
msgid "Deal [Value + Highest Card in Hand / 2] damage to an enemy."
msgstr ""
```

A finished Vietnamese entry — the sentence fully translated, the token untouched, and placed where
Vietnamese word order wants it:

```po
msgstr "Gây [Value + Highest Card in Hand / 2] sát thương lên một kẻ địch."
```

The same string in Japanese, where the token naturally lands before the verb:

```po
msgstr "敵1体に [Value + Highest Card in Hand / 2] ダメージを与える。"
```

Both pass, because the token is spelled identically and only its position moved.

---

## 4. Partial work is welcome

- **Leave `msgstr ""` empty** when you are unsure. The game shows English for that one string and
  everything else you translated still appears. An empty entry is never an error.
- **`#, fuzzy`** means the English source changed *after* someone translated it. The old
  translation is kept beside it, but the game shows English until you update the translation and
  delete the `#, fuzzy` line (Poedit calls this "needs work").
- **Translate what players read first:** card names, skill names and skill descriptions. The
  options window and tooltips are the least urgent.
- **Consistency beats elegance.** Pick one term each for *Shield*, *Value*, *Merged*, *Ultimate*
  and *Roll*, and reuse it everywhere. A player learns your vocabulary once.
- **Keep it short.** Skill names and button labels sit in fixed-size boxes on cards and in the HUD,
  so a much longer phrase will be clipped.

---

## 5. Where the English comes from

The catalogs are generated, so the English you read is the text the game actually draws:

- unit and skill names and descriptions, and wave overrides → `Data/json/*.json`
- interface labels the scenes do not read from the game data → `Data/Localization/ui_strings.json`

If an English string is unclear, or looks like a bug, say so in your pull request or open an issue.
Do not work around it by editing the source: the maintainer fixes it there, and the sync regenerates
the catalogs for every locale at once.

---

## 6. What happens after you send it

1. You open a pull request with your `<locale>.po`.
2. CI checks that the catalog still describes the text the game draws, and that every translation
   kept its `[Value]`/`%d`/`%s` tokens. A failure names the exact entry and what it lost, right in
   the pull request — fix that entry and push again.
3. Once it is green it is merged, and your text is in the next build.

Your file is regenerated from time to time as the game changes. That is safe: **the sync keeps every
translation it finds**, so your work is never overwritten and you never re-do it.

---

## For maintainers

- **Crowdin** is pre-wired by [`crowdin.yml`](crowdin.yml): `messages.pot` is the source,
  `<locale>.po` the translation. Set `CROWDIN_PROJECT_ID` and `CROWDIN_PERSONAL_TOKEN` (or connect
  the repo in the Crowdin project's GitHub integration) and translators work entirely in a browser.
- **Weblate:** add a Gettext PO component with `Data/Localization/messages.pot` as the template and
  file mask `Data/Localization/*.po`, using the locale ids the game ships.
- **`.github/workflows/sync_localization.yml`** regenerates the catalogs on every data change and
  opens a pull request when one moved, so a translator is never asked to work from text the game no
  longer draws.
- **The gates:** `python Tools/extract_localization.py --check` (the catalogs are current) and
  `python Tools/validate_localization.py` (every translation keeps its tokens; also prints a
  completeness table per locale).
- **A locale id must equal `LanguageSettings.ALL_LOCALES`** in
  `Core/Localization/LanguageSettings.gd`, and each locale needs an entry in its `LANGUAGE_TITLES`
  and `SAMPLES` dictionaries, or the options window cannot preview it.
