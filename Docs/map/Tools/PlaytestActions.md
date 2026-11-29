<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestActions.gd` — `class_name PlaytestActions` extends `RefCounted`

`262` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure parser for a playtest action script: a list of things a player would do, which Tools/PlaytestRunner.gd then performs with real input events. Two forms are…

Sections: Constants · Public Methods · Private Methods

Constants:
- L25 `ACTIONS: PackedStringArray = [` — Every action a script may use, in the order the help text lists them.
- L31 `STEP_KEYS: PackedStringArray = [` — The keys a step object may carry. Anything else is a typo that would read as "unset", so it fails the parse instead.
- L35 `TARGET_ACTIONS: PackedStringArray` — Actions that need a `target`.
- L36 `DRAG_ARROW: String = "->"`
- L37 `PNG_SUFFIX: String = ".png"`

Public API:
- L43-49 `static parse(text: String) -> Dictionary` — Parses an action script. Returns `{ok, steps, error}`: `steps` is only meaningful when `ok` is true, and `error` names the offending line or key.
- L53-54 `static ok(parsed: Dictionary) -> bool` — True when `parse()` accepted the script.
- L58-62 `static error_of(parsed: Dictionary) -> String` — Why the script was rejected, in one line.
- L66-76 `static steps_of(parsed: Dictionary) -> Array[Dictionary]` — The parsed steps, as typed dictionaries. Empty when `ok()` is false.
- L80-91 `static int_of(step: Dictionary, key: String) -> int` — An integer step field, coerced the way JSON needs (every JSON number parses as float).
- L95-103 `static delta_of(step: Dictionary) -> Vector2` — How far a gesture moves: `"dx,dy"` in the line form, or `{"x": dx, "y": dy}` in JSON.
- L108-109 `static usage() -> String` — The whole supported grammar as one line, for `--help` and for the error a bad action gets.
- L114-124 `static validate(step: Dictionary) -> String` — Validates one step. Returns an empty string when the step is usable, otherwise the reason, which the caller attaches to the line or step number.

Private:
- L128-145 `_missing_field`
- L149-150 `_fail`
- L153-176 `_parse_json`
- L179-193 `_parse_lines`
- L196-217 `_parse_line`
- L220-224 `_parse_drag_by`
- L227-232 `_has_delta`
- L235-242 `_number`
- L245-249 `_parse_drag`
- L252-253 `_word`
- L256-260 `_text`

Uses: —
Used by: GDTest/PlaytestActionsTest.gd, Tools/PlaytestRunner.gd
Loads: —

