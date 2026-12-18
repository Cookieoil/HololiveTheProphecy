<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryBonusView.gd` — `class_name InventoryBonusView` extends `VBoxContainer`

`81` lines · [back to the map](../../../CODEBASE_MAP.md)

> The squad bonus: what the items placed in the bag add to every ally, and - kept apart, because it is not a bonus - what they take off the enemy side. Drawn as t…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L16 `ROW_FONT_SIZE: int = 11`
- L17 `ROW_SEPARATION: int = 4`
- L18 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L20 `KEY_EMPTY: String = "ui.inventory.summary.empty"`
- L21 `SOURCE_EMPTY: String`
- L22 `KEY_ENEMIES: String = "ui.inventory.summary.enemies"`
- L23 `SOURCE_ENEMIES: String = "Enemy side"`

State:
- L28 `state: GameState` — The run whose bag is being read. Set by `setup`.

Public API:
- L40-42 `setup(run: GameState) -> void` — Binds the view to `run` and redraws it.
- L47-72 `refresh() -> void` — Redraws the numbers from the bag as it stands. Cheap enough to run on every change: it rebuilds a handful of tiles, never the bag.

Private:
- L32-35 `_init`
- L76-79 `_clear`

Uses: DebugMenuPopup, GameState, InventoryItemVisuals, ItemDefinition
Used by: GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventorySidebar.gd
Loads: —

