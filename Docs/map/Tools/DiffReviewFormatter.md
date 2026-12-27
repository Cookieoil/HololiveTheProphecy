<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewFormatter.gd` — `class_name DiffReviewFormatter` extends `RefCounted`

`374` lines · [back to the map](../../CODEBASE_MAP.md)

> Rendering layer behind Tools/review_diff.gd. Turns the plain Dictionary that Tools/DiffReviewParser.gd produces into the markdown pull-request comment, the term…

Sections: Constants · Public Methods · Private Methods

Constants:
- L16 `MAX_REPORTED_FINDINGS: int = 30` — Cap the report: the point is to lower review cost, not add to it.
- L20 `UI_PREFIXES: Array[String] = ["Scenes/", "Shaders/"]` — Areas whose change moves pixels. Every headless gate uses the dummy renderer, which rasterises nothing, so a review that touches one of these needs the rendered…
- L27 `SAFETY_GATE_PREFIXES: Array[String] = [".github/workflows/", ".githooks/"]` — Paths that *are* the guardrails: the CI pipeline and hooks, the script behind each gate the runbook lists (`.agents/runbooks/gates.md`), the second-pass rules a…
- L28 `SAFETY_GATE_FILES: Array[String] = [`
- L58 `ADVERSARIAL_QUESTIONS: Array[String] = [` — The adversarial pass attacks invariants the linter cannot see. Style, typing and naming conventions are deliberately absent: the gates own them, so re-raising t…

Public API:
- L74-94 `static format_markdown(result: Dictionary) -> String` — Compact markdown for a pull-request comment: the blast radius first (how deep a reader has to go), then a summary line and one table row per finding, so the who…
- L99-121 `static format_text(result: Dictionary) -> String` — Plain text for a terminal run, led by the same blast-radius line so a local run and the pull-request comment agree on how deep the review has to go.
- L132-163 `static adversarial_section(result: Dictionary, collapsible: bool = false) -> String` — The context-isolated brief for a *fresh* reviewer. An agent that wrote a change carries its whole authoring conversation, so it defends the shortcuts it took; t…
- L168-173 `static needs_ui_proof(changed: PackedStringArray) -> bool` — True when a change moved pixels: a headless run uses the dummy renderer and rasterises nothing, so a scene or a shader needs `reports/ui-snapshots/` for proof.

Private:
- L177-182 `_solo_owner_lines`
- L185-193 `_solo_owner_section`
- L196-208 `_solo_verdict`
- L211-214 `_solo_gate_line`
- L217-218 `_solo_gate_state`
- L221-228 `_has_safety_gate_change`
- L231-236 `_solo_test_line`
- L239-242 `_solo_ui_line`
- L245-250 `_solo_undo`
- L253-255 `_is_one_way`
- L258-264 `_has_rule`
- L267-282 `_radius_section`
- L285-297 `_radius_lines`
- L300-303 `_gate_line`
- L306-311 `_reversibility_markdown`
- L314-318 `_reversibility_text`
- L321-329 `_reason_strings`
- L332-337 `_radius_hint`
- L340-359 `_markdown_section`
- L362-365 `_capped`
- L368-372 `_dict`

Uses: CodeIndexParser, DiffReviewParser, OneWayDoorClassifier
Used by: GDTest/DiffReviewOwnerSummaryTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/review_diff.gd
Loads: —

