<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`224` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: the item's own art and its footprint, its name, and the bare icons of the parts it is built from and of the numbers it moves.…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · Private Methods

Constants:
- L18 `HEIGHT: float = 146.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a picture, a two-line descript…
- L19 `PADDING: int = 10`
- L21 `COLUMN_GAP: int = 12` — The gap between the item's footprint and the words beside it.
- L25 `SHAPE_CELL: float = 14.0` — The footprint is one size for every item: a one-cell component is drawn at the same cell size as a three-cell one, in a box every shape shares, so the words nev…
- L26 `SHAPE_BOX: Vector2i = Vector2i(3, 3)`
- L29 `SHAPE_WIDTH: float = 44.0` — The column the footprint sits in, at the panel's right edge: one width for every item, so the words start at the same x whichever item is described.
- L32 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)` — The item's own art, on the left and bare: the panel is already the frame, so a box around the picture would only spend width the words need.
- L33 `NAME_FONT_SIZE: int = 13`
- L34 `ROW_FONT_SIZE: int = 12`
- L36 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L37 `SOURCE_EMPTY: String`

State:
- L42 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L44 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L48 `_shape: VBoxContainer`
- L49 `_icon: ItemShapeIcon`
- L50 `_art: TextureRect`
- L51 `_recipe_icons: HBoxContainer`
- L52 `_description: Label`
- L53 `_stats_row: Control`
- L54 `_empty: Label`
- L55 `_item_id: String = ""`
- L56 `_instance_id: int = 0`

Public API:
- L74-76 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L80-85 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, reading the instance `instance_id` when one is named.
- L89-90 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L94-95 `inspected_instance_id() -> int` — The instance the panel is reading, or 0 while it describes a definition alone.
- L171-199 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.

Private:
- L60-65 `_init`
- L68-69 `_ready`
- L99-163 `_build`
- L207-214 `_swap`
- L217-222 `_clear`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

