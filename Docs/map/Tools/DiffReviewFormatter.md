<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewFormatter.gd` — `class_name DiffReviewFormatter` extends `RefCounted`

`377` lines · [back to the map](../../CODEBASE_MAP.md)

> Rendering layer behind Tools/review_diff.gd. Turns the plain Dictionary that Tools/DiffReviewParser.gd produces into the markdown pull-request comment, the term…

Sections: Constants · Public Methods · Private Methods

Constants:
- L16 `MAX_REPORTED_FINDINGS: int = 30` — Cap the report: the point is to lower review cost, not add to it.
- L20 `UI_PREFIXES: Array[String] = ["Scenes/", "Shaders/"]` — Areas whose change moves pixels. Every headless gate uses the dummy renderer, which rasterises nothing, so a review that touches one of these needs the rendered…
- L27 `SAFETY_GATE_PREFIXES: Array[String] = [".github/workflows/", ".githooks/"]` — Paths that *are* the guardrails: the CI pipeline and hooks, the script behind each gate the runbook lists (`.agents/runbooks/gates.md`), the second-pass rules a…
- L28 `SAFETY_GATE_FILES: Array[String] = [`
- L61 `ADVERSARIAL_QUESTIONS: Array[String] = [` — The adversarial pass attacks invariants the linter cannot see. Style, typing and naming conventions are deliberately absent: the gates own them, so re-raising t…

Public API:
- L77-97 `static format_markdown(result: Dictionary) -> String` — Compact markdown for a pull-request comment: the blast radius first (how deep a reader has to go), then a summary line and one table row per finding, so the who…
- L102-124 `static format_text(result: Dictionary) -> String` — Plain text for a terminal run, led by the same blast-radius line so a local run and the pull-request comment agree on how deep the review has to go.
- L135-166 `static adversarial_section(result: Dictionary, collapsible: bool = false) -> String` — The context-isolated brief for a *fresh* reviewer. An agent that wrote a change carries its whole authoring conversation, so it defends the shortcuts it took; t…
- L171-176 `static needs_ui_proof(changed: PackedStringArray) -> bool` — True when a change moved pixels: a headless run uses the dummy renderer and rasterises nothing, so a scene or a shader needs `reports/ui-snapshots/` for proof.

Private:
- L180-185 `_solo_owner_lines`
- L188-196 `_solo_owner_section`
- L199-211 `_solo_verdict`
- L214-217 `_solo_gate_line`
- L220-221 `_solo_gate_state`
- L224-231 `_has_safety_gate_change`
- L234-239 `_solo_test_line`
- L242-245 `_solo_ui_line`
- L248-253 `_solo_undo`
- L256-258 `_is_one_way`
- L261-267 `_has_rule`
- L270-285 `_radius_section`
- L288-300 `_radius_lines`
- L303-306 `_gate_line`
- L309-314 `_reversibility_markdown`
- L317-321 `_reversibility_text`
- L324-332 `_reason_strings`
- L335-340 `_radius_hint`
- L343-362 `_markdown_section`
- L365-368 `_capped`
- L371-375 `_dict`

Uses: CodeIndexParser, DiffReviewParser, OneWayDoorClassifier
Used by: GDTest/DiffReviewOwnerSummaryTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/review_diff.gd
Loads: —

