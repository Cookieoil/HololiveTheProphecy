<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryTooltipBuilder.gd` — `class_name InventoryTooltipBuilder` extends `RefCounted`

`193` lines · [back to the map](../../../CODEBASE_MAP.md)

> The rich card the hover slab draws for one item - a placed tile, a stash chip or a bench card: the item's art beside its name and the icons of the recipe it is…

Sections: Constants · Public Methods · Private Methods

Constants:
- L11 `CARD_WIDTH: float = 300.0`
- L12 `NAME_FONT_SIZE: int = 13`
- L13 `BODY_FONT_SIZE: int = 11`
- L14 `ART_SIZE: Vector2 = Vector2(52.0, 52.0)`
- L15 `ROW_GAP: int = 6`
- L16 `PIP_SIZE: float = 14.0`
- L17 `PIP_GAP: int = 3`
- L18 `PIP_FILLED: Color = InventoryGridCanvas.STONE_BG`
- L19 `PIP_EMPTY: Color = Color(0.10, 0.13, 0.17, 1.0)`
- L20 `PIP_BORDER: Color = InventoryGridCanvas.STONE_BORDER`
- L21 `PIP_EMPTY_BORDER: Color = Color(0.36, 0.42, 0.50, 0.85)`
- L25 `EFFECT_WRAP_CHARS: int = 42` — The display columns one effect line holds before it breaks: an autowrap label reports its height for a zero width, which would stretch the hover slab, so the ca…

Public API:
- L30-58 `static build(definitions: Dictionary, definition: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary) -> Control` — The card for `definition` with `stones` socketed and `bank` as the gain those stones already pay.
- L62-71 `static for_instance(definitions: Dictionary, inventory: GridInventory, instance: PlacedItem) -> Control` — The card for one placed or stashed instance, resolved against the bag it sits in.

Private:
- L75-79 `_wrap_effect`
- L82-108 `_wrap_paragraph`
- L111-115 `_display_width`
- L118-135 `_char_width`
- L138-167 `_title_row`
- L170-177 `_socket_row`
- L180-191 `_socket_pip`

Uses: GridInventory, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, PlacedItem, StoneEffect
Used by: GDTest/InventoryTooltipWrapTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryStashView.gd
Loads: —

