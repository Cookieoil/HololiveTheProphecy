<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/TriageParser.gd` — `class_name TriageParser` extends `RefCounted`

`477` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure task-intake layer behind Tools/triage.gd: "forward pressure". Turns evidence into agent-ready task specs. The point is that a coding agent (or a human) sho…

Sections: Constants · Public Methods · Private Methods

Constants:
- L20 `SEVERITY_HIGH: String = "high"`
- L21 `SEVERITY_MEDIUM: String = "medium"`
- L22 `SEVERITY_LOW: String = "low"`
- L24 `SEVERITY_ORDER: Array[String]` — Severity order for sorting: earlier is more urgent.
- L27 `MIN_OFFERS_FOR_PICK_RATE: int = 20` — Thresholds. Every one is a decision, so it lives here with the reason next to it.
- L30 `LOW_PICK_RATE: float = 0.05` — Below this, a skill that is offered this often is not being picked - unreadable or simply worse than the alternative.
- L31 `MIN_RUNS_FOR_COVERAGE: int = 10`
- L32 `MIN_MATCHES_FOR_LIFT: int = 20`
- L34 `LIFT_OUTLIER: float = 0.20` — Advantage-adjusted lift beyond this is a real outlier, not noise.
- L35 `MIN_RUNS_FOR_ABANDON_RATE: int = 10`
- L36 `ABANDON_RATE_ALERT: float = 0.20`
- L38 `MIN_RUNS_FOR_FLAG_DECISION: int = 50` — An experiment with this many runs has enough evidence to decide on.
- L40 `MAX_TASKS_PER_KIND: int = 5` — Cap per kind, so a bad patch cannot file fifty issues in one pass.
- L41 `SEEDS_LISTED: int = 3`
- L44 `MARKERS: Array[String] = ["TODO:", "FIXME("]` — The review markers this tool turns into tasks. A marker has to open the comment to count, which is what separates a leftover from prose that mentions one.
- L46 `MIN_COVERAGE: float = 0.10` — Coverage below this counts as "never used" for a kit that was in the line-up.
- L47 `_PICK_GROUPS: Array[String] = ["skills", "ultimates", "cards"]`

Public API:
- L52-66 `static collect(report: Dictionary, markers: Array[Dictionary], ratchet_warnings: PackedStringArray) -> Array[Dictionary]` — Every task the evidence supports, most urgent first.
- L70-74 `static marker_for(task: Dictionary) -> String` — The stable id of a task, used to recognise an issue that already exists.
- L78-82 `static issue_title(task: Dictionary) -> String` — The issue title: the severity first, so a list of them sorts by urgency on sight.
- L87-109 `static issue_body(task: Dictionary) -> String` — The issue body, which is also the prompt an agent starts from: what, the evidence, how to reproduce, and what "done" means.
- L113-118 `static count_of_severity(tasks: Array[Dictionary], severity: String) -> int` — How many tasks carry one severity, for the run summary.
- L124-136 `static marker_in_line(rel: String, line_number: int, line: String) -> Dictionary` — The leftover marker on one source line, or `{}`. Only a comment counts, and only when the marker opens it: a comment that starts with the marker is a task, whil…

Private:
- L142-148 `_comment_index`
- L151-165 `_inside_string`
- L169-197 `_pick_rate_tasks`
- L201-229 `_coverage_tasks`
- L232-258 `_lift_tasks`
- L263-288 `_abandon_task`
- L291-320 `_flag_decision_tasks`
- L325-340 `_marker_tasks`
- L345-361 `_ratchet_tasks`
- L364-365 `_sort_tasks`
- L370-379 `_task_before`
- L382-399 `_task`
- L402-407 `_count_kind`
- L412-432 `_report_repro`
- L435-438 `_rate_text`
- L441-445 `_dict`
- L448-455 `_float_of`
- L458-472 `_slug`

Uses: CodeIndexParser
Used by: GDTest/TriageParserTest.gd, Tools/triage.gd
Loads: —

