<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestActions.gd` — `class_name PlaytestActions` extends `RefCounted`

`287` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure parser for a playtest action script: a list of things a player would do, which Tools/PlaytestRunner.gd then performs with real input events. Two forms are…

Sections: Constants · Public Methods · Private Methods

Constants:
- L28 `ACTIONS: PackedStringArray = [` — Every action a script may use, in the order the help text lists them.
- L34 `STEP_KEYS: PackedStringArray = [` — The keys a step object may carry. Anything else is a typo that would read as "unset", so it fails the parse instead.
- L38 `TARGET_ACTIONS: PackedStringArray = [` — Actions that need a `target`.
- L41 `DRAG_ARROW: String = "->"`
- L42 `PNG_SUFFIX: String = ".png"`

Public API:
- L48-54 `static parse(text: String) -> Dictionary` — Parses an action script. Returns `{ok, steps, error}`: `steps` is only meaningful when `ok` is true, and `error` names the offending line or key.
- L58-59 `static ok(parsed: Dictionary) -> bool` — True when `parse()` accepted the script.
- L63-67 `static error_of(parsed: Dictionary) -> String` — Why the script was rejected, in one line.
- L71-81 `static steps_of(parsed: Dictionary) -> Array[Dictionary]` — The parsed steps, as typed dictionaries. Empty when `ok()` is false.
- L85-96 `static int_of(step: Dictionary, key: String) -> int` — An integer step field, coerced the way JSON needs (every JSON number parses as float).
- L100-108 `static delta_of(step: Dictionary) -> Vector2` — How far a gesture moves: `"dx,dy"` in the line form, or `{"x": dx, "y": dy}` in JSON.
- L113-114 `static ratio_of(step: Dictionary) -> float` — How far along its track a scrub goes: `"0.75"` in the line form, a number in JSON. The value is normalised, so a script says "about three quarters" rather than…
- L119-120 `static usage() -> String` — The whole supported grammar as one line, for `--help` and for the error a bad action gets.
- L125-135 `static validate(step: Dictionary) -> String` — Validates one step. Returns an empty string when the step is usable, otherwise the reason, which the caller attaches to the line or step number.

Private:
- L139-158 `_missing_field`
- L162-163 `_fail`
- L166-189 `_parse_json`
- L192-206 `_parse_lines`
- L209-232 `_parse_line`
- L237-241 `_parse_pair`
- L244-249 `_has_delta`
- L254-257 `_has_ratio`
- L260-267 `_number`
- L270-274 `_parse_drag`
- L277-278 `_word`
- L281-285 `_text`

Uses: —
Used by: GDTest/PlaytestActionsTest.gd, Tools/PlaytestRunner.gd
Loads: —

