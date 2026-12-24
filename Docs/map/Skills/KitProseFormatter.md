<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/KitProseFormatter.gd` — `class_name KitProseFormatter` extends `RefCounted`

`194` lines · [back to the map](../../CODEBASE_MAP.md)

> Rewrites an authored skill description into the prose a kit panel reads. A kit row is scanned, not studied, so `[Value / 2 + 1]` becomes `+(½ Value + 1)` before…

Sections: Constants · Public Methods · Private Methods

Constants:
- L14 `COL_HINT: String = "#9CA3AF"` — The hint ink a scaling rule wears, matching the card-drag callout's own muted clause.
- L15 `HINT_HIGHEST_CARD: String = "highest card in hand"`
- L16 `FRACTIONS: Dictionary = {"2": "½", "3": "⅓", "4": "¼"}`
- L17 `TIMES: String = "×"`
- L18 `MINUS: String = "−"`
- L19 `SENTENCE_ENDS: String = ".\n。！？"`

Public API:
- L25-32 `static humanize(text: String, num_ink: String) -> String` — Humanizes every value token in `text` and inks a signed delta with `num_ink`.
- L37-44 `static strip_bonus_label(text: String) -> String` — Removes the authored rule label (`Merged (Instead): `, `Roll ≥ 5: `) from a bonus line so the panel prints its own localized badge in front of the remaining pro…

Private:
- L49-61 `_place_scaling_hints`
- L64-75 `_place_before_sentence_end`
- L78-96 `_group_formulas`
- L99-106 `_humanize_expression`
- L109-116 `_apply_times`
- L119-126 `_apply_fraction`
- L129-132 `_phrase_value`
- L135-144 `_ink_deltas`
- L147-150 `_fraction`
- L153-157 `_sentence_end`
- L160-164 `_opens_clause`
- L167-168 `_is_sign`
- L171-172 `_is_compound`
- L175-178 `_replace_ci`
- L181-184 `_collapse`
- L187-188 `_ink`
- L191-192 `_ink_hint`

Uses: —
Used by: GDTest/KitProseFormatterTest.gd, Scenes/HUD/UnitInspectorPanel.gd, Skills/SkillPreviewFormatter.gd
Loads: —

