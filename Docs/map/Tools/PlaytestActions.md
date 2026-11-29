<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestActions.gd` — `class_name PlaytestActions` extends `RefCounted`

`289` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure parser for a playtest action script: a list of things a player would do, which Tools/PlaytestRunner.gd then performs with real input events. Two forms are…

Sections: Constants · Public Methods · Private Methods

Constants:
- L30 `ACTIONS: PackedStringArray = [` — Every action a script may use, in the order the help text lists them.
- L36 `STEP_KEYS: PackedStringArray = [` — The keys a step object may carry. Anything else is a typo that would read as "unset", so it fails the parse instead.
- L40 `TARGET_ACTIONS: PackedStringArray = [` — Actions that need a `target`.
- L43 `DRAG_ARROW: String = "->"`
- L44 `PNG_SUFFIX: String = ".png"`

Public API:
- L50-56 `static parse(text: String) -> Dictionary` — Parses an action script. Returns `{ok, steps, error}`: `steps` is only meaningful when `ok` is true, and `error` names the offending line or key.
- L60-61 `static ok(parsed: Dictionary) -> bool` — True when `parse()` accepted the script.
- L65-69 `static error_of(parsed: Dictionary) -> String` — Why the script was rejected, in one line.
- L73-83 `static steps_of(parsed: Dictionary) -> Array[Dictionary]` — The parsed steps, as typed dictionaries. Empty when `ok()` is false.
- L87-98 `static int_of(step: Dictionary, key: String) -> int` — An integer step field, coerced the way JSON needs (every JSON number parses as float).
- L102-110 `static delta_of(step: Dictionary) -> Vector2` — How far a gesture moves: `"dx,dy"` in the line form, or `{"x": dx, "y": dy}` in JSON.
- L115-116 `static ratio_of(step: Dictionary) -> float` — How far along its track a scrub goes: `"0.75"` in the line form, a number in JSON. The value is normalised, so a script says "about three quarters" rather than…
- L121-122 `static usage() -> String` — The whole supported grammar as one line, for `--help` and for the error a bad action gets.
- L127-137 `static validate(step: Dictionary) -> String` — Validates one step. Returns an empty string when the step is usable, otherwise the reason, which the caller attaches to the line or step number.

Private:
- L141-160 `_missing_field`
- L164-165 `_fail`
- L168-191 `_parse_json`
- L194-208 `_parse_lines`
- L211-234 `_parse_line`
- L239-243 `_parse_pair`
- L246-251 `_has_delta`
- L256-259 `_has_ratio`
- L262-269 `_number`
- L272-276 `_parse_drag`
- L279-280 `_word`
- L283-287 `_text`

Uses: —
Used by: GDTest/PlaytestActionsTest.gd, Tools/PlaytestRunner.gd
Loads: —

