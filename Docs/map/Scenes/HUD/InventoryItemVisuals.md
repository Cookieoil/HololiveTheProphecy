<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryItemVisuals.gd` — `class_name InventoryItemVisuals` extends `RefCounted`

`282` lines · [back to the map](../../../CODEBASE_MAP.md)

> The small factories the shared inventory draws its items with: a shape icon, a tag pill, the line that says what an item changes, and the words that go with the…

Sections: Constants · Public Methods · Private Methods

Constants:
- L13 `TAG_ICON_SIZE: float = 16.0` — The square a tag's icon is drawn in. Big enough to read on its own, with no pill around it: the interface shows the item's own art and puts the name on a hover…
- L14 `TAG_ICON_NAME: String = "TagIcon"`
- L16 `STAT_GAP: int = 3` — The gap between a stat's icon and its number, and between two stats.
- L17 `STAT_ROW_GAP: int = 10`
- L19 `STAT_FONT_SIZE: int = 11` — The size the phrase `+ 4 [icon] damage` is drawn at, in every view that lists a number.
- L20 `RECIPE_GAP: int = 3`
- L24 `CHIP_HEIGHT: float = 40.0` — The chip a stashed item wears: its own shape beside its plain name, in a box filled with the item's tier tone. The tray draws one per stashed item and the carri…
- L25 `CHIP_CELL: float = 8.0`
- L26 `CHIP_GAP: int = 6`
- L27 `CHIP_PAD_H: float = 8.0`
- L28 `CHIP_PAD_V: float = 5.0`
- L29 `CHIP_FONT_SIZE: int = 12`
- L32 `TAG_ART_COMPONENT: Texture2D` — The two stand-ins the whole interface draws while the art pass is pending: the same pair the top bar, the status strip and the quick-cast bolts already use, so…
- L33 `TAG_ART_FINISHED: Texture2D`
- L34 `OK_COLOR: Color = Color(0.45, 0.85, 0.58)`
- L35 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L36 `MUTED_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L37 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L42 `STAT_LABELS: Dictionary = {` — What each modifier key is called in a summary line, as `[key, english]` so the line reads in the player's language while the number stays the number the pipelin…
- L53 `STAT_ART: Dictionary = {` — The stand-in art one stat's bare icon wears, keyed by the key's prefix.

Public API:
- L63-64 `static copy(key: String, source: String) -> String` — Interface copy in the player's language, with the English source as the fallback.
- L68-74 `static label(text: String, font_size: int, color: Color) -> Label` — A label that never eats a click aimed past it.
- L78-83 `static wrapped_label(text: String, font_size: int, color: Color, node_name: String) -> Label` — A label that wraps into the width it is given, so a long description never widens its panel.
- L88-104 `static shape_icon(definitions: Dictionary, item_id: String, cell_size: float, rotation: int = 0, box_cells: Vector2i = Vector2i.ZERO) -> ItemShapeIcon` — The silhouette of `item_id`, at `cell_size`, turned `rotation` quarter turns. `box_cells` reserves a fixed box for the drawing, so a one-cell item's silhouette…
- L109-130 `static chip_panel(definitions: Dictionary, item_id: String) -> PanelContainer` — A stash chip for `item_id`, ready to be dropped into the tray or hung on the pointer. Display only and input-free: the tray wires the press, because a chip in t…
- L136-137 `static fill_for(definitions: Dictionary, item_id: String) -> Color` — The fill an item wears: the finished tone for a built item, the warm stone tone for a socketable one, the component tone otherwise. Delegated to `InventoryGridC…
- L145-156 `static tag_icon(art: Texture2D, tooltip: String) -> TextureRect` — A bare icon with its name on a hover instead of in a pill beside it. The tag's own art is untinted, and the words live in `tooltip_text` where the interface's o…
- L161-171 `static recipe_icon_row(definitions: Dictionary, item_ids: PackedStringArray) -> Control` — The tile an item's recipe wears, in the order the recipe names its parts: `[armour] + [armour]`, each carrying that component's own name. A component shows noth…
- L178-186 `static stat_row(totals: Dictionary) -> Control` — The numbers an item changes, one tile per stat, in the phrase every inventory view reads them in: `+ 4 [icon] damage`. The signed amount leads because it is the…
- L191-200 `static effect_text(definition: ItemDefinition, stones: Array[ItemDefinition]) -> String` — The composed effect line an item and its socket row read as: the compiled mechanic, then a stone's own note when the described item is one. Shared by the item p…
- L205-208 `static tier_art(definition: ItemDefinition) -> Texture2D` — The placeholder art an item wears: the finished tone holds the second stand-in, so the two tiers stay distinguishable before either word is read.
- L214-217 `static tier_art_tint(definition: ItemDefinition) -> Color` — The tint that stand-in art is drawn with. The picture itself is the same stand-in for every tier until the art pass, so a stone wears the gold of its cells inst…
- L221-223 `static item_name(definitions: Dictionary, item_id: String) -> String` — The name a player reads for `item_id`, or the id itself when the run does not carry it.
- L227-228 `static stat_text(key: String, raw_amount: Variant) -> String` — One stat as the phrase a tile draws, for a tooltip or a test: `+ 4 damage`.
- L234-239 `static stat_amount(key: String, raw_amount: Variant) -> String` — The signed amount a stat moves by - `+ 4`, `- 1` - or the ratio a multiplier applies. Every number the inventory ships is additive, so a flat amount is a count…
- L244-248 `static stat_name(key: String) -> String` — What a stat is called in the readout: lowercase, because the phrase reads as a unit (`+ 4 damage`), and a key nothing names falls back to the key itself so a ha…
- L253-257 `static stat_art(key: String) -> Texture2D` — The stand-in art one stat's bare icon wears. An unknown key falls back to the component stand-in, so a hand edit that names a new modifier still draws something…

Private:
- L261-267 `_sorted_keys`
- L270-278 `_stat_tile`

Uses: DebugMenuPopup, InventoryChrome, InventoryGridCanvas, ItemDefinition, ItemShapeIcon, ModifierKeys, StoneText, TranslationLoader
Used by: GDTest/HudTooltipTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryHeaderView.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventorySidebar.gd, Scenes/HUD/InventoryStashView.gd, Scenes/HUD/InventoryTooltipBuilder.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

