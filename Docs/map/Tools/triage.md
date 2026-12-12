<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/triage.gd` extends `SceneTree`

`208` lines · [back to the map](../../CODEBASE_MAP.md)

> Forward pressure: turns evidence into agent-ready task issues. An agent (or a human) should never have to *notice* work. This collects the signals the repositor…

Sections: Constants · Lifecycle Methods · Private Methods

Constants:
- L25 `SOURCE_DIRS: Array[String] = [`
- L33 `LINT_SCRIPT: String = "res://Tools/line_godot_slop.py"`
- L34 `ARG_REPORT: String = "--report"`
- L35 `ARG_CREATE: String = "--create"`
- L36 `ARG_LABEL: String = "--label"`
- L37 `ARG_JSON: String = "--json"`
- L38 `ARG_PYTHON: String = "--python"`
- L39 `DEFAULT_LABEL: String = "agent-task"`
- L40 `DEFAULT_PYTHON: String = "python"`

Private:
- L44-53 `_initialize`
- L57-62 `_arg_value`
- L65-74 `_read_report`
- L77-85 `_collect_markers`
- L88-97 `_scan_dir`
- L100-107 `_scan_file`
- L110-119 `_ratchet_warnings`
- L122-137 `_print_summary`
- L140-150 `_write_json`
- L153-163 `_file_issues`
- L166-173 `_ensure_label`
- L176-185 `_open_issue_text`
- L188-206 `_create_issue`

Uses: CodeIndexParser, TriageParser
Used by: —
Loads: res://Core, res://Managers, res://Scenes, res://Skills, res://Tools, res://GDTest, res://Tools/line_godot_slop.py

