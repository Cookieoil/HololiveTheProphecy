# Codebase Map — Hololive: The Prophecy

<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd from the first-party sources. -->

```powershell
godot --headless --path . --script res://Tools/gen_code_index.gd       # regenerate
godot --headless --path . --script res://Tools/check_navigation.gd  # staleness gate
```

The overview is deliberately small. Each table it needs is its own generated file:

- **Scripts & tests** — [SCRIPTS.md](SCRIPTS.md): every game script and test, `class_name`, size and role, with a link to its API page.
- **Global signals** — [SIGNALS.md](SIGNALS.md): every EventBus signal with who emits and listens.
- **Scenes** — [SCENES.md](SCENES.md): every scene's root, node count and root script.
- **Game data** — [DATA_SHAPES.md](DATA_SHAPES.md): each JSON file's shape, entry count and keys, so the file rarely has to be opened.
- **Find a symbol:** `rg -n '^get_effective_value\t' Docs/symbols.tsv` returns `path:start-end`; drop the `^name\t` anchor to search loosely.
- **Impact of a change:** the `Uses` / `Used by` lines on a script's page, and the SIGNALS.md emit/listen table.
- **Measure it:** `check_navigation.gd -- --benchmark` prints what each recipe above costs to read.

## Subsystems (scripts per area)

| Area | scripts | role |
| --- | --- | --- |
| `Core` | 64 | game loops and base classes (the GameUI contract), pure so they test headlessly |
| `Managers` | 8 | global managers (EventBus, GameManager) plus ColorUtils |
| `Scenes` | 85 | all UI, one level deep (BattleScene, BattleUnit, Cards, HUD, Textures) |
| `Skills` | 7 | skill and effect logic |
| `Tools` | 35 | editor and CI tooling (validator, simulator, index generator, playtest driver) |
| `GDTest` | 138 | gdUnit4 suites (the tests) |

---

Indexed 338 script(s) (200 game, 138 test), 14 scene(s), 8 data file(s).
