<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillPreviewFormatter.gd` — `class_name SkillPreviewFormatter` extends `RefCounted`

`535` lines · [back to the map](../../CODEBASE_MAP.md)

> extends RefCounted, 24 function(s)

Constants:
- L4 `COL_NUM = "#FFD966"`
- L5 `COL_MOXIE = "#C77DFF"`
- L6 `COL_ULT = "#FF6B6B"`
- L7 `COL_OK = "#6EE7B7"`
- L8 `COL_MUTED = "#9CA3AF"`
- L10 `MUTED_ICON_SIZE: int = 14` — Slightly smaller inline icons for the dimmed "Merged" reminder line (font_size=12).
- L13 `KEYWORD_FLAG: String = "chained_keyword_tooltips"` — Staged flag that bounds the chained keyword cards (Core/FeatureFlags.gd). Off for a run means the callout shows exactly the prose it shipped with.

Public API:
- L16-83 `static build_card_on_ally_data(ally: Unit, card: Card, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data for the Sketch-2 callout when dragging a Card onto an Ally.
- L94-128 `static build_ally_skills_data(ally: Unit, state: GameState, tooltip_catalog: TooltipIconCatalog = null, badge_code: String = "") -> Dictionary` — Returns structured data for an ally's kit: both skill slots in one panel, so an ally can be read - and the terms it names followed - without a card being held o…
- L132-186 `static build_enemy_intent_data(intent: EnemyIntent, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Enemy's Dice IntentLabel.
- L190-248 `static build_orb_ultimate_data(unit: Unit, badge_code: String, state: GameState, intent: EnemyIntent = null, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Ally or Enemy Moxie/Ultimate Orb (A1-A3 / E1-E3).

Private:
- L251-290 `_resolve_description_lines`
- L293-296 `_localized`
- L302-331 `_substitute_tokens`
- L334-341 `_compute_primary_value`
- L344-355 `_substitute_shield_token`
- L358-373 `_substitute_half_card_token`
- L375-390 `_substitute_arithmetic_tokens`
- L396-410 `_substitute_bracket_tokens`
- L412-424 `_substitute_highest_card_token`
- L431-437 `_substitute_value_phrases`
- L440-458 `_place_clause_hint`
- L461-465 `_pick_sample_target`
- L468-469 `_num_bb`
- L472-477 `_keywords`
- L480-484 `_linked_body`
- L487-497 `_kit_block`
- L500-507 `_readable`
- L510-519 `_unresolved_value_tokens`
- L522-527 `_absorb_keywords`
- L530-534 `_has_keyword`

Uses: Card, EffectBlock, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, ModifierQuery, SkillData, SkillEffect, TooltipIconCatalog, TranslationLoader, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/HookPipelineTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: res://Data/json/skills.json.

