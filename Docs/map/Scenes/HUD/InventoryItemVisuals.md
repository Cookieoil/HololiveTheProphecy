<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryItemVisuals.gd` — `class_name InventoryItemVisuals` extends `RefCounted`

`218` lines · [back to the map](../../../CODEBASE_MAP.md)

> The small factories the shared inventory draws its items with: a shape icon, a tag pill, the line that says what an item changes, and the words that go with the…

Sections: Constants · Public Methods

Constants:
- L11 `BADGE_ALPHA: float = 0.18`
- L12 `BADGE_PAD: float = 6.0`
- L13 `CORNER_RADIUS: int = 2`
- L15 `TAG_ICON_SIZE: float = 13.0` — The square a tag's placeholder icon is drawn in, and the pill's top and bottom breathing room.
- L16 `TAG_PAD_V: float = 2.0`
- L17 `TAG_ICON_NAME: String = "TagIcon"`
- L20 `TAG_ART_COMPONENT: Texture2D` — The two stand-ins the whole interface draws while the art pass is pending: the same pair the top bar, the status strip and the quick-cast bolts already use, so…
- L21 `TAG_ART_FINISHED: Texture2D`
- L22 `OK_COLOR: Color = Color(0.45, 0.85, 0.58)`
- L23 `SHORT_COLOR: Color = Color(0.88, 0.55, 0.45)`
- L24 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L25 `MUTED_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L27 `KEY_TIER_COMPONENT: String = "ui.inventory.tier.component"`
- L28 `SOURCE_TIER_COMPONENT: String = "Component"`
- L29 `KEY_TIER_FINISHED: String = "ui.inventory.tier.finished"`
- L30 `SOURCE_TIER_FINISHED: String = "Finished"`
- L31 `KEY_SCOPE_ALLIES: String = "ui.inventory.scope.allies"`
- L32 `SOURCE_SCOPE_ALLIES: String = "Allies"`
- L33 `KEY_SCOPE_ENEMIES: String = "ui.inventory.scope.enemies"`
- L34 `SOURCE_SCOPE_ENEMIES: String = "Enemies"`
- L38 `STAT_LABELS: Dictionary = {` — What each modifier key is called in a summary line, as `[key, english]` so the line reads in the player's language while the number stays the number the pipelin…

Public API:
- L52-53 `static copy(key: String, source: String) -> String` — Interface copy in the player's language, with the English source as the fallback.
- L57-63 `static label(text: String, font_size: int, color: Color) -> Label` — A label that never eats a click aimed past it.
- L67-72 `static wrapped_label(text: String, font_size: int, color: Color, node_name: String) -> Label` — A label that wraps into the width it is given, so a long description never widens its panel.
- L76-86 `static shape_icon(definitions: Dictionary, item_id: String, cell_size: float, rotation: int = 0) -> ItemShapeIcon` — The silhouette of `item_id`, at `cell_size`, turned `rotation` quarter turns.
- L90-94 `static fill_for(definitions: Dictionary, item_id: String) -> Color` — The fill an item wears: the finished tone for a built item, the component tone otherwise.
- L99-124 `static icon_badge(art: Texture2D, tint: Color, tooltip: String) -> Control` — A tinted outline pill carrying a placeholder icon instead of the tag's own word. The tooltip holds the name, so the pill still says what it means while the art…
- L128-131 `static tier_art(definition: ItemDefinition) -> Texture2D` — The placeholder art an item's tier tag draws: the finished tone wears the second stand-in.
- L136-139 `static scope_art(definition: ItemDefinition) -> Texture2D` — The placeholder art the side tag draws. An item that speaks to the enemies wears the other one, so the two pills stay distinguishable before either tint is read…
- L143-145 `static item_name(definitions: Dictionary, item_id: String) -> String` — The name a player reads for `item_id`, or the id itself when the run does not carry it.
- L149-153 `static names(definitions: Dictionary, item_ids: PackedStringArray) -> String` — Several item ids as one line - `Whetstone + Whetstone + Banner` - for a recipe or an upgrade.
- L157-165 `static stat_text(key: String, raw_amount: Variant) -> String` — One modifier as the player reads it: a flat amount adds, a multiplier scales.
- L169-175 `static stat_parts(totals: Dictionary) -> PackedStringArray` — Every number the squad gets, one pill per modifier, sorted so the line never reorders.
- L179-187 `static definition_stats(definition: ItemDefinition) -> String` — Every number an item changes, in one line, sorted so the same item always reads the same way.
- L191-194 `static tier_text(definition: ItemDefinition) -> String` — The word an item's tier is read by: Component or Finished.
- L198-201 `static scope_text(definition: ItemDefinition) -> String` — Whose numbers the item moves: the squad's or the enemy's.
- L205-208 `static scope_color(definition: ItemDefinition) -> Color` — The tone the side's badge wears: warm for the enemy's numbers, green for the squad's.
- L212-216 `static required_counts(recipe: PackedStringArray) -> Dictionary` — How many of each component a recipe consumes, so a recipe that needs two whetstones says two.

Uses: DebugMenuPopup, InventoryGridCanvas, ItemDefinition, ItemShapeIcon, ModifierKeys, TranslationLoader
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryPopup.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

