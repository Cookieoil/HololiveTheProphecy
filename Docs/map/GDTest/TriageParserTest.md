<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TriageParserTest.gd` — `class_name TriageParserTest` extends `GdUnitTestSuite`

`191` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the task-intake rules (Tools/TriageParser.gd): every threshold, the ordering, the per-kind cap and the issue marker that makes filing idempotent.

Public API:
- L44-50 `test_every_signal_produces_its_task() -> void`
- L53-62 `test_the_evidence_carries_the_numbers_and_the_seeds() -> void`
- L65-69 `test_a_rarely_offered_skill_is_below_the_sample_floor() -> void`
- L72-76 `test_a_well_picked_skill_is_not_reported() -> void`
- L79-89 `test_a_nearly_unused_ally_is_reported_and_sorts_first() -> void`
- L92-96 `test_a_lift_inside_the_band_is_not_reported() -> void`
- L99-108 `test_an_abandon_spike_is_one_task() -> void`
- L111-115 `test_a_flag_with_too_few_runs_is_left_alone() -> void`
- L118-125 `test_a_marker_becomes_a_task() -> void`
- L128-135 `test_a_ratchet_warning_becomes_a_task() -> void`
- L138-148 `test_the_issue_marker_is_stable_and_embedded_in_the_body() -> void`
- L151-156 `test_the_per_kind_cap_holds() -> void`
- L159-173 `test_the_list_is_ordered_by_severity_then_name() -> void`
- L176-177 `test_an_empty_report_produces_nothing() -> void`
- L181-190 `test_only_a_real_marker_counts() -> void` — A leftover marker opens its comment; prose that merely mentions one is not a task.

Private:
- L6-10 `_kinds`
- L13-17 `_first_of`
- L20-41 `_report`

Uses: CodeIndexParser, TriageParser
Used by: —
Loads: —

