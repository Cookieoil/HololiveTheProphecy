<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/KitProseFormatter.gd` — `class_name KitProseFormatter` extends `RefCounted`

`191` lines · [back to the map](../../CODEBASE_MAP.md)

> Rewrites an authored skill description into the prose a kit panel reads. A kit row is scanned, not studied, so `[Value / 2 + 1]` becomes `+(½ Value + 1)` before…

Sections: Constants · Public Methods · Private Methods

Constants:
- L14 `HINT_HIGHEST_CARD: String = "highest card in hand"` — Human math glyphs stand in for the authored operator, so a rate reads and not parses.
- L15 `FRACTIONS: Dictionary = {"2": "½", "3": "⅓", "4": "¼"}`
- L16 `TIMES: String = "×"`
- L17 `MINUS: String = "−"`
- L18 `SENTENCE_ENDS: String = ".\n。！？"`

Public API:
- L24-31 `static humanize(text: String, num_ink: String) -> String` — Humanizes every value token in `text` and inks a signed delta with `num_ink`.
- L36-43 `static strip_bonus_label(text: String) -> String` — Removes the authored rule label (`Merged (Instead): `, `Roll ≥ 5: `) from a bonus line so the panel prints its own localized badge in front of the remaining pro…

Private:
- L48-62 `_place_scaling_hints`
- L65-76 `_place_before_sentence_end`
- L79-97 `_group_formulas`
- L100-107 `_humanize_expression`
- L110-117 `_apply_times`
- L120-127 `_apply_fraction`
- L130-133 `_phrase_value`
- L136-145 `_ink_deltas`
- L148-151 `_fraction`
- L154-158 `_sentence_end`
- L161-165 `_opens_clause`
- L168-169 `_is_sign`
- L172-173 `_is_compound`
- L176-179 `_replace_ci`
- L182-185 `_collapse`
- L188-189 `_ink`

Uses: —
Used by: GDTest/KitProseFormatterTest.gd, Scenes/HUD/UnitInspectorPanel.gd, Skills/SkillPreviewFormatter.gd
Loads: —

