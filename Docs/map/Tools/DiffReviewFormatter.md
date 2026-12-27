<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewFormatter.gd` — `class_name DiffReviewFormatter` extends `RefCounted`

`357` lines · [back to the map](../../CODEBASE_MAP.md)

> Rendering layer behind Tools/review_diff.gd. Turns the plain Dictionary that Tools/DiffReviewParser.gd produces into the markdown pull-request comment, the term…

Sections: Constants · Public Methods · Private Methods

Constants:
- L16 `MAX_REPORTED_FINDINGS: int = 30` — Cap the report: the point is to lower review cost, not add to it.
- L20 `UI_PREFIXES: Array[String] = ["Scenes/", "Shaders/"]` — Areas whose change moves pixels. Every headless gate uses the dummy renderer, which rasterises nothing, so a review that touches one of these needs the rendered…
- L25 `SAFETY_GATE_PREFIXES: Array[String] = [".github/workflows/", ".githooks/"]` — Paths that *are* the guardrails: the CI pipeline and hooks, and the anti-slop lint, the second-pass rules and the Python lint config they run. A change here can…
- L26 `SAFETY_GATE_FILES: Array[String] = [`
- L41 `ADVERSARIAL_QUESTIONS: Array[String] = [` — The adversarial pass attacks invariants the linter cannot see. Style, typing and naming conventions are deliberately absent: the gates own them, so re-raising t…

Public API:
- L57-77 `static format_markdown(result: Dictionary) -> String` — Compact markdown for a pull-request comment: the blast radius first (how deep a reader has to go), then a summary line and one table row per finding, so the who…
- L82-104 `static format_text(result: Dictionary) -> String` — Plain text for a terminal run, led by the same blast-radius line so a local run and the pull-request comment agree on how deep the review has to go.
- L115-146 `static adversarial_section(result: Dictionary, collapsible: bool = false) -> String` — The context-isolated brief for a *fresh* reviewer. An agent that wrote a change carries its whole authoring conversation, so it defends the shortcuts it took; t…
- L151-156 `static needs_ui_proof(changed: PackedStringArray) -> bool` — True when a change moved pixels: a headless run uses the dummy renderer and rasterises nothing, so a scene or a shader needs `reports/ui-snapshots/` for proof.

Private:
- L160-165 `_solo_owner_lines`
- L168-176 `_solo_owner_section`
- L179-191 `_solo_verdict`
- L194-197 `_solo_gate_line`
- L200-201 `_solo_gate_state`
- L204-211 `_has_safety_gate_change`
- L214-219 `_solo_test_line`
- L222-225 `_solo_ui_line`
- L228-233 `_solo_undo`
- L236-238 `_is_one_way`
- L241-247 `_has_rule`
- L250-265 `_radius_section`
- L268-280 `_radius_lines`
- L283-286 `_gate_line`
- L289-294 `_reversibility_markdown`
- L297-301 `_reversibility_text`
- L304-312 `_reason_strings`
- L315-320 `_radius_hint`
- L323-342 `_markdown_section`
- L345-348 `_capped`
- L351-355 `_dict`

Uses: CodeIndexParser, DiffReviewParser, OneWayDoorClassifier
Used by: GDTest/DiffReviewOwnerSummaryTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/review_diff.gd
Loads: —

