# AGENTS.md

Canonical repo doc. `.clinerules` (loaded every turn) is the operational core — task finish, the
gate list, branch/PR flow; this file holds the engine conventions and architecture, and points into
`.agents/` for the disclosed detail. Keep both short: every line here is paid for on every AI turn,
so a new rule states itself in one line and pushes its reasoning into `.agents/`.

## Engine & Environment
- **Godot 4.7**, GDScript 2.0. Never Godot 3 syntax (`yield`, `KinematicBody2D`, `Spatial`, string
  `connect()`): use `await`, `CharacterBody2D/3D`, `signal_name.connect(_on_handler)`.
- Global signals go through the **EventBus** autoload, not hard references between unrelated nodes.

## Agent reference library (read on demand)
- **`GLOSSARY.md`** — canonical domain vocabulary; name symbols/tests/branches the way it does.
- **`.agents/`** — routed by `.agents/README.md`: `adr/` (load-bearing decisions, read before
  re-litigating), `runbooks/` (UI-proof, Windows), `standards/` (review, testing), `skills/`
  (grill-with-docs, tdd, diagnose, code-review, verify, improve-architecture, retro).

## Project Map
- `res://Core/` — game loops and base classes (`GameUI.gd` is the abstract UI contract BattleScene
  implements). Pure logic only (RefCounted/Resource) so it tests headlessly; `Core/Save/` is the run
  checkpoint, a value snapshot of `GameState` (ADR-0009).
- `res://Managers/` — global managers (`EventBus`, `GameManager`) + `ColorUtils.gd` (static BBCode
  helpers, a `class_name` not an autoload).
- `res://Scenes/` — all UI, flat, one level deep: `BattleScene/` (+`Assets/`), `BattleUnit/`,
  `Cards/`, `HUD/`, `Textures/`. `Scenes/HUD/DebugMenuPopup.gd` is the `F1` tester palette: view-only, it
  emits `debug_command_requested` and `GameManager._handle_debug_command()` runs each tool as a
  `"debug"` action inside the normal loop, so a debug tool can never desync the turn machine.
- `res://Shaders/`, `res://Skills/`, `res://Tools/` — shared shaders, skill/effect logic, and the
  editor/Python tooling.

## Code Navigation (read this before opening files)
- **Read `Docs/CODEBASE_MAP.md` first** (generated overview: scripts, tests, EventBus signals,
  scene->script, JSON shapes). Per-script detail is `Docs/map/<path>.md`; scene pages carry the node
  tree so `@onready` paths need no `.tscn` open.
- Find a symbol instead of grepping: `rg -n '^get_effective_value\t' Docs/symbols.tsv` gives
  `path:start-end`; read only that range, never a whole file for one function.
- Find its callers instead of dumping a grep: `python Tools/find_refs.py <name>` prints one line per
  reference with the declaration that encloses it, so a "who calls this" question costs a screen
  rather than a re-read of every match.
- Ask all four of those at once: `python Tools/context_pack.py <symbol or path>` prints the index
  row, the map doc, the labelled callers and the affected suites in one bounded block (`--limit`
  caps it), so the common question costs one call instead of four.
- **`Docs/` is generated** by `Tools/gen_code_index.gd` (`Tools/CodeIndexParser.gd`) — never hand-
  edit; regenerate with the command in `.clinerules` gate 3. Staleness is a gate
  (`Tools/check_navigation.gd`); `GDTest/CodeIndexTest.gd` pins the parser.
## Strict Coding Rules
- **100% static typing.** Every var, param and return annotated; untyped declarations are compiler errors.
- **Warnings are errors** in `project.godot` (`unsafe_property_access`, `unsafe_method_access`,
  `unsafe_cast`, `unsafe_call_argument`, `missing_await`). Never suppress with `@warning_ignore`; fix
  the cause. `redundant_await`, `return_value_discarded` and `unused_signal` stay off deliberately —
  the engine's own idioms trip them (a setting equal to the engine default is dropped on save, so
  `return_value_discarded=0` not appearing in the file is expected).
- **Signal Up, Call Down.** Children never `get_parent()` or use absolute paths to mutate parents;
  emit typed signals up, inject references down via `@export`/`@onready`.
- **No timer hacks.** No `await get_tree().process_frame` / `create_timer()` to mask init races; fix
  readiness order with `@onready`/`call_deferred`.
- **Comments are the one artifact no compiler checks - write zero `#` lines by default.** A `#`
  line earns its place only by stating a non-obvious *why* (an external constraint, an ordering
  invariant, an engine quirk) the code cannot express. Everything else is disposable and rots the
  instant the code moves: a label that restates the line below it (`# update health`, `# updates
  health`), numbered play-by-play (`# Step 1:`, `# Steps 1-3:`, `# 2. ...`, `# First, ...`),
  change-log narration (`# Added ...`, `# Fix: ...`), a code-shaped fragment (`# delay = 0 ...`,
  `# return null`), commented-out code, a status glyph (`# ✅`), and a banner (`# === ... ===`).
  `##` on the file header and public API *is* the generated map;
  `#region` is structure. Banned outright: file-path headers, divider banners, `@author`/`@version`,
  hack rationalisations (`workaround`, `temp fix`, "add this to..."), commented-out code, and `##`
  on a private declaration (the generator drops it). `Tools/line_godot_slop.py` ratchets `#` lines
  to zero per file (default 6); `--diff` refuses any shape above on a line a change *adds* -
  including a trailing comment that restates its own line and a plural step range - and judges
  untracked new files before `git add`. `quick_check.ps1 -Changed`, `repo_verify_edits` and the
  pre-commit hook run it, so the comment dies on the turn it was written.
- **One `#` line per fact, ≤ 100 chars, tag first** (`DEFAULT_MAX_COMMENT_BLOCK_LINES`,
  `DEFAULT_MAX_COMMENT_LINE_CHARS`; a member `##` doc stays ≤ 8): write `# TAG: compressed fact`
  for an AI reader, e.g. `# ORDER: seed before state; a seed assignment resets RNG state.` or
  `# SYNC: command ids must match GameManager._handle_debug_command().`. No prose paragraph -
  the agent reads the constraint, not the essay, and the same limit refuses a wrapped one.
  **File-header `##` docs ratchet** (`doc_header`, default 16): the class contract may only shrink.
- **Scene safety.** Prefer editing `.gd` over hand-editing complex `.tscn`; never invent `uid://`,
  let the editor assign them.
- **JSON numbers parse as `float`** — coerce with typed helpers (`_to_int`/`_get_int`, `int(float(x))`),
  never `int(dict["key"])` (a compile error under `unsafe_call_argument`).

## Code Organization & Style (GDScript)
- **Regions, in this exact order:** Signals · Enums · Constants · Exports · Public Variables ·
  Private Variables · Onready Variables · Lifecycle Methods · Public Methods · Private Methods ·
  Signal Handlers.
- **Naming:** Classes/Nodes `PascalCase`; functions/vars `snake_case`; constants `UPPER_SNAKE_CASE`;
  signals `snake_case` past tense (`health_depleted`); private prefix `_`.
- `@export` on inspector vars, `@onready` on node refs, each in its region.
## Game Data Pipeline
- **`res://Data/json/` is the single source of truth.** `skills.json`, `allies.json`,
  `enemies.json`, `waves.json`, `config.json` and `features.json` load at runtime through
  `Core/DataLoader.gd` (`FileAccess`+`JSON.parse_string`). Never read
  `.xlsx` at runtime — `Data/xlsx/game_data.xlsx` is an authoring tool (`Tools/xlsx_reader.gd` +
  `Tools/dataBuilder.gd` convert it). Quick-balance = edit JSON directly; keep enum values readable
  strings (`"deal_damage"`, `"pick_n_enemy"`), never ordinals. Effects live inside their skill's
  `effects` array (base then merged; `skill_id` not repeated).
- **Feature flags are a JSON edit too.** Add `{"my_experiment": {"enabled", "rollout_percent",
  "description", and a "canary" reason if the share is below 100}}` to `features.json`. Only those
  keys are read (a `rollout_pct` typo is a data error, not "unset"->100%). A flag ships to every run
  (100) unless its entry declares `canary`; the gate refuses a staged share without a reason and a
  leftover `canary` on a 100% flag. Read with `FeatureFlags.is_active(state.flags, "x")`, force with
  `BattleScene.flag_overrides`, review under "Staged feature flags" in `Tools/analyze_telemetry.py`.
  Unknown flags are always off. Full rules: `.agents/standards/review.md`.
- **Translations are generated, never hand-written** — see `README.md` -> `TRANSLATING.md` ->
  `Translating/<locale>.md`. Never edit a `.po` (regeneration deletes it); a changed English source
  keeps its old translation `#, fuzzy` so the runtime falls back to English. Loaded by
  `Core/Localization/TranslationLoader.gd` behind the `live_translations` flag; resolve with
  `translate_key(key, english)`. `Tools/validate_localization.py` rejects a dropped `[Value]`/`%d`/
  `{icon:...}` token or unbalanced BBCode.
- **Regenerating JSON is explicit** (the workbook is stale vs hand/AI edits): editor `Project -> Tools
  -> Export game_data.xlsx to JSON`, or `godot --headless --path . --script res://Tools/export_xlsx_to_json.gd`.
  Validate with `godot --headless --path . "res://Tools/validator.tscn"` (`-- --json-only`,
  `-- --strict`). The gate narratives, pre-flight list, CI jobs, deploys and Windows gotchas live in
  `.clinerules`, `.agents/runbooks/windows-terminal.md` and `Server/README.md` — do not restate them here.
- **Never commit `reports/`** (gdUnit4 output) or Godot `~*` temp files; both gitignored. The capture
  tools write `reports/.gdignore` themselves (`Tools/ReportsDir.gd`) — never commit it either.

## Review posture (depth follows blast radius)
- **Trunk** (`Core/`, `Managers/`, EventBus, `config.json`, `project.godot`, CI, high fan-in scripts):
  a wrong line reaches every player — read line by line against `Used by`. **Leaf** (isolated
  scene/component, one skill/data entry): skim once gates are green and proof exists.
  `Tools/review_diff.gd` states the tier and the measured fan-in; the Standards/Spec axes and smell
  baseline are in `.agents/standards/review.md`, new tests in `.agents/standards/testing.md`.
- **Risky trunk, live-ops/server and A/B work goes behind a feature flag** (control path untouched,
  rollback one JSON edit); a leaf UI widget or additive content does not, and every flag names its
  removal milestone. **Merge-Ready is not Launch-Ready** — the last 20% is the audit before
  graduating/deleting a flag.
- **One review pass per change, and a review pass may not widen the blast radius.** A skeptical
  review that turns a parked flag into a refactor of the flag system has spent the budget the change
  was supposed to save; write the extra finding down as a follow-up instead.
- **The harness is frozen unless a failure recurs.** No new `Tools/` gate, MCP wrapper or steering
  paragraph until the same failure has happened twice; narrow or delete an existing rule before
  growing the per-turn tax (`python Tools/context_budget.py` names the cost).
- **PRs use `.github/PULL_REQUEST_TEMPLATE.md`**: one screen, paste proof (gate, test+assertion, seed,
  snapshot), state blast radius, rollback and a confidence level with your least-sure risk.

## Verification
- After editing a `.gd`, clear VS Code (Godot LSP) diagnostics at the root cause, no `@warning_ignore`.
- UI/shader changes also need a `GDTest/` case that pushes real input via `Tools/UiInteractionDriver.gd`
  (gate 13 in `.clinerules` plays it); `pressed.emit()` / `_gui_input()` proves nothing about a player
  being able to click it.
- Every AI turn pays for `.clinerules` and `AGENTS.md` in full: `python Tools/context_budget.py` reports
  what that costs and which document is spending it (the caps come from `Tools/line_godot_slop.py`), so
  a paragraph that belongs in `.agents/` does not quietly become a per-turn tax.
