<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryItemVisuals.gd` — `class_name InventoryItemVisuals` extends `RefCounted`

`266` lines · [back to the map](../../../CODEBASE_MAP.md)

> The small factories the shared inventory draws its items with: a shape icon, a tag pill, the line that says what an item changes, and the words that go with the…

Sections: Constants · Public Methods · Private Methods

Constants:
- L13 `TAG_ICON_SIZE: float = 16.0` — The square a tag's icon is drawn in. Big enough to read on its own, with no pill around it: the interface shows the item's own art and puts the name on a hover…
- L14 `TAG_ICON_NAME: String = "TagIcon"`
- L16 `STAT_GAP: int = 3` — The gap between a stat's icon and its number, and between two stats.
- L17 `STAT_ROW_GAP: int = 10`
- L18 `RECIPE_GAP: int = 3`
- L21 `TAG_ART_COMPONENT: Texture2D` — The two stand-ins the whole interface draws while the art pass is pending: the same pair the top bar, the status strip and the quick-cast bolts already use, so…
- L22 `TAG_ART_FINISHED: Texture2D`
- L23 `OK_COLOR: Color = Color(0.45, 0.85, 0.58)`
- L24 `SHORT_COLOR: Color = Color(0.88, 0.55, 0.45)`
- L25 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L26 `MUTED_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L27 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L29 `KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"`
- L30 `SOURCE_BUILT_FROM: String = "Built from %s"`
- L31 `KEY_USED_IN: String = "ui.inventory.inspect.used_in"`
- L32 `SOURCE_USED_IN: String = "Used in %s"`
- L33 `KEY_SOCKET_EMPTY: String = "ui.inventory.stone.empty"`
- L34 `SOURCE_SOCKET_EMPTY: String = "Empty stone slot"`
- L35 `KEY_SOCKET_PRIMARY: String = "ui.inventory.stone.primary"`
- L36 `SOURCE_SOCKET_PRIMARY: String = "Primary stone slot"`
- L37 `KEY_SOCKET_SECONDARY: String = "ui.inventory.stone.secondary"`
- L38 `SOURCE_SOCKET_SECONDARY: String = "Secondary stone slot"`
- L43 `STAT_LABELS: Dictionary = {` — What each modifier key is called in a summary line, as `[key, english]` so the line reads in the player's language while the number stays the number the pipelin…
- L54 `STAT_ART: Dictionary = {` — The stand-in art one stat's bare icon wears, keyed by the key's prefix.

Public API:
- L64-65 `static copy(key: String, source: String) -> String` — Interface copy in the player's language, with the English source as the fallback.
- L69-75 `static label(text: String, font_size: int, color: Color) -> Label` — A label that never eats a click aimed past it.
- L79-84 `static wrapped_label(text: String, font_size: int, color: Color, node_name: String) -> Label` — A label that wraps into the width it is given, so a long description never widens its panel.
- L88-98 `static shape_icon(definitions: Dictionary, item_id: String, cell_size: float, rotation: int = 0) -> ItemShapeIcon` — The silhouette of `item_id`, at `cell_size`, turned `rotation` quarter turns.
- L102-106 `static fill_for(definitions: Dictionary, item_id: String) -> Color` — The fill an item wears: the finished tone for a built item, the component tone otherwise.
- L114-126 `static tag_icon(art: Texture2D, tooltip: String) -> TextureRect` — A bare icon with its name on a hover instead of in a pill beside it. The tag's own art is untinted, and the words live in `tooltip_text` where the interface's o…
- L131-141 `static recipe_icon_row(definitions: Dictionary, item_ids: PackedStringArray) -> Control` — The tile an item's recipe wears, in the order the recipe names its parts: `[armour] + [armour]`, each carrying that component's own name. A component shows noth…
- L146-156 `static stat_icon_row(totals: Dictionary) -> Control` — The numbers an item changes as bare icons with their values beside them - what a card's stat row says without a word of prose. Empty when the item changes nothi…
- L161-164 `static tier_art(definition: ItemDefinition) -> Texture2D` — The placeholder art an item wears: the finished tone holds the second stand-in, so the two tiers stay distinguishable before either word is read.
- L168-170 `static item_name(definitions: Dictionary, item_id: String) -> String` — The name a player reads for `item_id`, or the id itself when the run does not carry it.
- L174-178 `static names(definitions: Dictionary, item_ids: PackedStringArray) -> String` — Several item ids as one line - `Whetstone + Whetstone + Banner` - for a recipe or an upgrade.
- L182-190 `static stat_text(key: String, raw_amount: Variant) -> String` — One modifier as the player reads it: a flat amount adds, a multiplier scales.
- L194-200 `static stat_parts(totals: Dictionary) -> PackedStringArray` — Every number the squad gets, one pill per modifier, sorted so the line never reorders.
- L205-219 `static recipe_text(definitions: Dictionary, definition: ItemDefinition) -> String` — What the item is made of, or what it is a part of: the recipe relation is the one thing a player choosing between two components needs and the cards cannot show…
- L225-226 `static proc_text(definitions: Dictionary, definition: ItemDefinition, stones: Array[PlacedItem]) -> String` — The proc the item actually resolves - "Single attacks have a 30 percent chance to inflict 2 Gloom and grant 1 Regeneration." - with every stone socketed in it f…
- L230-234 `static required_counts(recipe: PackedStringArray) -> Dictionary` — How many of each component a recipe consumes, so a recipe that needs two whetstones says two.
- L258-262 `static stat_art(key: String) -> Texture2D` — The stand-in art one stat's bare icon wears. An unknown key falls back to the component stand-in, so a hand edit that names a new modifier still draws something…

Private:
- L240-253 `_stat_tile`

Uses: DebugMenuPopup, InventoryGridCanvas, ItemDefinition, ItemProcResolver, ItemShapeIcon, ModifierKeys, PlacedItem, TranslationLoader
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryPopup.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

