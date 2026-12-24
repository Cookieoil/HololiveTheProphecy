<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillPreviewFormatter.gd` — `class_name SkillPreviewFormatter` extends `RefCounted`

`573` lines · [back to the map](../../CODEBASE_MAP.md)

> extends RefCounted, 27 function(s)

Constants:
- L4 `COL_NUM = "#FFD966"`
- L5 `COL_MOXIE = "#C77DFF"`
- L6 `COL_ULT = "#FF6B6B"`
- L7 `COL_OK = "#6EE7B7"`
- L8 `COL_MUTED = "#9CA3AF"`
- L10 `MUTED_ICON_SIZE: int = 14` — Slightly smaller inline icons for the dimmed "Merged" reminder line (font_size=12).
- L13 `KEYWORD_FLAG: String = "chained_keyword_tooltips"` — Staged flag that bounds the chained keyword cards (Core/FeatureFlags.gd). Off for a run means the callout shows exactly the prose it shipped with.
- L15 `MERGED_INK: String = "#C9B06B"` — Softer gold for the dimmed bonus line: subordinate to the base prose, still scannable.
- L16 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L17 `SOURCE_MERGED: String = "Merged"`
- L19 `KEY_MERGED_INSTEAD: String = "ui.skill.merge.merged_instead"` — A `MergedMode.OR` copy replaces the base prose, and the badge has to say so.
- L20 `SOURCE_MERGED_INSTEAD: String = "Merged (Instead)"`
- L21 `KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"`
- L22 `SOURCE_BONUS_THRESHOLD: String = "Roll %d+"`

Public API:
- L25-89 `static build_card_on_ally_data(ally: Unit, card: Card, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data for the Sketch-2 callout when dragging a Card onto an Ally.
- L100-134 `static build_ally_skills_data(ally: Unit, state: GameState, tooltip_catalog: TooltipIconCatalog = null, badge_code: String = "") -> Dictionary` — Returns structured data for an ally's kit: both skill slots in one panel, so an ally can be read - and the terms it names followed - without a card being held o…
- L143-156 `static build_unit_kit(unit: Unit, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Array[Dictionary]` — One entry per skill slot of `unit`, base prose first and the bonus rule split out. Returns [] when the unit has no data or no skills. Each entry carries the key…
- L200-254 `static build_enemy_intent_data(intent: EnemyIntent, state: GameState, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Enemy's Dice IntentLabel.
- L258-316 `static build_orb_ultimate_data(unit: Unit, badge_code: String, state: GameState, intent: EnemyIntent = null, tooltip_catalog: TooltipIconCatalog = null) -> Dictionary` — Returns structured data when hovering an Ally or Enemy Moxie/Ultimate Orb (A1-A3 / E1-E3).

Private:
- L159-181 `_unit_kit_entry`
- L184-185 `_bonus_kind_of`
- L188-196 `_bonus_label_of`
- L319-355 `_resolve_description_lines`
- L358-361 `_localized`
- L364-387 `_substitute_tokens`
- L390-397 `_compute_primary_value`
- L400-411 `_substitute_shield_token`
- L414-429 `_substitute_half_card_token`
- L431-446 `_substitute_arithmetic_tokens`
- L449-463 `_substitute_bracket_tokens`
- L465-476 `_substitute_highest_card_token`
- L479-485 `_substitute_value_phrases`
- L488-506 `_place_clause_hint`
- L509-513 `_pick_sample_target`
- L516-517 `_num_bb`
- L520-525 `_keywords`
- L528-532 `_linked_body`
- L535-545 `_kit_block`
- L548-557 `_readable`
- L560-565 `_absorb_keywords`
- L568-572 `_has_keyword`

Uses: Card, EffectBlock, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, KitProseFormatter, ModifierQuery, SkillData, SkillEffect, TooltipIconCatalog, TranslationLoader, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/HookPipelineTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/KitProseFormatterTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: res://Data/json/skills.json.

