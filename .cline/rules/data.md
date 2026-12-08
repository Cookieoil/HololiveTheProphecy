---
paths:
  - "Data/json/**"
---

# Game data

- `Data/json/` is the source of truth and the workbook is an authoring tool, never a
  runtime read: `.agents/adr/0002-json-is-the-source-of-truth.md`.
- Validate with `godot --headless --path . "res://Tools/validator.tscn" -- --strict`;
  warnings are errors, and there is no quick fix that bypasses it.
- Enum values stay readable strings (`"deal_damage"`, `"pick_n_enemy"`), and a skill's
  effects live in its own `effects` array without repeating `skill_id`.
- A feature flag is a JSON edit too, and a rollout under 100 needs a `canary` reason.
