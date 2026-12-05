<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryItemVisuals.gd` — `class_name InventoryItemVisuals` extends `RefCounted`

`181` lines · [back to the map](../../../CODEBASE_MAP.md)

> The small factories the shared bag draws its items with: a shape icon, a tier badge, the line that says what an item changes, and the words that go with them. T…

Sections: Constants · Public Methods

Constants:
- L11 `BADGE_ALPHA: float = 0.18`
- L12 `BADGE_PAD: float = 6.0`
- L13 `CORNER_RADIUS: int = 2`
- L14 `OK_COLOR: Color = Color(0.45, 0.85, 0.58)`
- L15 `SHORT_COLOR: Color = Color(0.88, 0.55, 0.45)`
- L16 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L17 `MUTED_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L19 `KEY_TIER_COMPONENT: String = "ui.inventory.tier.component"`
- L20 `SOURCE_TIER_COMPONENT: String = "Component"`
- L21 `KEY_TIER_FINISHED: String = "ui.inventory.tier.finished"`
- L22 `SOURCE_TIER_FINISHED: String = "Finished"`
- L23 `KEY_SCOPE_ALLIES: String = "ui.inventory.scope.allies"`
- L24 `SOURCE_SCOPE_ALLIES: String = "Allies"`
- L25 `KEY_SCOPE_ENEMIES: String = "ui.inventory.scope.enemies"`
- L26 `SOURCE_SCOPE_ENEMIES: String = "Enemies"`
- L30 `STAT_LABELS: Dictionary = {` — What each modifier key is called in a summary line, as `[key, english]` so the line reads in the player's language while the number stays the number the pipelin…

Public API:
- L44-45 `static copy(key: String, source: String) -> String` — Interface copy in the player's language, with the English source as the fallback.
- L49-55 `static label(text: String, font_size: int, color: Color) -> Label` — A label that never eats a click aimed past it.
- L59-64 `static wrapped_label(text: String, font_size: int, color: Color, node_name: String) -> Label` — A label that wraps into the width it is given, so a long description never widens its panel.
- L68-78 `static shape_icon(definitions: Dictionary, item_id: String, cell_size: float, rotation: int = 0) -> ItemShapeIcon` — The silhouette of `item_id`, at `cell_size`, turned `rotation` quarter turns.
- L82-86 `static fill_for(definitions: Dictionary, item_id: String) -> Color` — The fill an item wears: the finished tone for a built item, the component tone otherwise.
- L90-102 `static badge(text: String, color: Color, font_size: int) -> Control` — A tinted outline pill: what an item's tier or the side it speaks to looks like.
- L106-108 `static item_name(definitions: Dictionary, item_id: String) -> String` — The name a player reads for `item_id`, or the id itself when the run does not carry it.
- L112-116 `static names(definitions: Dictionary, item_ids: PackedStringArray) -> String` — Several item ids as one line - `Whetstone + Whetstone + Banner` - for a recipe or an upgrade.
- L120-128 `static stat_text(key: String, raw_amount: Variant) -> String` — One modifier as the player reads it: a flat amount adds, a multiplier scales.
- L132-138 `static stat_parts(totals: Dictionary) -> PackedStringArray` — Every number the squad gets, one pill per modifier, sorted so the line never reorders.
- L142-150 `static definition_stats(definition: ItemDefinition) -> String` — Every number an item changes, in one line, sorted so the same item always reads the same way.
- L154-157 `static tier_text(definition: ItemDefinition) -> String` — The word an item's tier is read by: Component or Finished.
- L161-164 `static scope_text(definition: ItemDefinition) -> String` — Whose numbers the item moves: the squad's or the enemy's.
- L168-171 `static scope_color(definition: ItemDefinition) -> Color` — The tone the side's badge wears: warm for the enemy's numbers, green for the squad's.
- L175-179 `static required_counts(recipe: PackedStringArray) -> Dictionary` — How many of each component a recipe consumes, so a recipe that needs two whetstones says two.

Uses: DebugMenuPopup, InventoryGridCanvas, ItemDefinition, ItemShapeIcon, ModifierKeys, TranslationLoader
Used by: Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

