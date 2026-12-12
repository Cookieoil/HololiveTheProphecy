<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestFlags.gd` — `class_name PlaytestFlags` extends `RefCounted`

`72` lines · [back to the map](../../CODEBASE_MAP.md)

> Merges a runner's `--flag name=true\|false` arguments into a playtest's flag overrides. A capture has to be able to A/B a staged feature - the parallax stage, a…

Sections: Constants · Public Methods · Private Methods

Constants:
- L15 `ARG: String = "--flag"` — The runner argument these values follow.
- L17 `TRUE_WORDS: PackedStringArray = ["true", "1", "on", "yes"]` — Words a value may use, so `--flag x=yes` and `--flag x=true` mean one thing.
- L18 `FALSE_WORDS: PackedStringArray = ["false", "0", "off", "no"]`
- L19 `ASSIGNMENT: String = "="`

Public API:
- L28-36 `static apply(overrides: Dictionary, args: PackedStringArray) -> PackedStringArray` — Reads every `--flag` in `args` into `overrides`, answering the problems it found. One value per argument, spelled `name=true\|false`. A malformed one is reported…

Private:
- L40-52 `_apply_one`
- L57-70 `_is_flag_name`

Uses: —
Used by: GDTest/PlaytestFlagsTest.gd, Tools/PlaytestRunner.gd
Loads: —

