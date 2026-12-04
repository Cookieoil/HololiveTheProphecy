<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/DamagePreviewBinding.gd` — `class_name DamagePreviewBinding` extends `RefCounted`

`142` lines · [back to the map](../../../CODEBASE_MAP.md)

> Shows what the skill a player is aiming would take off its targets, before it resolves. The numbers come from `CombatDamagePreview`, which mutates nothing, and…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L16 `FLAG_NAME: String = "combat_damage_preview"` — Staged flag that bounds the preview (Data/json/features.json).

State:
- L21 `unit_ui_lookup: Callable = Callable()` — Answers `func(unit: Unit) -> UnitUI`. Handed down, never walked to.
- L23 `state_lookup: Callable = Callable()` — Answers `func() -> GameState`.
- L27 `_shown: Array[Unit] = []`

Public API:
- L35-37 `setup(p_unit_ui_lookup: Callable, p_state_lookup: Callable) -> void` — Wires the binding to the board it reports on.
- L42-48 `preview_card(unit: Unit, card: Card) -> bool` — Projects the card `card` played on `unit` onto every unit on the other side.
- L52-63 `preview_ultimate(unit: Unit) -> bool` — Projects `unit`'s Ultimate onto the other side, the damage it would do if cast now.
- L67-72 `preview_intent(intent: EnemyIntent) -> bool` — Projects an enemy's intent onto the player's living allies.
- L76-83 `clear() -> void` — Releases every bar this binding projected, so the board reads as it is again.
- L87-88 `is_showing() -> bool` — True while at least one bar is showing a projection.

Private:
- L93-112 `_apply`
- L115-116 `_opponents`
- L119-126 `_unit_ui`
- L129-136 `_state`
- L139-140 `_active`

Uses: Card, CombatDamagePreview, EnemyIntent, FeatureFlags, GameState, SkillData, Unit, UnitUI
Used by: GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

