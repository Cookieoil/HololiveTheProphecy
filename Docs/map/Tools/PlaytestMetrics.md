<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestMetrics.gd` — `class_name PlaytestMetrics` extends `RefCounted`

`33` lines · [back to the map](../../CODEBASE_MAP.md)

> Runtime budget sampling shared by the UI playtest runner.

Sections: Constants · Public Methods

Constants:
- L6 `MAX_ORPHAN_NODES: int = 0`
- L7 `MAX_STATIC_MEMORY_MB: float = 512.0`
- L8 `BYTES_PER_MB: float = 1048576.0`

Public API:
- L14-21 `static sample() -> Dictionary[String, float]` — Samples orphan-node, node-count and static-memory runtime metrics.
- L25-31 `static breaches(metrics: Dictionary[String, float]) -> Array[String]` — Returns the budget keys whose sampled metric exceeds its limit.

Uses: —
Used by: GDTest/BattleSceneSoakTest.gd, GDTest/PlaytestMetricsTest.gd, Tools/PlaytestRunner.gd
Loads: —

