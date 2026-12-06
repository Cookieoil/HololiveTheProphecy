<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`375` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: the item's own art and its footprint, its name, and the bare icons of the parts it is built from and of the numbers it moves.…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · (+2 more)

Signals:
- L16 `socket_pressed(slot: int)` — A socket was pressed. The window decides whether that fills it from the hand or empties it.

Constants:
- L23 `HEIGHT: float = 184.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a picture, a two-line descript…
- L24 `PADDING: int = 10`
- L26 `COLUMN_GAP: int = 12` — The gap between the item's footprint and the words beside it.
- L30 `SHAPE_CELL: float = 14.0` — The footprint is one size for every item: a one-cell component is drawn at the same cell size as a three-cell one, in a box every shape shares, so the words nev…
- L31 `SHAPE_BOX: Vector2i = Vector2i(3, 3)`
- L34 `SHAPE_WIDTH: float = 44.0` — The column the footprint sits in, at the panel's right edge: one width for every item, so the words start at the same x whichever item is described.
- L37 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)` — The item's own art, on the left and bare: the panel is already the frame, so a box around the picture would only spend width the words need.
- L38 `NAME_FONT_SIZE: int = 13`
- L39 `ROW_FONT_SIZE: int = 12`
- L41 `SOCKET_SIZE: Vector2 = Vector2(26.0, 26.0)` — A socket is a square the stone drops into, the same shape as a grid cell.
- L42 `SOCKET_GAP: int = 6`
- L43 `SOCKET_LABEL_FONT_SIZE: int = 10`
- L44 `SOCKET_PRIMARY_BG: Color = Color(0.16, 0.22, 0.30, 1.0)`
- L45 `SOCKET_SECONDARY_BG: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L46 `SOCKET_PRIMARY_BORDER: Color = Color(0.55, 0.80, 0.95, 0.95)`
- L47 `SOCKET_SECONDARY_BORDER: Color = Color(0.34, 0.44, 0.56, 0.95)`
- L48 `SOCKET_BORDER_WIDTH: int = 2`
- L50 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L51 `SOURCE_EMPTY: String`

State:
- L56 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L58 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L62 `_shape: VBoxContainer`
- L63 `_icon: ItemShapeIcon`
- L64 `_art: TextureRect`
- L65 `_recipe_icons: HBoxContainer`
- L66 `_description: Label`
- L67 `_stats_row: Control`
- L68 `_sockets: HBoxContainer`
- L69 `_empty: Label`
- L70 `_item_id: String = ""`
- L71 `_instance_id: int = 0`

Public API:
- L89-91 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L95-100 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, reading the instance `instance_id` when one is named.
- L104-105 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L109-110 `inspected_instance_id() -> int` — The instance the panel is reading, or 0 while it describes a definition alone.
- L189-229 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L233-236 `socket_button(slot: int) -> Button` — The socket button of one slot, so tooling can press the real one instead of calling the handler.
- L242-249 `socket_at(point: Vector2) -> int` — The slot whose socket button contains `point`, or -1. Read by the window when a carried stone is let go over the panel, so a drop on a socket fills that socket…

Private:
- L75-80 `_init`
- L83-84 `_ready`
- L114-181 `_build`
- L257-263 `_stones_of`
- L269-280 `_effect_text`
- L285-292 `_stone_socket_lines`
- L295-299 `_stone_line`
- L304-307 `_refresh_sockets`
- L310-336 `_socket_button`
- L339-348 `_socket_box`
- L353-360 `_swap`
- L363-368 `_clear`
- L372-373 `_on_socket_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem, StoneEffect
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

