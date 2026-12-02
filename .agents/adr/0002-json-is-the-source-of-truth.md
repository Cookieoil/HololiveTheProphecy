# 0002. `Data/json/` is the runtime source of truth

- **Status:** Accepted
- **Decision:** the game reads its data from `Data/json/` at runtime; the `.xlsx` workbook is
  a bulk-entry authoring tool whose conversion to JSON is an explicit step.

## Context

Balancing means editing numbers constantly, and those edits want to be diffable, reviewable
and hot-swappable without a rebuild. A spreadsheet is pleasant to edit in bulk but terrible
to read in a pull request and slow to parse at startup.

## Decision

`Core/DataLoader.gd` reads `skills.json`, `allies.json`, `enemies.json`, `waves.json`,
`config.json` and `features.json` with `FileAccess` + `JSON.parse_string`. The workbook
(`Data/xlsx/game_data.xlsx`) is authoring-only; `Tools/export_xlsx_to_json.gd` (or the
editor menu) writes the JSON, and that step is deliberate and manual because hand and AI
edits make the workbook stale.

Enum values in JSON stay readable strings (`"deal_damage"`, `"pick_n_enemy"`), never
numeric ordinals. JSON numbers parse as `float`, so coerce through the typed helpers.

## Consequences

- A balance change is a JSON edit and a one-line diff.
- The workbook can lag the JSON; the validator says so rather than trusting the workbook.
- The data gate (`Tools/validator.tscn -- --strict`) is what keeps the JSON honest.

## Alternatives considered

- **Read the `.xlsx` at runtime.** Rejected: parse cost at startup, no diffable history, and
  a binary file only ever reviewed as "changed".
- **Godot `.tres` resources as the source.** Rejected: the bulk-entry workflow and the
  translator pipeline both speak JSON.
