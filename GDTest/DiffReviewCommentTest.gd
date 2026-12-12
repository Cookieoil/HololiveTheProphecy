class_name DiffReviewCommentTest
extends GdUnitTestSuite
## Fixture tests for the comment-hygiene rule in Tools/DiffReviewParser.gd: the shapes that
## always rot, reported on the exact added line (`junk_comment`).
##
## Split out of GDTest/DiffReviewTest.gd, which was already at the repository's 900-line
## file ceiling - the ceiling only ever goes down, so the answer there is to split the
## suite rather than grow it. These cases are one rule of their own, not another parsing
## case, which makes them the natural half to move.

func _rules(result: Dictionary) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for section: String in ["blocking", "advisory"]:
		for raw: Variant in CodeIndexParser.dict_array(result, section):
			if not (raw is Dictionary):
				continue
			var finding: Dictionary = raw
			names.append(CodeIndexParser.dict_string(finding, "rule"))
	return names


func _where(result: Dictionary, rule: String) -> String:
	for section: String in ["blocking", "advisory"]:
		for raw: Variant in CodeIndexParser.dict_array(result, section):
			if not (raw is Dictionary):
				continue
			var finding: Dictionary = raw
			if CodeIndexParser.dict_string(finding, "rule") == rule:
				return CodeIndexParser.dict_string(finding, "where")
	return ""


func _review(fixture: String, strict: bool = false) -> Dictionary:
	return DiffReviewParser.review(fixture, {"strict": strict})


# A diff that adds `added` to one script, with `previous_line` as the line above it.
func _comment_fixture(added: String, previous_line: String = " pass") -> String:
	return "\n".join([
		"diff --git a/Scenes/Thing.gd b/Scenes/Thing.gd",
		"--- a/Scenes/Thing.gd",
		"+++ b/Scenes/Thing.gd",
		"@@ -10,1 +10,2 @@",
		previous_line,
		"+" + added,
		"",
	])


func test_junk_comments_are_flagged_on_the_added_line() -> void:
	var banner: Dictionary = _review(_comment_fixture("# === Glow === "))
	assert_bool(_rules(banner).has("junk_comment")).is_true()
	assert_str(_where(banner, "junk_comment")).is_equal("Scenes/Thing.gd:11")
	assert_bool(_rules(_review(_comment_fixture("# --- Helpers ---"))).has("junk_comment")).is_true()
	assert_bool(_rules(_review(_comment_fixture("## @author Someone"))).has("junk_comment")).is_true()
	assert_bool(_rules(_review(_comment_fixture("# CardUI.gd"))).has("junk_comment")).is_true()
	assert_bool(_rules(_review(_comment_fixture("# temporary workaround for the race"))).has("junk_comment")).is_true()
	assert_bool(_rules(_review(_comment_fixture("# var unused: int = 1"))).has("junk_comment")).is_true()
	assert_bool(_rules(_review(_comment_fixture("# Base message: \"Goblin deals 5 damage\""))).has("junk_comment")).is_true()
	assert_bool(_rules(_review(_comment_fixture("# a lethal turn never reaches Step 8"))).has("junk_comment")).is_true()
	assert_bool(_rules(_review(_comment_fixture("# Steps 1-3: intents, resets, draw"))).has("junk_comment")).is_true()


## A `#` line that states a real constraint is the point of the rule, not a victim of it.
func test_a_why_comment_is_not_junk() -> void:
	assert_bool(_rules(_review(_comment_fixture("# The engine fires `changed` twice, so ignore the echo."))).has("junk_comment")).is_false()
	assert_bool(_rules(_review(_comment_fixture("value_cap: int = -1 # -1 = no cap"))).has("junk_comment")).is_false()
	assert_bool(_rules(_review(_comment_fixture("#region Constants"))).has("junk_comment")).is_false()
	assert_bool(_rules(_review(_comment_fixture("## A public contract."))).has("junk_comment")).is_false()
	assert_bool(_rules(_review(_comment_fixture("# The step size is the die's sides."))).has("junk_comment")).is_false()


## The generator drops a private function's doc, so publishing one is writing to /dev/null.
func test_a_doc_block_on_a_private_declaration_is_flagged() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Scenes/Thing.gd b/Scenes/Thing.gd",
		"--- a/Scenes/Thing.gd",
		"+++ b/Scenes/Thing.gd",
		"@@ -10,1 +10,3 @@",
		" pass",
		"+## Reads the thing.",
		"+func _read_thing() -> void:",
		"",
	])
	assert_bool(_rules(_review(fixture)).has("junk_comment")).is_true()
	var public_fixture: String = "\n".join([
		"diff --git a/Scenes/Thing.gd b/Scenes/Thing.gd",
		"--- a/Scenes/Thing.gd",
		"+++ b/Scenes/Thing.gd",
		"@@ -10,1 +10,3 @@",
		" pass",
		"+## Reads the thing.",
		"+func read_thing() -> void:",
		"",
	])
	assert_bool(_rules(_review(public_fixture)).has("junk_comment")).is_false()


## A fixture that feeds the parser a comment-shaped *string* is data, not a comment.
func test_a_comment_inside_a_string_literal_is_not_flagged() -> void:
	var fixture: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tvar line: String = \"# === banner ===\"",
		"",
	])
	assert_bool(_rules(_review(fixture)).has("junk_comment")).is_false()


func test_junk_comment_is_advisory_until_strict() -> void:
	var advisory: Dictionary = _review(_comment_fixture("# === Glow ==="))
	assert_int(DiffReviewParser.exit_code(advisory)).is_equal(0)
	var strict: Dictionary = _review(_comment_fixture("# === Glow ==="), true)
	assert_int(DiffReviewParser.exit_code(strict)).is_equal(1)
	assert_bool(_rules(strict).has("junk_comment")).is_true()