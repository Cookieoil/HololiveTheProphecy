# Hololive: The Prophecy

A turn-based card battler: a squad of idols against waves of enemies, on a board where every
card you play is an action and every roll is public.

- **Engine:** Godot 4.7, GDScript, GL Compatibility renderer.
- **Data-driven:** every skill, unit and wave lives in `Data/json/`, so balancing is a JSON
  edit and never a code change.
- **Ten languages:** English, Simplified Chinese, Russian, Spanish, Portuguese, German,
  French, Japanese, Korean and Vietnamese.

## 🌍 Translating the game

**You do not need Godot, Python, or a single line of code.** Pick your language and the guide
at the other end tells you exactly where to click:

| Language | Translation guide | Catalog file |
| --- | --- | --- |
| English | [en](Translating/en.md) | [`en.po`](Data/Localization/en.po) |
| 简体中文 · Simplified Chinese | [zh_CN](Translating/zh_CN.md) | [`zh_CN.po`](Data/Localization/zh_CN.po) |
| Русский · Russian | [ru](Translating/ru.md) | [`ru.po`](Data/Localization/ru.po) |
| Español · Spanish | [es](Translating/es.md) | [`es.po`](Data/Localization/es.po) |
| Português · Portuguese | [pt](Translating/pt.md) | [`pt.po`](Data/Localization/pt.po) |
| Deutsch · German | [de](Translating/de.md) | [`de.po`](Data/Localization/de.po) |
| Français · French | [fr](Translating/fr.md) | [`fr.po`](Data/Localization/fr.po) |
| 日本語 · Japanese | [ja](Translating/ja.md) | [`ja.po`](Data/Localization/ja.po) |
| 한국어 · Korean | [ko](Translating/ko.md) | [`ko.po`](Data/Localization/ko.po) |
| Tiếng Việt · Vietnamese | [vi](Translating/vi.md) | [`vi.po`](Data/Localization/vi.po) |

Each guide is self-contained and written in **English**: the one-click edit link for that locale's
catalog, the Poedit download link, the rules a translation has to keep, and how to send it back. It is
the page to hand a volunteer who is working on that locale.

The English hub with the full picture (file layout, the token rules, the sync behaviour and the
FAQ) is **[TRANSLATING.md](TRANSLATING.md)**.

A translation may be partial: any string you leave empty, or mark as *needs work*, simply shows
English in the game until someone fills it in. Nothing you do can break the build, and no
translation is ever lost by a data change.

## Running the game from source

1. Install [Godot 4.7](https://godotengine.org/download).
2. Import this folder as a project and press **F5**.

## For developers

- **Read [`AGENTS.md`](AGENTS.md) first** — the engine rules, the coding conventions and the
  ten pre-flight gates CI runs.
- **Read [`Docs/CODEBASE_MAP.md`](Docs/CODEBASE_MAP.md)** — the generated overview: every script,
  every test, every `EventBus` signal with its emitters and listeners, every scene and every JSON
  data shape. Per-script detail lives in `Docs/map/`. `Docs/` is generated — never hand-edit it;
  run `godot --headless --path . --script res://Tools/gen_code_index.gd` after a change.
- **One-shot local pre-flight:** `pwsh -File Tools/preflight.ps1` runs every gate and exits `1`
  on the first red one.
