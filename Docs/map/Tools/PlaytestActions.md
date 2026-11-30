<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestActions.gd` — `class_name PlaytestActions` extends `RefCounted`

`290` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure parser for a playtest action script: a list of things a player would do, which Tools/PlaytestRunner.gd then performs with real input events. Two forms are…

Sections: Constants · Public Methods · Private Methods

Constants:
- L31 `ACTIONS: PackedStringArray = [` — Every action a script may use, in the order the help text lists them.
- L37 `STEP_KEYS: PackedStringArray = [` — The keys a step object may carry. Anything else is a typo that would read as "unset", so it fails the parse instead.
- L41 `TARGET_ACTIONS: PackedStringArray = [` — Actions that need a `target`.
- L44 `DRAG_ARROW: String = "->"`
- L45 `PNG_SUFFIX: String = ".png"`

Public API:
- L51-57 `static parse(text: String) -> Dictionary` — Parses an action script. Returns `{ok, steps, error}`: `steps` is only meaningful when `ok` is true, and `error` names the offending line or key.
- L61-62 `static ok(parsed: Dictionary) -> bool` — True when `parse()` accepted the script.
- L66-70 `static error_of(parsed: Dictionary) -> String` — Why the script was rejected, in one line.
- L74-84 `static steps_of(parsed: Dictionary) -> Array[Dictionary]` — The parsed steps, as typed dictionaries. Empty when `ok()` is false.
- L88-99 `static int_of(step: Dictionary, key: String) -> int` — An integer step field, coerced the way JSON needs (every JSON number parses as float).
- L103-111 `static delta_of(step: Dictionary) -> Vector2` — How far a gesture moves: `"dx,dy"` in the line form, or `{"x": dx, "y": dy}` in JSON.
- L116-117 `static ratio_of(step: Dictionary) -> float` — How far along its track a scrub goes: `"0.75"` in the line form, a number in JSON. The value is normalised, so a script says "about three quarters" rather than…
- L122-123 `static usage() -> String` — The whole supported grammar as one line, for `--help` and for the error a bad action gets.
- L128-138 `static validate(step: Dictionary) -> String` — Validates one step. Returns an empty string when the step is usable, otherwise the reason, which the caller attaches to the line or step number.

Private:
- L142-161 `_missing_field`
- L165-166 `_fail`
- L169-192 `_parse_json`
- L195-209 `_parse_lines`
- L212-235 `_parse_line`
- L240-244 `_parse_pair`
- L247-252 `_has_delta`
- L257-260 `_has_ratio`
- L263-270 `_number`
- L273-277 `_parse_drag`
- L280-281 `_word`
- L284-288 `_text`

Uses: —
Used by: GDTest/PlaytestActionsTest.gd, Tools/PlaytestRunner.gd
Loads: —

