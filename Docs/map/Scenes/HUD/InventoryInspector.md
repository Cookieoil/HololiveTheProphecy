<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`377` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: its name, the bare icons of the parts it is built from, the bare icons of the numbers it moves, the proc it resolves with its…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · (+2 more)

Signals:
- L15 `socket_pressed(slot: int)` — The player pressed stone slot `slot`. Nothing has moved yet.

Constants:
- L22 `HEIGHT: float = 136.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a two-line description, a two-…
- L23 `PADDING: int = 10`
- L25 `COLUMN_GAP: int = 14` — The gap between the art, the text and the shape column.
- L28 `ART_FRAME: Vector2 = Vector2(80.0, 96.0)` — The framed square the item's stand-in art sits in, on the left. Fixed, so the text column starts at the same x for an item with sockets and an item without one.
- L29 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)`
- L30 `ART_PAD: int = 4`
- L33 `SHAPE_CELL: float = 12.0` — The column on the right - the item's footprint over its stone sockets - is a fixed width for the same reason the art is: two 30 px slots and the gap between the…
- L34 `RIGHT_COLUMN_WIDTH: float = 68.0`
- L36 `SOCKET_SIZE: Vector2 = Vector2(30.0, 30.0)` — One stone socket's square. Big enough to take a click, small enough that two fit beside the text.
- L37 `SOCKET_GAP: int = 6`
- L38 `NAME_FONT_SIZE: int = 13`
- L39 `ROW_FONT_SIZE: int = 12`
- L40 `SMALL_FONT_SIZE: int = 11`
- L44 `SOCKET_PRIMARY_BG: Color = Color(0.13, 0.21, 0.26, 1.0)` — The primary slot carries the stone's whole effect and every later slot only adds a smaller amount, so the first one is drawn white against the muted rest: the d…
- L45 `SOCKET_PRIMARY_BORDER: Color = Color.WHITE`
- L46 `SOCKET_PRIMARY_WIDTH: int = 2`
- L47 `SOCKET_SECONDARY_BG: Color = InventoryChrome.WELL_BG`
- L48 `SOCKET_SECONDARY_BORDER: Color = InventoryChrome.WELL_BORDER`
- L49 `SOCKET_SECONDARY_WIDTH: int = 1`
- L51 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L52 `SOURCE_EMPTY: String`
- L53 `KEY_SOCKET_PRIMARY: String = "ui.inventory.stone.primary"`
- L54 `SOURCE_SOCKET_PRIMARY: String = "Primary stone slot - the full effect"`
- L55 `KEY_SOCKET_SECONDARY: String = "ui.inventory.stone.secondary"`
- L56 `SOURCE_SOCKET_SECONDARY: String`

State:
- L61 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L63 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L67 `_art: PanelContainer`
- L68 `_art_image: TextureRect`
- L69 `_side: VBoxContainer`
- L70 `_icon: ItemShapeIcon`
- L71 `_recipe_icons: HBoxContainer`
- L72 `_description: Label`
- L73 `_stats_row: Control`
- L74 `_proc_label: Label`
- L75 `_sockets: HBoxContainer`
- L76 `_recipe_line: Label`
- L77 `_empty: Label`
- L78 `_item_id: String = ""`
- L79 `_instance_id: int = 0`

Public API:
- L97-99 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L103-108 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, and reads the stones socketed into `instance_id` when one is named.
- L112-113 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L117-118 `inspected_instance_id() -> int` — The instance whose stones the panel is reading, or 0 while it describes a definition alone.
- L122-125 `socket_button(slot: int) -> Button` — The stone socket of `slot`, so tooling can press the real one.
- L129-130 `socket_count() -> int` — How many stone sockets the described item offers, or 0 while nothing is described.
- L231-276 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L374-375 `proc_text() -> String` — The proc sentence on screen, as a player reads it.

Private:
- L83-88 `_init`
- L91-92 `_ready`
- L135-203 `_build`
- L206-223 `_art_frame`
- L284-288 `_stones_of`
- L293-296 `_refresh_sockets`
- L299-325 `_socket_button`
- L328-337 `_socket_box`
- L340-343 `_stone_at`
- L348-355 `_swap`
- L358-363 `_clear`
- L368-369 `_on_socket_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

