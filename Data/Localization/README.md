# Localization

The game ships ten locales (see `LanguageSettings.ALL_LOCALES`). This folder holds the
translation catalogs translators edit; the English they translate lives somewhere else.

## How the files fit together

| File | Who writes it | What it is |
| --- | --- | --- |
| `../../Data/json/*.json` | a developer | The game's copy: unit names, skill names and descriptions, wave overrides. |
| `ui_strings.json` | a developer | Interface labels the scenes do not read from `Data/json/`. |
| `messages.pot` | `Tools/extract_localization.py` | The template: one entry per string, with a note naming the tokens to keep. |
| `<locale>.po` | a translator (via Weblate/Crowdin) | The translation of each entry for one locale. |
| `../../Core/Localization/TranslationLoader.gd` | — | Loads the catalogs into Godot's `TranslationServer` at runtime. |

**Never add a string by editing a `.po`.** Add it to `Data/json/` or `ui_strings.json`
and run the extractor; a hand-added entry is deleted by the next regeneration.

## Working on the strings

```powershell
python Tools/extract_localization.py          # refresh messages.pot + every <locale>.po
python Tools/extract_localization.py --check   # fail if the committed catalogs are stale
python Tools/validate_localization.py          # the gate CI runs on every pull request
```

The extractor keeps every translation it finds. An entry whose English source changed
keeps its old translation but is marked `#, fuzzy`, which the runtime skips - so a stale
translation falls back to English instead of showing text nobody confirmed.

## Translating

Translators never open this repository. Point Weblate or Crowdin at `messages.pot` and it
takes over from there: both speak gettext `.pot`/`.po`, both can download and upload the
catalog as an `.xlsx` or `.csv` for offline work, and both open a pull request against
`main` when someone finishes a batch. `../../crowdin.yml` is ready for Crowdin; for
Weblate, add the component with `messages.pot` as the source and
`Data/Localization/<locale>.po` as the translation, using the same locale ids the game
ships.

## The rules a translation has to keep

`Tools/validate_localization.py` refuses a pull request that breaks any of these, because
each one is silent at runtime - the game keeps running and shows the player garbage:

- **`[Value]` and its arithmetic forms** (`[Value + 2]`, `[Value / 2 + 2]`) are replaced
  with a number. Dropping one leaves the sentence without its number.
- **`%d` / `%s` / `%+d` and friends** are resolved by GDScript's `%` operator. Retyping one
  raises on the code path that formats it. They must appear in the source's order.
- **`{icon:gloom}` / `{icon_only:gloom}` / `{kw:gloom}`** are replaced with a status icon.
  The type and the id both matter.
- **BBCode (`[b]`, `[color=#fff]`, `[font_size=12]`, …)** has to stay balanced and closed,
  and only tags the renderer knows are allowed.

A translation may be partial. An empty or `#, fuzzy` entry is reported in the completeness
table and left as English; it is never an error.
