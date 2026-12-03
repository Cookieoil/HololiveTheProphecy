<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillPreviewFormatter.gd` — `class_name SkillPreviewFormatter` extends `RefCounted`

`413` lines · [back to the map](../../CODEBASE_MAP.md)

> extends RefCounted, 16 function(s)

Constants:
- L4 `COL_NUM = "#FFD966"`
- L5 `COL_MOXIE = "#C77DFF"`
- L6 `COL_ULT = "#FF6B6B"`
- L7 `COL_OK = "#6EE7B7"`
- L8 `COL_MUTED = "#9CA3AF"`
- L10 `MUTED_ICON_SIZE: int = 14` — Slightly smaller inline icons for the dimmed "Merged" reminder line (font_size=12).

Public API:
- L13-74 `static build_card_on_ally_data(ally: Unit, card: Card, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data for the Sketch-2 callout when dragging a Card onto an Ally.
- L78-130 `static build_enemy_intent_data(intent: EnemyIntent, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Enemy's Dice IntentLabel.
- L134-191 `static build_orb_ultimate_data(unit: Unit, badge_code: String, state: GameState, intent: EnemyIntent = null, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Ally or Enemy Moxie/Ultimate Orb (A1-A3 / E1-E3).

Private:
- L194-233 `_resolve_description_lines`
- L236-239 `_localized`
- L245-274 `_substitute_tokens`
- L277-284 `_compute_primary_value`
- L287-298 `_substitute_shield_token`
- L301-316 `_substitute_half_card_token`
- L318-333 `_substitute_arithmetic_tokens`
- L339-353 `_substitute_bracket_tokens`
- L355-367 `_substitute_highest_card_token`
- L374-380 `_substitute_value_phrases`
- L383-401 `_place_clause_hint`
- L404-408 `_pick_sample_target`
- L411-412 `_num_bb`

Uses: Card, EffectBlock, EnemyIntent, GameState, SkillData, SkillEffect, TooltipIconCatalog, TranslationLoader, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/TooltipIconCatalogTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: res://Data/json/skills.json.

