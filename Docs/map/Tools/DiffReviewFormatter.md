<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewFormatter.gd` — `class_name DiffReviewFormatter` extends `RefCounted`

`379` lines · [back to the map](../../CODEBASE_MAP.md)

> Rendering layer behind Tools/review_diff.gd. Turns the plain Dictionary that Tools/DiffReviewParser.gd produces into the markdown pull-request comment, the term…

Sections: Constants · Public Methods · Private Methods

Constants:
- L16 `MAX_REPORTED_FINDINGS: int = 30` — Cap the report: the point is to lower review cost, not add to it.
- L20 `UI_PREFIXES: Array[String] = ["Scenes/", "Shaders/"]` — Areas whose change moves pixels. Every headless gate uses the dummy renderer, which rasterises nothing, so a review that touches one of these needs the rendered…
- L27 `SAFETY_GATE_PREFIXES: Array[String] = [".github/workflows/", ".githooks/"]` — Paths that *are* the guardrails: the CI pipeline and hooks, the script behind each gate the runbook lists (`.agents/runbooks/gates.md`), the second-pass rules a…
- L28 `SAFETY_GATE_FILES: Array[String] = [`
- L63 `ADVERSARIAL_QUESTIONS: Array[String] = [` — The adversarial pass attacks invariants the linter cannot see. Style, typing and naming conventions are deliberately absent: the gates own them, so re-raising t…

Public API:
- L79-99 `static format_markdown(result: Dictionary) -> String` — Compact markdown for a pull-request comment: the blast radius first (how deep a reader has to go), then a summary line and one table row per finding, so the who…
- L104-126 `static format_text(result: Dictionary) -> String` — Plain text for a terminal run, led by the same blast-radius line so a local run and the pull-request comment agree on how deep the review has to go.
- L137-168 `static adversarial_section(result: Dictionary, collapsible: bool = false) -> String` — The context-isolated brief for a *fresh* reviewer. An agent that wrote a change carries its whole authoring conversation, so it defends the shortcuts it took; t…
- L173-178 `static needs_ui_proof(changed: PackedStringArray) -> bool` — True when a change moved pixels: a headless run uses the dummy renderer and rasterises nothing, so a scene or a shader needs `reports/ui-snapshots/` for proof.

Private:
- L182-187 `_solo_owner_lines`
- L190-198 `_solo_owner_section`
- L201-213 `_solo_verdict`
- L216-219 `_solo_gate_line`
- L222-223 `_solo_gate_state`
- L226-233 `_has_safety_gate_change`
- L236-241 `_solo_test_line`
- L244-247 `_solo_ui_line`
- L250-255 `_solo_undo`
- L258-260 `_is_one_way`
- L263-269 `_has_rule`
- L272-287 `_radius_section`
- L290-302 `_radius_lines`
- L305-308 `_gate_line`
- L311-316 `_reversibility_markdown`
- L319-323 `_reversibility_text`
- L326-334 `_reason_strings`
- L337-342 `_radius_hint`
- L345-364 `_markdown_section`
- L367-370 `_capped`
- L373-377 `_dict`

Uses: CodeIndexParser, DiffReviewParser, OneWayDoorClassifier
Used by: GDTest/DiffReviewOwnerSummaryTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/review_diff.gd
Loads: —

