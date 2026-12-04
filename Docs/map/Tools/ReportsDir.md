<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ReportsDir.gd` — `class_name ReportsDir` extends `RefCounted`

`76` lines · [back to the map](../../CODEBASE_MAP.md)

> Prepares the throwaway `reports/` directory a capturing tool writes into, and keeps that tree out of the editor's import scan. Every visual tool writes under `r…

Sections: Constants · Public Methods · Private Methods

Constants:
- L21 `REPORTS_ROOT: String = "res://reports"`
- L22 `GUARD_NAME: String = ".gdignore"`
- L23 `GUARD_BODY: String`

Public API:
- L33-42 `static prepare(res_path: String) -> String` — Creates the capture directory `res_path` names and guards the reports tree it belongs to, returning the absolute path for the caller to build its files under -…

Private:
- L46-64 `_guard`
- L70-75 `_guard_dir`

Uses: —
Used by: GDTest/ReportsDirTest.gd, Tools/FontProbe.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://reports

