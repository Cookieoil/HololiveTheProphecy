<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewFormatter.gd` — `class_name DiffReviewFormatter` extends `RefCounted`

`373` lines · [back to the map](../../CODEBASE_MAP.md)

> Rendering layer behind Tools/review_diff.gd. Turns the plain Dictionary that Tools/DiffReviewParser.gd produces into the markdown pull-request comment, the term…

Sections: Constants · Public Methods · Private Methods

Constants:
- L16 `MAX_REPORTED_FINDINGS: int = 30` — Cap the report: the point is to lower review cost, not add to it.
- L20 `UI_PREFIXES: Array[String] = ["Scenes/", "Shaders/"]` — Areas whose change moves pixels. Every headless gate uses the dummy renderer, which rasterises nothing, so a review that touches one of these needs the rendered…
- L27 `SAFETY_GATE_PREFIXES: Array[String] = [".github/workflows/", ".githooks/"]` — Paths that *are* the guardrails: the CI pipeline and hooks, the script behind each gate the runbook lists (`.agents/runbooks/gates.md`), the second-pass rules a…
- L28 `SAFETY_GATE_FILES: Array[String] = [`
- L57 `ADVERSARIAL_QUESTIONS: Array[String] = [` — The adversarial pass attacks invariants the linter cannot see. Style, typing and naming conventions are deliberately absent: the gates own them, so re-raising t…

Public API:
- L73-93 `static format_markdown(result: Dictionary) -> String` — Compact markdown for a pull-request comment: the blast radius first (how deep a reader has to go), then a summary line and one table row per finding, so the who…
- L98-120 `static format_text(result: Dictionary) -> String` — Plain text for a terminal run, led by the same blast-radius line so a local run and the pull-request comment agree on how deep the review has to go.
- L131-162 `static adversarial_section(result: Dictionary, collapsible: bool = false) -> String` — The context-isolated brief for a *fresh* reviewer. An agent that wrote a change carries its whole authoring conversation, so it defends the shortcuts it took; t…
- L167-172 `static needs_ui_proof(changed: PackedStringArray) -> bool` — True when a change moved pixels: a headless run uses the dummy renderer and rasterises nothing, so a scene or a shader needs `reports/ui-snapshots/` for proof.

Private:
- L176-181 `_solo_owner_lines`
- L184-192 `_solo_owner_section`
- L195-207 `_solo_verdict`
- L210-213 `_solo_gate_line`
- L216-217 `_solo_gate_state`
- L220-227 `_has_safety_gate_change`
- L230-235 `_solo_test_line`
- L238-241 `_solo_ui_line`
- L244-249 `_solo_undo`
- L252-254 `_is_one_way`
- L257-263 `_has_rule`
- L266-281 `_radius_section`
- L284-296 `_radius_lines`
- L299-302 `_gate_line`
- L305-310 `_reversibility_markdown`
- L313-317 `_reversibility_text`
- L320-328 `_reason_strings`
- L331-336 `_radius_hint`
- L339-358 `_markdown_section`
- L361-364 `_capped`
- L367-371 `_dict`

Uses: CodeIndexParser, DiffReviewParser, OneWayDoorClassifier
Used by: GDTest/DiffReviewOwnerSummaryTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/review_diff.gd
Loads: —

