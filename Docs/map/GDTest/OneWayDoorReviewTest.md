<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/OneWayDoorReviewTest.gd` — `class_name OneWayDoorReviewTest` extends `GdUnitTestSuite`

`186` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the reversibility axis of Tools/review_diff.gd: is a change a one-way door (it acts outside the repo, so a revert does not undo it) or a two-w…

Public API:
- L71-75 `test_a_destructive_migration_is_a_one_way_door() -> void` — A destructive migration cannot be undone by a revert - the rows are already gone - so it is a one-way door that asks for a human sign-off, whatever its blast ra…
- L79-82 `test_an_additive_migration_is_a_two_way_door() -> void` — An additive migration rolls back with the commit, so it is a two-way door.
- L86-88 `test_a_sql_comment_naming_drop_is_not_a_door() -> void` — A `--` note that mentions a destructive keyword is prose, not the statement that runs.
- L92-95 `test_a_deploy_workflow_is_a_one_way_door() -> void` — A deploy workflow ships on merge, before any revert can run: a one-way door.
- L100-114 `test_removing_a_feature_flag_is_a_one_way_door() -> void` — Removing a flag's `"enabled"` line takes its kill switch with it: only a code revert is left, so it is a one-way door.
- L119-131 `test_moving_a_feature_flag_line_keeps_the_switch() -> void` — Moving the `"enabled"` line (a removed one paired with an added one) keeps the switch, so it is not a door.
- L134-142 `test_the_report_names_the_one_way_door() -> void`
- L145-148 `test_a_leaf_change_is_a_two_way_door() -> void`
- L153-165 `test_a_test_file_under_an_external_surface_is_a_two_way_door() -> void` — A test file under an external surface never runs in the deploy, so editing it does not change what a client talks to: a two-way door.
- L170-185 `test_removing_one_flag_while_adding_another_is_still_a_door() -> void` — Removing flag A while adding flag B is still a door: A's kill switch is gone even though a different flag gained one.

Private:
- L10-11 `_review`
- L14-19 `_rules`
- L22-23 `_tier`
- L26-30 `_dict`
- L33-42 `_migration_fixture`
- L45-54 `_deploy_fixture`
- L57-66 `_leaf_fixture`

Uses: CodeIndexParser, DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: —

