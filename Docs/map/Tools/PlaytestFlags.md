<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestFlags.gd` — `class_name PlaytestFlags` extends `RefCounted`

`95` lines · [back to the map](../../CODEBASE_MAP.md)

> Merges a runner's `--flag name=true\|false` arguments into a playtest's flag overrides. A capture has to be able to A/B a staged feature - the parallax stage, a…

Sections: Constants · Public Methods · Private Methods

Constants:
- L18 `ARG: String = "--flag"` — The runner argument these values follow.
- L20 `TRUE_WORDS: PackedStringArray = ["true", "1", "on", "yes"]` — Words a value may use, so `--flag x=yes` and `--flag x=true` mean one thing.
- L21 `FALSE_WORDS: PackedStringArray = ["false", "0", "off", "no"]`
- L22 `ASSIGNMENT: String = "="`

Public API:
- L31-39 `static apply(overrides: Dictionary, args: PackedStringArray) -> PackedStringArray` — Reads every `--flag` in `args` into `overrides`, answering the problems it found. One value per argument, spelled `name=true\|false`. A malformed one is reported…
- L49-55 `static defer_to_kill_switch(overrides: Dictionary, definitions: Dictionary) -> Dictionary` — Drops the overrides that would force on a flag the registry switches off for every run: a parked feature is a decision, and forcing one back on makes a capture…

Private:
- L59-71 `_apply_one`
- L73-77 `_forces_on`
- L80-93 `_is_flag_name`

Uses: FeatureFlags
Used by: GDTest/PlaytestFlagsTest.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

