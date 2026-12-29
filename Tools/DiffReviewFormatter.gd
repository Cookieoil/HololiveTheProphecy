class_name DiffReviewFormatter
extends RefCounted
## Rendering layer behind Tools/review_diff.gd.
##
## Turns the plain Dictionary that Tools/DiffReviewParser.gd produces into the markdown
## pull-request comment, the terminal report and the context-isolated brief for a fresh
## reviewer. It lives in its own file so the rule layer stays inside the anti-slop
## file-size ceiling (Tools/line_godot_slop.py) and so rewording the report never touches
## a rule.
##
## Pure on purpose: a Dictionary in, a String out, no file system. That keeps the report
## unit-testable against the same fixtures the rules use.

#region Constants
## Cap the report: the point is to lower review cost, not add to it.
const MAX_REPORTED_FINDINGS: int = 30
## Areas whose change moves pixels. Every headless gate uses the dummy renderer, which
## rasterises nothing, so a review that touches one of these needs the rendered snapshot
## as its proof rather than just a green gate.
const UI_PREFIXES: Array[String] = ["Scenes/", "Shaders/"]
## Paths that *are* the guardrails: the CI pipeline and hooks, the script behind each
## gate the runbook lists (`.agents/runbooks/gates.md`), the second-pass rules and the
## two sweeps that run them. A change here can make every other check green by weakening
## the check itself, so the owner summary names it instead of leaving it in the `low`
## tier where "the gates are the reviewer"; the owner-summary suite fails if an entry
## stops resolving, so a rename cannot drop a gate out of the callout.
const SAFETY_GATE_PREFIXES: Array[String] = [".github/workflows/", ".githooks/"]
const SAFETY_GATE_FILES: Array[String] = [
	"Tools/validate_gameData.gd",
	"Tools/check_scripts.gd",
	"Tools/check_navigation.gd",
	"Tools/gen_code_index.gd",
	"Tools/line_godot_slop.py",
	"Tools/slop_baseline.json",
	"Tools/arch_lint.py",
	"Tools/pwsh_lint.py",
	"Tools/ruff.toml",
	"Tools/audit_entropy.py",
	"Tools/extract_localization.py",
	"Tools/validate_localization.py",
	"Tools/simulate_runs.gd",
	"Server/supabase/tests/migrations_test.sql",
	"Tools/PlaytestRunner.gd",
	"Tools/UiInteractionDriver.gd",
	"Tools/doc_links.py",
	"Tools/DiffReviewParser.gd",
	"Tools/DiffReviewFormatter.gd",
	"Tools/WeakenedAssertionRule.gd",
	"Tools/TrivialAssertionRule.gd",
	"Tools/ShallowSliceRule.gd",
	"Tools/clone_check.py",
	"Tools/mutate_diff.py",
	"Tools/UiLayoutAudit.gd",
	"Tools/review_diff.gd",
	"Tools/fresh_review.py",
	"Tools/preflight.ps1",
	"Tools/verify_done.ps1",
]
## The adversarial pass attacks invariants the linter cannot see. Style, typing and naming
## conventions are deliberately absent: the gates own them, so re-raising them only adds
## noise and buries the one thing that matters. Domain vocabulary is the exception - it is
## checked against GLOSSARY.md, because no gate can see a synonym.
const ADVERSARIAL_QUESTIONS: Array[String] = [
	"Does a new path mutate `GameState` / `Unit` outside a method whose result a UI reacts to?",
	"Can the change make a run non-deterministic (a global RNG, `Time`, or an ordering a fixed `run_seed` no longer pins)?",
	"With the feature flag OFF, is the previous behaviour unchanged — not merely 'still works'?",
	"Can a signal be emitted twice, or after the node is freed, on the new path?",
	"Does it move a turn / action / Moxie invariant without a test that would catch the regression?",
	"Does it add a test that cannot fail (no assertion, or an assertion on a constant)?",
	"Does the change do more than the originating issue asked (scope creep), or leave part of it unimplemented?",
	"Does it introduce a domain concept that `GLOSSARY.md` already names differently?",
]
#endregion

#region Public Methods
## Compact markdown for a pull-request comment: the blast radius first (how deep a reader
## has to go), then a summary line and one table row per finding, so the whole review
## fits in a screenful.
static func format_markdown(result: Dictionary) -> String:
	var stats: Dictionary = _dict(result.get("stats"))
	var out: PackedStringArray = PackedStringArray()
	out.append("### Second-pass review")
	out.append("")
	out.append_array(_solo_owner_section(result))
	out.append_array(_radius_section(result))
	out.append("%d file(s) changed, +%d / -%d lines." % [
		CodeIndexParser.dict_int(stats, "file_count"),
		CodeIndexParser.dict_int(stats, "added"),
		CodeIndexParser.dict_int(stats, "removed"),
	])
	out.append("")
	out.append("| area | files |")
	out.append("| --- | --- |")
	for area: String in ["game", "tests", "tools", "data", "docs", DiffReviewParser.AREA_VENDORED, "other"]:
		out.append("| %s | %d |" % [area, CodeIndexParser.dict_int(stats, area)])
	out.append("")
	out.append_array(_markdown_section("Blocking", CodeIndexParser.dict_array(result, "blocking")))
	out.append_array(_markdown_section("Review-worthy", CodeIndexParser.dict_array(result, "advisory")))
	return "\n".join(out).strip_edges() + "\n"


## Plain text for a terminal run, led by the same blast-radius line so a local run and
## the pull-request comment agree on how deep the review has to go.
static func format_text(result: Dictionary) -> String:
	var out: PackedStringArray = PackedStringArray()
	out.append_array(_solo_owner_lines(result))
	out.append_array(_radius_lines(result))
	var listed: int = 0
	var total: int = 0
	for section: String in ["blocking", "advisory"]:
		var findings: Array = CodeIndexParser.dict_array(result, section)
		total += findings.size()
		for raw: Variant in _capped(findings):
			var finding: Dictionary = _dict(raw)
			listed += 1
			out.append("[%s] %s  %s  %s" % [
				section,
				CodeIndexParser.dict_string(finding, "rule"),
				CodeIndexParser.dict_string(finding, "where"),
				CodeIndexParser.dict_string(finding, "detail"),
			])
	if total == 0:
		out.append("No review-worthy findings.")
	elif total > listed:
		out.append("... and %d more finding(s) hidden." % [total - listed])
	return "\n".join(out) + "\n"


## The context-isolated brief for a *fresh* reviewer. An agent that wrote a change carries
## its whole authoring conversation, so it defends the shortcuts it took; the remedy is to
## hand a new reviewer only the diff, the touched scripts' public API and the invariants
## below, and to ask it to break the change. Style is excluded on purpose - the compiler
## and the linter already own it.
##
## `collapsible` wraps the markdown in `<details>`, so the pull-request comment stays a
## screenful while the brief is one click away for whoever reviews next.
static func adversarial_section(result: Dictionary, collapsible: bool = false) -> String:
	var out: PackedStringArray = PackedStringArray()
	if collapsible:
		out.append("<details><summary>Adversarial review brief (context-isolated)</summary>")
		out.append("")
	out.append("#### Adversarial review (context-isolated)")
	out.append("")
	out.append("Feed a **fresh** reviewer only this report, the diff, those `Docs/map/` pages, `AGENTS.md` and `GLOSSARY.md`.")
	out.append("It must not see the authoring conversation: ask it to break the change, not to defend it.")
	out.append("Read `.agents/standards/review.md` and keep the two axes apart - **Standards** (does the diff follow")
	out.append("the repo's rules and the ADRs?) and **Spec** (does it match the originating issue, with no scope")
	out.append("creep?) - so one axis cannot mask the other.")
	out.append("")
	var trunk: PackedStringArray = CodeIndexParser.dict_string_array(result, "trunk_paths")
	if trunk.is_empty():
		out.append("Deep context: none (leaf-only change).")
	else:
		out.append("Deep context (read these in full): " + ", ".join(trunk))
	out.append("")
	var rev: Dictionary = _dict(result.get("reversibility"))
	if CodeIndexParser.dict_string(rev, "tier") == OneWayDoorClassifier.ONE_WAY_DOOR:
		out.append("Reversibility: ONE-WAY DOOR — this change acts outside the repo, so a revert does not undo it. A human signs off before it ships: " + "; ".join(_reason_strings(rev)))
	else:
		out.append("Reversibility: two-way door — a revert or a flag flip restores the old state.")
	out.append("")
	out.append("Attack these invariants:")
	for question: String in ADVERSARIAL_QUESTIONS:
		out.append("- " + question)
	if collapsible:
		out.append("")
		out.append("</details>")
	return "\n".join(out)


## True when a change moved pixels: a headless run uses the dummy renderer and rasterises
## nothing, so a scene or a shader needs `reports/ui-snapshots/` for proof.
static func needs_ui_proof(changed: PackedStringArray) -> bool:
	for path_value: String in changed:
		for prefix: String in UI_PREFIXES:
			if path_value.begins_with(prefix):
				return true
	return false
#endregion

#region Private Methods
static func _solo_owner_lines(result: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	out.append("solo_verdict: %s" % _solo_verdict(result))
	out.append("solo_gates: %s" % _solo_gate_state(result))
	out.append("solo_undo: %s" % _solo_undo(result))
	return out


static func _solo_owner_section(result: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	out.append("**Plain-English owner check: %s**" % _solo_verdict(result))
	out.append("- Tests weakened or missing an assertion: %s" % _solo_test_line(result))
	out.append("- Screen or shader changed: %s" % _solo_ui_line(result))
	out.append("- Safety gates changed: %s" % _solo_gate_line(result))
	out.append("- Undo if you dislike it: %s" % _solo_undo(result))
	out.append("")
	return out


static func _solo_verdict(result: Dictionary) -> String:
	if not CodeIndexParser.dict_array(result, "blocking").is_empty():
		return "FIX BEFORE MERGE — a blocking rule failed"
	if _is_one_way(result):
		return "STOP — irreversible, needs a backup and a human decision"
	var radius: String = CodeIndexParser.dict_string(result, "blast_radius")
	if radius == DiffReviewParser.RADIUS_HIGH:
		return "FRESH AI REVIEW REQUIRED — high-impact code"
	if _has_safety_gate_change(result):
		return "GATE CHANGE — a check that guards the repo was edited; get a fresh AI review before merging"
	if radius == DiffReviewParser.RADIUS_MEDIUM:
		return "LEAF CHANGE — safe when CI is green; play it in Godot if a screen changed"
	return "LOW RISK — CI is the reviewer"


static func _solo_gate_line(result: Dictionary) -> String:
	if _has_safety_gate_change(result):
		return "yes — a check that guards the repo was edited; confirm the fresh AI review says no rule was weakened"
	return "no — no CI workflow, hook or repo check was touched"


static func _solo_gate_state(result: Dictionary) -> String:
	return "changed" if _has_safety_gate_change(result) else "unchanged"


static func _has_safety_gate_change(result: Dictionary) -> bool:
	for path_value: String in CodeIndexParser.dict_string_array(result, "changed_paths"):
		if SAFETY_GATE_FILES.has(path_value):
			return true
		for prefix: String in SAFETY_GATE_PREFIXES:
			if path_value.begins_with(prefix):
				return true
	return false


static func _solo_test_line(result: Dictionary) -> String:
	if _has_rule(result, "weakened_assertion") or _has_rule(result, "assertionless_test"):
		return "yes — a test was weakened or has no assertion; do not merge until fixed"
	if _has_rule(result, "synthetic_ui_bypass"):
		return "yes — a test fakes a click instead of pushing real input; do not merge until fixed"
	return "no test weakening detected by the reviewer"


static func _solo_ui_line(result: Dictionary) -> String:
	if needs_ui_proof(CodeIndexParser.dict_string_array(result, "changed_paths")):
		return "yes — run the game and try the feature yourself; CI attaches snapshots and playtest"
	return "no — no Scenes/ or Shaders/ file changed"


static func _solo_undo(result: Dictionary) -> String:
	if _is_one_way(result):
		return "not a simple revert — it acts outside the repo, so confirm a backup first"
	if CodeIndexParser.dict_bool(result, "feature_gated"):
		return "flip the staged flag to `enabled: false` (one JSON edit)"
	return "`git revert` the merge commit (two-way door)"


static func _is_one_way(result: Dictionary) -> bool:
	var rev: Dictionary = _dict(result.get("reversibility"))
	return CodeIndexParser.dict_string(rev, "tier") == OneWayDoorClassifier.ONE_WAY_DOOR


static func _has_rule(result: Dictionary, rule: String) -> bool:
	for section: String in ["blocking", "advisory"]:
		for raw: Variant in CodeIndexParser.dict_array(result, section):
			var finding: Dictionary = _dict(raw)
			if CodeIndexParser.dict_string(finding, "rule") == rule:
				return true
	return false


static func _radius_section(result: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var radius: String = CodeIndexParser.dict_string(result, "blast_radius")
	out.append("**Blast radius: %s** — %s" % [radius.to_upper(), _radius_hint(radius)])
	var trunk: PackedStringArray = CodeIndexParser.dict_string_array(result, "trunk_paths")
	if not trunk.is_empty():
		out.append("")
		out.append("Trunk (read line by line): " + ", ".join(trunk))
	out.append("")
	out.append(_gate_line(CodeIndexParser.dict_bool(result, "feature_gated")))
	out.append(_reversibility_markdown(result))
	if needs_ui_proof(CodeIndexParser.dict_string_array(result, "changed_paths")):
		out.append("Visual proof: required — `Scenes/`/`Shaders/` changed, so check `reports/ui-snapshots/` (`pwsh -File Tools/preflight.ps1 -Snapshots`).")
		out.append("Interaction proof: required — a snapshot cannot show a click that never lands; play it with `pwsh -File Tools/preflight.ps1 -Playtest` and paste the step list from `reports/ui-playtest/manifest.json`.")
	out.append("")
	return out


static func _radius_lines(result: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	out.append("blast_radius: %s  trunk: %d file(s)  feature_gate: %s" % [
		CodeIndexParser.dict_string(result, "blast_radius"),
		CodeIndexParser.dict_string_array(result, "trunk_paths").size(),
		str(CodeIndexParser.dict_bool(result, "feature_gated")),
	])
	out.append(_reversibility_text(result))

	if needs_ui_proof(CodeIndexParser.dict_string_array(result, "changed_paths")):
		out.append("visual_proof: required (Scenes/ or Shaders/ changed; see reports/ui-snapshots/)")
		out.append("interaction_proof: required (Scenes/ or Shaders/ changed; see reports/ui-playtest/manifest.json)")
	return out


static func _gate_line(feature_gated: bool) -> String:
	if feature_gated:
		return "Feature gate: present — the change is behind (or is) a staged flag, so a rollback is one JSON edit."
	return "Feature gate: none — nothing to kill-switch; the change is live as soon as it merges."


static func _reversibility_markdown(result: Dictionary) -> String:
	var rev: Dictionary = _dict(result.get("reversibility"))
	if CodeIndexParser.dict_string(rev, "tier") != OneWayDoorClassifier.ONE_WAY_DOOR:
		return "Reversibility: two-way door — a revert or a flag flip restores the old state."
	var detail: String = "; ".join(_reason_strings(rev))
	return "**Reversibility: ONE-WAY DOOR** — human sign-off required; reverting the commit does not undo it. %s" % detail


static func _reversibility_text(result: Dictionary) -> String:
	var rev: Dictionary = _dict(result.get("reversibility"))
	if CodeIndexParser.dict_string(rev, "tier") != OneWayDoorClassifier.ONE_WAY_DOOR:
		return "reversibility: two_way"
	return "reversibility: one_way  " + "; ".join(_reason_strings(rev))


static func _reason_strings(rev: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for raw: Variant in CodeIndexParser.dict_array(rev, "reasons"):
		var reason: Dictionary = _dict(raw)
		out.append("%s: %s" % [
			CodeIndexParser.dict_string(reason, "path"),
			CodeIndexParser.dict_string(reason, "detail"),
		])
	return out


static func _radius_hint(radius: String) -> String:
	if radius == DiffReviewParser.RADIUS_HIGH:
		return "trunk or high fan-in code; a human reads every line and checks the callers below it"
	if radius == DiffReviewParser.RADIUS_MEDIUM:
		return "leaf game code; skim once the gates are green and confirm the flag-off path"
	return "tests, tools or docs only; the gates are the reviewer"


static func _markdown_section(title: String, findings: Array) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if findings.is_empty():
		return out
	out.append("#### %s (%d)" % [title, findings.size()])
	out.append("")
	out.append("| rule | where | detail |")
	out.append("| --- | --- | --- |")
	for raw: Variant in _capped(findings):
		var finding: Dictionary = _dict(raw)
		out.append("| `%s` | `%s` | %s |" % [
			CodeIndexParser.dict_string(finding, "rule"),
			CodeIndexParser.dict_string(finding, "where"),
			CodeIndexParser.dict_string(finding, "detail").replace("|", "\\|"),
		])
	out.append("")
	if findings.size() > MAX_REPORTED_FINDINGS:
		out.append("_… and %d more finding(s) hidden._" % [findings.size() - MAX_REPORTED_FINDINGS])
		out.append("")
	return out


static func _capped(findings: Array) -> Array:
	if findings.size() <= MAX_REPORTED_FINDINGS:
		return findings
	return findings.slice(0, MAX_REPORTED_FINDINGS)


static func _dict(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		var value: Dictionary = raw
		return value
	return {}
#endregion
