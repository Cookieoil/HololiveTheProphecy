class_name OneWayDoorReviewTest
extends GdUnitTestSuite
## Fixture tests for the reversibility axis of Tools/review_diff.gd: is a change a one-way
## door (it acts outside the repo, so a revert does not undo it) or a two-way door (a revert
## or a flag flip restores the old state)? The rules live in Tools/OneWayDoorClassifier.gd
## and are reached through DiffReviewParser.review(); each fixture is an inline unified diff,
## so the test never depends on the shape of the current branch.


func _review(fixture: String) -> Dictionary:
	return DiffReviewParser.review(fixture)


func _rules(result: Dictionary) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for section: String in ["blocking", "advisory"]:
		for raw: Variant in CodeIndexParser.dict_array(result, section):
			names.append(CodeIndexParser.dict_string(_dict(raw), "rule"))
	return names


func _tier(result: Dictionary) -> String:
	return CodeIndexParser.dict_string(_dict(result.get("reversibility")), "tier")


func _dict(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		var value: Dictionary = raw
		return value
	return {}


func _migration_fixture(statement: String) -> String:
	return "\n".join([
		"diff --git a/Server/supabase/migrations/099_thing.sql b/Server/supabase/migrations/099_thing.sql",
		"--- a/Server/supabase/migrations/099_thing.sql",
		"+++ b/Server/supabase/migrations/099_thing.sql",
		"@@ -1,1 +1,2 @@",
		" select 1;",
		"+%s" % statement,
		"",
	])


func _deploy_fixture() -> String:
	return "\n".join([
		"diff --git a/.github/workflows/deploy_server.yml b/.github/workflows/deploy_server.yml",
		"--- a/.github/workflows/deploy_server.yml",
		"+++ b/.github/workflows/deploy_server.yml",
		"@@ -1,1 +1,2 @@",
		" name: deploy",
		"+  run: supabase db push",
		"",
	])


func _leaf_fixture() -> String:
	return "\n".join([
		"diff --git a/Scenes/HUD/HudTooltip.gd b/Scenes/HUD/HudTooltip.gd",
		"--- a/Scenes/HUD/HudTooltip.gd",
		"+++ b/Scenes/HUD/HudTooltip.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tvar extra: int = 1",
		"",
	])


## A destructive migration cannot be undone by a revert - the rows are already gone - so it
## is a one-way door that asks for a human sign-off, whatever its blast radius.
func test_a_destructive_migration_is_a_one_way_door() -> void:
	var result: Dictionary = _review(_migration_fixture("drop table public.telemetry_events;"))
	assert_str(_tier(result)).is_equal("one_way")
	assert_bool(_rules(result).has("one_way_door")).is_true()
	assert_int(DiffReviewParser.exit_code(result)).is_equal(0)


## An additive migration rolls back with the commit, so it is a two-way door.
func test_an_additive_migration_is_a_two_way_door() -> void:
	var result: Dictionary = _review(_migration_fixture("alter table public.t add column extra int;"))
	assert_str(_tier(result)).is_equal("two_way")
	assert_bool(_rules(result).has("one_way_door")).is_false()


## A `--` note that mentions a destructive keyword is prose, not the statement that runs.
func test_a_sql_comment_naming_drop_is_not_a_door() -> void:
	var result: Dictionary = _review(_migration_fixture("-- never drop table here; add a column instead"))
	assert_str(_tier(result)).is_equal("two_way")


## A deploy workflow ships on merge, before any revert can run: a one-way door.
func test_a_deploy_workflow_is_a_one_way_door() -> void:
	var result: Dictionary = _review(_deploy_fixture())
	assert_str(_tier(result)).is_equal("one_way")
	assert_bool(_rules(result).has("one_way_door")).is_true()


## Removing a flag's `"enabled"` line takes its kill switch with it: only a code revert is
## left, so it is a one-way door.
func test_removing_a_feature_flag_is_a_one_way_door() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Data/json/features.json b/Data/json/features.json",
		"--- a/Data/json/features.json",
		"+++ b/Data/json/features.json",
		"@@ -1,4 +1,3 @@",
		" {",
		"   \"flags\": {",
		"-    \"old_flag\": {\"enabled\": true, \"description\": \"x\"}",
		"   }",
		"",
	])
	var result: Dictionary = _review(fixture)
	assert_str(_tier(result)).is_equal("one_way")
	assert_bool(_rules(result).has("one_way_door")).is_true()


## Moving the `"enabled"` line (a removed one paired with an added one) keeps the switch,
## so it is not a door.
func test_moving_a_feature_flag_line_keeps_the_switch() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Data/json/features.json b/Data/json/features.json",
		"--- a/Data/json/features.json",
		"+++ b/Data/json/features.json",
		"@@ -1,3 +1,3 @@",
		" {",
		"-  \"old_flag\": {\"enabled\": true, \"description\": \"x\"},",
		"+  \"old_flag\": {\"enabled\": false, \"description\": \"y\"},",
		" }",
		"",
	])
	assert_str(_tier(_review(fixture))).is_equal("two_way")


func test_the_report_names_the_one_way_door() -> void:
	var result: Dictionary = _review(_deploy_fixture())
	var markdown: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(markdown.contains("ONE-WAY DOOR")).is_true()
	assert_bool(markdown.contains("deploy_server.yml")).is_true()
	var text: String = DiffReviewFormatter.format_text(result)
	assert_bool(text.contains("reversibility: one_way")).is_true()
	var brief: String = DiffReviewFormatter.adversarial_section(result)
	assert_bool(brief.contains("ONE-WAY DOOR")).is_true()


func test_a_leaf_change_is_a_two_way_door() -> void:
	var result: Dictionary = _review(_leaf_fixture())
	assert_str(_tier(result)).is_equal("two_way")
	assert_bool(DiffReviewFormatter.format_markdown(result).contains("two-way door")).is_true()


## A test file under an external surface never runs in the deploy, so editing it does not
## change what a client talks to: a two-way door.
func test_a_test_file_under_an_external_surface_is_a_two_way_door() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Server/gateway/worker.test.ts b/Server/gateway/worker.test.ts",
		"--- a/Server/gateway/worker.test.ts",
		"+++ b/Server/gateway/worker.test.ts",
		"@@ -1,1 +1,2 @@",
		" test('x', () => {})",
		"+test('y', () => {})",
		"",
	])
	var result: Dictionary = _review(fixture)
	assert_str(_tier(result)).is_equal("two_way")
	assert_bool(_rules(result).has("one_way_door")).is_false()


## Removing flag A while adding flag B is still a door: A's kill switch is gone even though a
## different flag gained one.
func test_removing_one_flag_while_adding_another_is_still_a_door() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Data/json/features.json b/Data/json/features.json",
		"--- a/Data/json/features.json",
		"+++ b/Data/json/features.json",
		"@@ -1,4 +1,4 @@",
		" {",
		"   \"flags\": {",
		"-    \"old_flag\": {\"enabled\": true, \"description\": \"x\"},",
		"+    \"new_flag\": {\"enabled\": true, \"description\": \"y\"}",
		"   }",
		"",
	])
	var result: Dictionary = _review(fixture)
	assert_str(_tier(result)).is_equal("one_way")
	assert_bool(_rules(result).has("one_way_door")).is_true()
