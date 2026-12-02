# Translating into English — Hololive: The Prophecy

| | |
| --- | --- |
| **Locale id** | `en` |
| **Shown in the options window** | English |
| **Your file** | [`Data/Localization/en.po`](../Data/Localization/en.po) |
| **Strings to translate** | 78 |
| **Full reference** | [TRANSLATING.md](../TRANSLATING.md) |

You can start right now. **No Godot, no Python, no coding** — the whole job is filling in text in one
file, and nothing you do can break the build.

> **Note.** English is the source language the game is written in, so this catalog is usually the last
> one to need work — it exists so that a locale can be reviewed or corrected in place. If you are here
> to translate *into* a language, pick that language from the list in [TRANSLATING.md](../TRANSLATING.md).

## Start now

### Option A — edit in your browser (fastest, nothing to install)

1. Open:
   https://github.com/Cookieoil/HololiveTheProphecy/edit/main/Data/Localization/en.po
2. Sign in to GitHub. It makes you a copy of the file automatically, so you need no write access to
   this repository.
3. Fill in the `msgstr ""` lines.
4. Press **Commit changes…** → **Propose changes** → **Create pull request**.

That is the whole workflow. The pull request is checked automatically and merged once it is green.

### Option B — edit with Poedit (better for long sessions)

[Poedit](https://poedit.net/) is a free editor built for this exact file format: English on the left,
your translation on the right, and it warns you if you dropped a token.

1. Install [Poedit](https://poedit.net/).
2. Download the catalog (right-click → **Save as**):
   https://raw.githubusercontent.com/Cookieoil/HololiveTheProphecy/main/Data/Localization/en.po
3. Open it, translate each entry, press **Save**.
4. Send the saved file back, or upload it to `Data/Localization/en.po` in a pull request.

### Option C — a spreadsheet

Weblate, Crowdin and the `gettext` tools (`msgcat` / `msgmerge`) can convert the catalog to `.xlsx` or
`.csv` and back, if you would rather work in a spreadsheet.

### Just want to look first?

https://github.com/Cookieoil/HololiveTheProphecy/blob/main/Data/Localization/en.po

## What an entry looks like

**You only ever write the `msgstr` line.** `msgctxt` is the key the game looks the string up by and
`msgid` is the English source — changing either one breaks that string.

```po
#. Skill 'buff_1' description. Keep these tokens unchanged: [Value + Highest Card in Hand / 2]
#: Data/json/skills.json
msgctxt "skill.buff_1.desc"
msgid "Deal [Value + Highest Card in Hand / 2] damage to an enemy."
msgstr ""
```

## The rules

**1. Copy the `[Value …]` tokens exactly.** The game replaces each one with a number. Do not translate
inside the brackets, do not retype the arithmetic. You **may move** a token anywhere in the sentence to
fit natural word order. Every form in the game: `[Value]`, `[Value + 2]`, `[Value - 1]`, `[Value - 2]`,
`[Value * 2]`, `[Value / 2]`, `[Value / 2 + 1]`, `[Value / 2 + 2]`, `[Value + Shield]`,
`[Value + Highest Card in Hand / 2]`, `[8 + Highest Card in Hand]`.

**2. Copy `%d`, `%s` and `%+d` exactly, in the same order.** Only three strings use them:

```po
msgid "Skill %d (%s)"            #  →  Skill 2 (even)
msgid "%s  •  %d Value"          #  →  Sword  •  5 Value
msgid "%s  •  %d (%d%+d) Value"  #  →  Sword  •  5 (4+1) Value
```

Keep the two spaces either side of `•`, and keep `%+d` as `%+d`: retyped as `%d` the sign disappears
and a negative bonus prints as `41` instead of `4-1`.

**3. Never edit `msgctxt` or `msgid`, and never add or delete an entry.** A string the game should draw
is added to the English source and the catalogs are regenerated for every locale at once; a hand-added
entry is deleted by the next regeneration.

**4. Rare — BBCode and icon tokens.** No string uses them today. If you meet one, keep it verbatim and
balanced: `[b]…[/b]`, `[color=#ffcc00]…[/color]`, `{icon:gloom}`, `{kw:gloom}`.

## Partial work is welcome

- **Leave `msgstr ""` empty** when you are unsure. The game shows the source text for that one string,
  and everything else you translated still appears. An empty entry is never an error.
- **`#, fuzzy`** above an entry means the source text changed after it was translated. Update the
  translation and delete the `#, fuzzy` line (Poedit calls this "needs work") so the game uses it.

## Tips

- Pick one term each for *Shield*, *Value*, *Merged*, *Ultimate* and *Roll*, and reuse it in every
  string. A player learns your vocabulary once.
- Keep skill names and button labels short — they sit in fixed-size boxes on cards and in the HUD.
- Translate card names and skill descriptions first; the options window is the least urgent.

## After you send it

Your pull request is checked automatically: the catalog must still match the text the game draws, and
every translation must keep its `[Value]` / `%d` / `%s` tokens. A failure names the exact entry, so you
can fix it and push again. Once it is green it is merged and your text ships.

Your file is regenerated as the game changes — **the sync keeps every translation it finds**, so your
work is never lost and you never re-do it.

**Check progress at any time:** `python Tools/validate_localization.py` prints a completeness table for
every locale.
