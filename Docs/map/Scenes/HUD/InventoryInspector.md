<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`371` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: its footprint and the item's own art, its name, the bare icons of the parts it is built from, the bare icons of the numbers it…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · (+2 more)

Signals:
- L19 `socket_pressed(slot: int)` — The player pressed stone slot `slot`. Nothing has moved yet.

Constants:
- L26 `HEIGHT: float = 184.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a description, the stat row, t…
- L27 `PADDING: int = 10`
- L29 `COLUMN_GAP: int = 12` — The gap between the item's footprint and the words beside it.
- L33 `SHAPE_CELL: float = 14.0` — The column on the left is the item's footprint, and it is one size for every item: a one-cell component is drawn at the same cell size as a three-cell one, in a…
- L34 `SHAPE_BOX: Vector2i = Vector2i(3, 3)`
- L37 `SHAPE_WIDTH: float = 44.0` — Left-aligned with the name above it, so the footprint reads as the item's picture beside the item's words rather than as a separate badge.
- L40 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)` — The item's own art, on the right and bare: the panel is already the frame, so a box around the picture would only spend width the words need.
- L42 `SOCKET_SIZE: Vector2 = Vector2(30.0, 30.0)` — One stone socket's square. Big enough to take a click, small enough that two fit beside the text.
- L43 `SOCKET_GAP: int = 6`
- L44 `NAME_FONT_SIZE: int = 13`
- L45 `ROW_FONT_SIZE: int = 12`
- L46 `SMALL_FONT_SIZE: int = 11`
- L50 `SOCKET_PRIMARY_BG: Color = Color(0.13, 0.21, 0.26, 1.0)` — The primary slot carries the stone's whole effect and every later slot only adds a smaller amount, so the first one is drawn white against the muted rest: the d…
- L51 `SOCKET_PRIMARY_BORDER: Color = Color.WHITE`
- L52 `SOCKET_PRIMARY_WIDTH: int = 2`
- L53 `SOCKET_SECONDARY_BG: Color = InventoryChrome.WELL_BG`
- L54 `SOCKET_SECONDARY_BORDER: Color = InventoryChrome.WELL_BORDER`
- L55 `SOCKET_SECONDARY_WIDTH: int = 1`
- L57 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L58 `SOURCE_EMPTY: String`
- L59 `KEY_SOCKET_PRIMARY: String = "ui.inventory.stone.primary"`
- L60 `SOURCE_SOCKET_PRIMARY: String = "Primary stone slot - the full effect"`
- L61 `KEY_SOCKET_SECONDARY: String = "ui.inventory.stone.secondary"`
- L62 `SOURCE_SOCKET_SECONDARY: String`

State:
- L67 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L69 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L73 `_shape: VBoxContainer`
- L74 `_icon: ItemShapeIcon`
- L75 `_art: TextureRect`
- L76 `_recipe_icons: HBoxContainer`
- L77 `_description: Label`
- L78 `_stats_row: Control`
- L79 `_proc_label: Label`
- L80 `_sockets: HBoxContainer`
- L81 `_recipe_line: Label`
- L82 `_empty: Label`
- L83 `_item_id: String = ""`
- L84 `_instance_id: int = 0`

Public API:
- L102-104 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L108-113 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, and reads the stones socketed into `instance_id` when one is named.
- L117-118 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L122-123 `inspected_instance_id() -> int` — The instance whose stones the panel is reading, or 0 while it describes a definition alone.
- L127-130 `socket_button(slot: int) -> Button` — The stone socket of `slot`, so tooling can press the real one.
- L134-135 `socket_count() -> int` — How many stone sockets the described item offers, or 0 while nothing is described.
- L226-270 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L368-369 `proc_text() -> String` — The proc sentence on screen, as a player reads it.

Private:
- L88-93 `_init`
- L96-97 `_ready`
- L140-218 `_build`
- L278-282 `_stones_of`
- L287-290 `_refresh_sockets`
- L293-319 `_socket_button`
- L322-331 `_socket_box`
- L334-337 `_stone_at`
- L342-349 `_swap`
- L352-357 `_clear`
- L362-363 `_on_socket_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

