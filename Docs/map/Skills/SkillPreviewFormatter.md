<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillPreviewFormatter.gd` — `class_name SkillPreviewFormatter` extends `RefCounted`

`556` lines · [back to the map](../../CODEBASE_MAP.md)

> extends RefCounted, 26 function(s)

Constants:
- L4 `COL_NUM = "#FFD966"`
- L5 `COL_MOXIE = "#C77DFF"`
- L6 `COL_ULT = "#FF6B6B"`
- L7 `COL_OK = "#6EE7B7"`
- L8 `COL_MUTED = "#9CA3AF"`
- L10 `MUTED_ICON_SIZE: int = 14` — Slightly smaller inline icons for the dimmed "Merged" reminder line (font_size=12).
- L13 `KEYWORD_FLAG: String = "chained_keyword_tooltips"` — Staged flag that bounds the chained keyword cards (Core/FeatureFlags.gd). Off for a run means the callout shows exactly the prose it shipped with.

Public API:
- L16-80 `static build_card_on_ally_data(ally: Unit, card: Card, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data for the Sketch-2 callout when dragging a Card onto an Ally.
- L91-125 `static build_ally_skills_data(ally: Unit, state: GameState, tooltip_catalog: TooltipIconCatalog = null, badge_code: String = "") -> Dictionary` — Returns structured data for an ally's kit: both skill slots in one panel, so an ally can be read - and the terms it names followed - without a card being held o…
- L134-147 `static build_unit_kit(unit: Unit, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Array[Dictionary]` — One entry per skill slot of `unit`, base prose first and the bonus rule split out. Returns [] when the unit has no data or no skills. Each entry carries the key…
- L173-227 `static build_enemy_intent_data(intent: EnemyIntent, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Enemy's Dice IntentLabel.
- L231-289 `static build_orb_ultimate_data(unit: Unit, badge_code: String, state: GameState, intent: EnemyIntent = null, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Ally or Enemy Moxie/Ultimate Orb (A1-A3 / E1-E3).

Private:
- L150-169 `_unit_kit_entry`
- L292-328 `_resolve_description_lines`
- L331-334 `_localized`
- L337-360 `_substitute_tokens`
- L363-370 `_compute_primary_value`
- L373-384 `_substitute_shield_token`
- L387-402 `_substitute_half_card_token`
- L404-419 `_substitute_arithmetic_tokens`
- L422-436 `_substitute_bracket_tokens`
- L438-449 `_substitute_highest_card_token`
- L452-458 `_substitute_value_phrases`
- L461-479 `_place_clause_hint`
- L482-486 `_pick_sample_target`
- L489-490 `_num_bb`
- L493-498 `_keywords`
- L501-505 `_linked_body`
- L508-518 `_kit_block`
- L521-528 `_readable`
- L531-540 `_unresolved_value_tokens`
- L543-548 `_absorb_keywords`
- L551-555 `_has_keyword`

Uses: Card, EffectBlock, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, ModifierQuery, SkillData, SkillEffect, TooltipIconCatalog, TranslationLoader, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/HookPipelineTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: res://Data/json/skills.json.

