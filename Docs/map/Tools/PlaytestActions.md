<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestActions.gd` — `class_name PlaytestActions` extends `RefCounted`

`395` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure parser for a playtest action script: a list of things a player would do, which Tools/PlaytestRunner.gd then performs with real input events. Two forms are…

Sections: Constants · Public Methods · Private Methods

Constants:
- L31 `ACTIONS: PackedStringArray = [` — Every action a script may use, in the order the help text lists them.
- L37 `STEP_KEYS: PackedStringArray = [` — The keys a step object may carry. Anything else is a typo that would read as "unset", so it fails the parse instead.
- L42 `RECORD_DEFAULT_STRIDE: int = 3` — Frames between two captured PNGs of a `record` step when the step names no stride.
- L44 `RECORD_MAX_NAME: int = 40` — Longest `record` name: it becomes one directory under the output tree.
- L45 `RECORD_NAME_EXTRA: String = "._-"`
- L47 `TARGET_ACTIONS: PackedStringArray = [` — Actions that need a `target`.
- L50 `DRAG_ARROW: String = "->"`
- L51 `PNG_SUFFIX: String = ".png"`

Public API:
- L57-63 `static parse(text: String) -> Dictionary` — Parses an action script. Returns `{ok, steps, error}`: `steps` is only meaningful when `ok` is true, and `error` names the offending line or key.
- L67-68 `static ok(parsed: Dictionary) -> bool` — True when `parse()` accepted the script.
- L72-76 `static error_of(parsed: Dictionary) -> String` — Why the script was rejected, in one line.
- L80-90 `static steps_of(parsed: Dictionary) -> Array[Dictionary]` — The parsed steps, as typed dictionaries. Empty when `ok()` is false.
- L94-105 `static int_of(step: Dictionary, key: String) -> int` — An integer step field, coerced the way JSON needs (every JSON number parses as float).
- L109-117 `static delta_of(step: Dictionary) -> Vector2` — How far a gesture moves: `"dx,dy"` in the line form, or `{"x": dx, "y": dy}` in JSON.
- L122-123 `static ratio_of(step: Dictionary) -> float` — How far along its track a scrub goes: `"0.75"` in the line form, a number in JSON. The value is normalised, so a script says "about three quarters" rather than…
- L127-128 `static record_name_of(step: Dictionary) -> String` — The folder a `record` step writes its frames and trace into.
- L133-136 `static record_stride_of(step: Dictionary) -> int` — Frames between two captured PNGs. Every frame is still sampled into the trace, so a stride of 3 keeps every pop while spending a third of the images on a 90-fra…
- L142-143 `static watch_of(step: Dictionary) -> PackedStringArray` — What a `record` step follows: the same player-facing shorthands a gesture takes (`card:0`, `enemy:1`), so a trace names the thing the player saw rather than a n…
- L148-149 `static usage() -> String` — The whole supported grammar as one line, for `--help` and for the error a bad action gets.
- L154-164 `static validate(step: Dictionary) -> String` — Validates one step. Returns an empty string when the step is usable, otherwise the reason, which the caller attaches to the line or step number.

Private:
- L167-188 `_missing_field`
- L191-204 `_record_error`
- L207-217 `_is_safe_name`
- L220-227 `_is_name_char`
- L231-232 `_fail`
- L235-258 `_parse_json`
- L261-275 `_parse_lines`
- L278-303 `_parse_line`
- L306-310 `_parse_pair`
- L313-318 `_has_delta`
- L323-326 `_has_ratio`
- L329-336 `_number`
- L339-343 `_parse_drag`
- L346-364 `_parse_record`
- L367-368 `_word`
- L371-375 `_text`
- L378-393 `_text_list`

Uses: —
Used by: GDTest/PlaytestActionsTest.gd, Tools/PlaytestRecorder.gd, Tools/PlaytestRunner.gd
Loads: —

