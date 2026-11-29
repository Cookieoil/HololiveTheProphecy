<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ValidationReporter.gd` — `class_name ValidationReporter` extends `RefCounted`

`225` lines · [back to the map](../../CODEBASE_MAP.md)

> GitHub Actions reporting for the game-data validator: workflow annotations that point at the exact data file (and line, when it can be located) and the Markdown…

Sections: Constants · Public Methods · Private Methods

Constants:
- L14 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"` — GitHub Actions environment variables used for CI reporting.

Public API:
- L22-33 `static emit_annotations(errors: PackedStringArray, warnings: PackedStringArray, raw_text: Dictionary, paths: Dictionary) -> void` — Emits GitHub Actions workflow commands so a failure annotates the exact file (and, when it can be located, line) inside the pull request. A no-op outside CI.
- L38-42 `static diagnostic_file(message: String, paths: Dictionary) -> String` — Maps a diagnostic message to the repo-relative data file it belongs to, or "" when the message names no file. The needles are the `paths` keys, in their order.
- L46-55 `static diagnostic_line(message: String, raw_text: Dictionary, paths: Dictionary) -> int` — Best-effort 1-based source line for a diagnostic, 0 when it cannot be located.
- L61-96 `static step_summary(exit_code: int, errors: PackedStringArray, warnings: PackedStringArray, counts: Dictionary) -> String` — The Markdown report appended to the GitHub Actions job summary, so the result is readable on the run page without digging through the raw log.

Private:
- L101-109 `_count`
- L112-126 `_emit_annotation`
- L129-132 `_repo_path`
- L135-146 `_skills_line`
- L149-154 `_unit_line`
- L157-168 `_waves_line`
- L171-183 `_config_line`
- L186-199 `_line_of`
- L202-209 `_first_quoted`
- L212-223 `_bracket_index`

Uses: —
Used by: GDTest/GameDataValidatorTest.gd, Tools/validate_gameData.gd
Loads: res://

