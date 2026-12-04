<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillPreviewFormatter.gd` — `class_name SkillPreviewFormatter` extends `RefCounted`

`529` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L16-78 `static build_card_on_ally_data(ally: Unit, card: Card, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data for the Sketch-2 callout when dragging a Card onto an Ally.
- L89-123 `static build_ally_skills_data(ally: Unit, state: GameState, tooltip_catalog: TooltipIconCatalog = null, badge_code: String = "") -> Dictionary` — Returns structured data for an ally's kit: both skill slots in one panel, so an ally can be read - and the terms it names followed - without a card being held o…
- L127-180 `static build_enemy_intent_data(intent: EnemyIntent, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Enemy's Dice IntentLabel.
- L184-242 `static build_orb_ultimate_data(unit: Unit, badge_code: String, state: GameState, intent: EnemyIntent = null, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Ally or Enemy Moxie/Ultimate Orb (A1-A3 / E1-E3).

Private:
- L245-284 `_resolve_description_lines`
- L287-290 `_localized`
- L296-325 `_substitute_tokens`
- L328-335 `_compute_primary_value`
- L338-349 `_substitute_shield_token`
- L352-367 `_substitute_half_card_token`
- L369-384 `_substitute_arithmetic_tokens`
- L390-404 `_substitute_bracket_tokens`
- L406-418 `_substitute_highest_card_token`
- L425-431 `_substitute_value_phrases`
- L434-452 `_place_clause_hint`
- L455-459 `_pick_sample_target`
- L462-463 `_num_bb`
- L466-471 `_keywords`
- L474-478 `_linked_body`
- L481-491 `_kit_block`
- L494-501 `_readable`
- L504-513 `_unresolved_value_tokens`
- L516-521 `_absorb_keywords`
- L524-528 `_has_keyword`

Uses: Card, EffectBlock, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, SkillData, SkillEffect, TooltipIconCatalog, TranslationLoader, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: res://Data/json/skills.json.

