# 0003. Catalogs load at runtime from `.po`, generated from the JSON

- **Status:** Accepted
- **Decision:** `TranslationLoader` reads `Data/Localization/<locale>.po` with `FileAccess`
  and registers them with `TranslationServer`; the `.po` files are generated, never
  hand-authored in this repository.

## Context

Godot does not import `.po` files, so a `load()` on one returns nothing — but `.po` is the
format Weblate and Crowdin speak, and translators must never need Godot, Python or this
repository. At the same time a translation must not be able to silently drop a token the
runtime resolves (`%d`, `[Value]`, `{icon:gloo}`) or leave BBCode unbalanced.

## Decision

The English source is `Data/json/` (unit / skill names and descriptions) plus
`Data/Localization/ui_strings.json`. `Tools/extract_localization.py` folds that into
`messages.pot` and one `.po` per locale in `LanguageSettings.ALL_LOCALES`. A changed English
source marks the old translation `#, fuzzy`, so the runtime falls back to English instead of
showing unconfirmed text. The whole path is behind the `live_translations` flag, and
`Tools/validate_localization.py` refuses a translation that drops a token or unbalances
BBCode.

Never edit a `.po` to add a string — the next regeneration deletes it.

## Consequences

- Translators work in a browser (or an `.xlsx`/`.csv` round-trip) and never open the repo.
- A parity gate is the only thing that catches a dropped token, because each one is silent
  at runtime.
- Adding a string means adding it to the JSON / `ui_strings.json` and regenerating.

## Alternatives considered

- **Godot `.translation` resources.** Rejected: an import step and a format no translation
  tool reads.
- **`tr()` calls with inline English.** Rejected: no key to attach a translation to, and a
  changed string is invisible to the extraction pipeline.
