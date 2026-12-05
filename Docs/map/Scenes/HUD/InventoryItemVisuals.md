<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryItemVisuals.gd` — `class_name InventoryItemVisuals` extends `RefCounted`

`293` lines · [back to the map](../../../CODEBASE_MAP.md)

> The small factories the shared inventory draws its items with: a shape icon, a tag pill, the line that says what an item changes, and the words that go with the…

Sections: Constants · Public Methods · Private Methods

Constants:
- L13 `TAG_ICON_SIZE: float = 16.0` — The square a tag's icon is drawn in. Big enough to read on its own, with no pill around it: the interface shows the item's own art and puts the name on a hover…
- L14 `TAG_ICON_NAME: String = "TagIcon"`
- L16 `STAT_GAP: int = 3` — The gap between a stat's icon and its number, and between two stats.
- L17 `STAT_ROW_GAP: int = 10`
- L18 `RECIPE_GAP: int = 3`
- L22 `CHIP_HEIGHT: float = 40.0` — The chip a stashed item wears: its own shape beside its plain name, in a box filled with the item's tier tone. The tray draws one per stashed item and the carri…
- L23 `CHIP_CELL: float = 8.0`
- L24 `CHIP_GAP: int = 6`
- L25 `CHIP_PAD_H: float = 8.0`
- L26 `CHIP_PAD_V: float = 5.0`
- L27 `CHIP_FONT_SIZE: int = 12`
- L30 `TAG_ART_COMPONENT: Texture2D` — The two stand-ins the whole interface draws while the art pass is pending: the same pair the top bar, the status strip and the quick-cast bolts already use, so…
- L31 `TAG_ART_FINISHED: Texture2D`
- L32 `OK_COLOR: Color = Color(0.45, 0.85, 0.58)`
- L33 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L34 `MUTED_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L35 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L37 `KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"`
- L38 `SOURCE_BUILT_FROM: String = "Built from %s"`
- L39 `KEY_USED_IN: String = "ui.inventory.inspect.used_in"`
- L40 `SOURCE_USED_IN: String = "Used in %s"`
- L45 `STAT_LABELS: Dictionary = {` — What each modifier key is called in a summary line, as `[key, english]` so the line reads in the player's language while the number stays the number the pipelin…
- L56 `STAT_ART: Dictionary = {` — The stand-in art one stat's bare icon wears, keyed by the key's prefix.

Public API:
- L66-67 `static copy(key: String, source: String) -> String` — Interface copy in the player's language, with the English source as the fallback.
- L71-77 `static label(text: String, font_size: int, color: Color) -> Label` — A label that never eats a click aimed past it.
- L81-86 `static wrapped_label(text: String, font_size: int, color: Color, node_name: String) -> Label` — A label that wraps into the width it is given, so a long description never widens its panel.
- L91-107 `static shape_icon(definitions: Dictionary, item_id: String, cell_size: float, rotation: int = 0, box_cells: Vector2i = Vector2i.ZERO) -> ItemShapeIcon` — The silhouette of `item_id`, at `cell_size`, turned `rotation` quarter turns. `box_cells` reserves a fixed box for the drawing, so a one-cell item's silhouette…
- L112-131 `static chip_panel(definitions: Dictionary, item_id: String) -> PanelContainer` — A stash chip for `item_id`, ready to be dropped into the tray or hung on the pointer. Display only and input-free: the tray wires the press, because a chip in t…
- L135-139 `static fill_for(definitions: Dictionary, item_id: String) -> Color` — The fill an item wears: the finished tone for a built item, the component tone otherwise.
- L147-159 `static tag_icon(art: Texture2D, tooltip: String) -> TextureRect` — A bare icon with its name on a hover instead of in a pill beside it. The tag's own art is untinted, and the words live in `tooltip_text` where the interface's o…
- L164-174 `static recipe_icon_row(definitions: Dictionary, item_ids: PackedStringArray) -> Control` — The tile an item's recipe wears, in the order the recipe names its parts: `[armour] + [armour]`, each carrying that component's own name. A component shows noth…
- L179-189 `static stat_icon_row(totals: Dictionary) -> Control` — The numbers an item changes as bare icons with their values beside them - what a card's stat row says without a word of prose. Empty when the item changes nothi…
- L194-197 `static tier_art(definition: ItemDefinition) -> Texture2D` — The placeholder art an item wears: the finished tone holds the second stand-in, so the two tiers stay distinguishable before either word is read.
- L201-203 `static item_name(definitions: Dictionary, item_id: String) -> String` — The name a player reads for `item_id`, or the id itself when the run does not carry it.
- L207-211 `static names(definitions: Dictionary, item_ids: PackedStringArray) -> String` — Several item ids as one line - `Whetstone + Whetstone + Banner` - for a recipe or an upgrade.
- L216-224 `static stat_text(key: String, raw_amount: Variant) -> String` — One modifier as the player reads it. Every number the inventory ships is additive, so it reads as a signed amount: `+3`, or `-1` for a value that makes the squa…
- L228-234 `static stat_parts(totals: Dictionary) -> PackedStringArray` — Every number the squad gets, one pill per modifier, sorted so the line never reorders.
- L239-253 `static recipe_text(definitions: Dictionary, definition: ItemDefinition) -> String` — What the item is made of, or what it is a part of: the recipe relation is the one thing a player choosing between two components needs and the cards cannot show…
- L259-260 `static proc_text(definitions: Dictionary, definition: ItemDefinition, stones: Array[PlacedItem]) -> String` — The proc the item actually resolves - "Single attacks have a 30 percent chance to inflict 2 Gloom and grant 1 Regeneration." - with every stone socketed in it f…
- L285-289 `static stat_art(key: String) -> Texture2D` — The stand-in art one stat's bare icon wears. An unknown key falls back to the component stand-in, so a hand edit that names a new modifier still draws something…

Private:
- L267-280 `_stat_tile`

Uses: DebugMenuPopup, InventoryChrome, InventoryGridCanvas, ItemDefinition, ItemProcResolver, ItemShapeIcon, ModifierKeys, PlacedItem, TranslationLoader
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

