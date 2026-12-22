<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorRoster.gd` — `class_name UnitInspectorRoster` extends `VBoxContainer`

`177` lines · [back to the map](../../../CODEBASE_MAP.md)

> The navigation half of the docked unit frame: the two side tabs with their living counts and the portrait tiles of the row they open. A portrait is the label, s…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L12 `side_chosen(side: String)` — A side tab was pressed; the frame decides whether it can honour it.
- L14 `unit_chosen(unit: Unit)` — A portrait tile was pressed.

Constants:
- L18 `SIDE_ALLIES: String = "allies"`
- L19 `SIDE_ENEMIES: String = "enemies"`
- L20 `TAB_MIN_HEIGHT: float = 30.0`
- L21 `TILE_SIZE: float = 36.0`
- L22 `TILE_SEPARATION: int = 4`
- L23 `ROW_SEPARATION: int = 6`
- L24 `FONT_SIZE: int = 12`
- L26 `KEY_ALLIES: String = "ui.inventory.scope.allies"`
- L27 `SOURCE_ALLIES: String = "Allies"`
- L28 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L29 `SOURCE_ENEMIES: String = "Enemies"`
- L30 `KEY_STAT_HP: String = "ui.unit_inspector.stat.hp"`
- L31 `SOURCE_STAT_HP: String = "HP"`

State:
- L36 `tab_row: HBoxContainer`
- L37 `tile_row: HBoxContainer`
- L41 `_tabs: Array[Button] = []`
- L42 `_tiles: Array[Button] = []`

Public API:
- L69-77 `show_roster(side: String, allies: Array[Unit], enemies: Array[Unit], selected: Unit, portraits: Dictionary[Unit, Texture2D]) -> void` — Redraws both strips: the live count on each tab, the tiles of `side`, and which one is open.
- L81-82 `side_tabs() -> Array[Button]` — The two side tabs, Allies first.
- L86-87 `unit_tiles() -> Array[Button]` — The portrait tiles of the row on screen, in draw order.

Private:
- L47-63 `_init`
- L92-102 `_render_tabs`
- L105-134 `_render_tiles`
- L137-147 `_make_tab`
- L150-155 `_living`
- L158-161 `_name_of`
- L164-165 `_copy`
- L170-171 `_on_tab_pressed`
- L174-175 `_on_tile_pressed`

Uses: TranslationLoader, Unit, UnitInspectorChrome
Used by: Scenes/HUD/UnitInspectorPanel.gd
Loads: —

