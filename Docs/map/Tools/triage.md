<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/triage.gd` extends `SceneTree`

`212` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L58-63 `_arg_value`
- L66-75 `_read_report`
- L78-86 `_collect_markers`
- L89-98 `_scan_dir`
- L101-108 `_scan_file`
- L113-122 `_ratchet_warnings`
- L125-140 `_print_summary`
- L143-153 `_write_json`
- L156-166 `_file_issues`
- L170-177 `_ensure_label`
- L180-189 `_open_issue_text`
- L192-210 `_create_issue`

Uses: CodeIndexParser, TriageParser
Used by: —
Loads: res://Core, res://Managers, res://Scenes, res://Skills, res://Tools, res://GDTest, res://Tools/line_godot_slop.py

