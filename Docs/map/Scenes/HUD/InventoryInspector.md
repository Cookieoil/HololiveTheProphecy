<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`386` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: the item's own art and its footprint, its name, and the bare icons of the parts it is built from and of the numbers it moves.…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · (+2 more)

Signals:
- L16 `socket_pressed(slot: int)` — A socket was pressed. The window decides whether that fills it from the hand or empties it.

Constants:
- L25 `HEIGHT: float = 204.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a picture, the numbers it move…
- L26 `PADDING: int = 10`
- L28 `COLUMN_GAP: int = 12` — The gap between the item's footprint and the words beside it.
- L32 `SHAPE_CELL: float = 14.0` — The footprint is one size for every item: a one-cell component is drawn at the same cell size as a three-cell one, in a box every shape shares, so the words nev…
- L33 `SHAPE_BOX: Vector2i = Vector2i(3, 3)`
- L36 `SHAPE_WIDTH: float = 44.0` — The column the footprint sits in, at the panel's right edge: one width for every item, so the words start at the same x whichever item is described.
- L39 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)` — The item's own art, on the left and bare: the panel is already the frame, so a box around the picture would only spend width the words need.
- L40 `NAME_FONT_SIZE: int = 13`
- L41 `ROW_FONT_SIZE: int = 12`
- L43 `SOCKET_SIZE: Vector2 = Vector2(26.0, 26.0)` — A socket is a square the stone drops into, the same shape as a grid cell.
- L44 `SOCKET_GAP: int = 6`
- L45 `SOCKET_LABEL_FONT_SIZE: int = 10`
- L46 `SOCKET_PRIMARY_BG: Color = Color(0.16, 0.22, 0.30, 1.0)`
- L47 `SOCKET_SECONDARY_BG: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L48 `SOCKET_PRIMARY_BORDER: Color = Color(0.55, 0.80, 0.95, 0.95)`
- L49 `SOCKET_SECONDARY_BORDER: Color = Color(0.34, 0.44, 0.56, 0.95)`
- L50 `SOCKET_BORDER_WIDTH: int = 2`
- L52 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L53 `SOURCE_EMPTY: String`
- L54 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L55 `SOURCE_ENEMIES: String = "Enemies"`

State:
- L60 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L62 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L66 `_shape: VBoxContainer`
- L67 `_icon: ItemShapeIcon`
- L68 `_art: TextureRect`
- L69 `_recipe_icons: HBoxContainer`
- L70 `_description: Label`
- L71 `_stats_row: Control`
- L72 `_sockets: HBoxContainer`
- L73 `_empty: Label`
- L74 `_item_id: String = ""`
- L75 `_instance_id: int = 0`

Public API:
- L93-95 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L99-104 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, reading the instance `instance_id` when one is named.
- L108-109 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L113-114 `inspected_instance_id() -> int` — The instance the panel is reading, or 0 while it describes a definition alone.
- L193-233 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L237-240 `socket_button(slot: int) -> Button` — The socket button of one slot, so tooling can press the real one instead of calling the handler.
- L246-253 `socket_at(point: Vector2) -> int` — The slot whose socket button contains `point`, or -1. Read by the window when a carried stone is let go over the panel, so a drop on a socket fills that socket…

Private:
- L79-84 `_init`
- L87-88 `_ready`
- L118-185 `_build`
- L261-267 `_stones_of`
- L271-277 `_bank_of`
- L282-293 `_stat_row_of`
- L298-307 `_effect_text`
- L312-315 `_refresh_sockets`
- L318-346 `_socket_button`
- L350-359 `_socket_box`
- L364-371 `_swap`
- L374-379 `_clear`
- L383-384 `_on_socket_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem, StoneEffect, StoneText
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

