<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`339` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: its name, the bare icons of the parts it is built from, the bare icons of the numbers it moves, the proc it resolves with its…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · (+2 more)

Signals:
- L15 `socket_pressed(slot: int)` — The player pressed stone slot `slot`. Nothing has moved yet.

Constants:
- L22 `HEIGHT: float = 124.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a two-line description, a two-…
- L23 `PADDING: int = 10`
- L24 `CELL: float = 11.0`
- L26 `COLUMN_GAP: int = 14` — The gap between the side column (shape over sockets) and the text.
- L28 `SOCKET_SIZE: Vector2 = Vector2(30.0, 30.0)` — One stone socket's square. Big enough to take a click, small enough that two fit under a name.
- L29 `SOCKET_GAP: int = 6`
- L30 `NAME_FONT_SIZE: int = 12`
- L31 `ROW_FONT_SIZE: int = 11`
- L32 `SMALL_FONT_SIZE: int = 10`
- L36 `SOCKET_PRIMARY_BG: Color = Color(0.13, 0.21, 0.26, 1.0)` — The primary slot carries the stone's whole effect and every later slot only adds a smaller amount, so the first one is drawn lit against the rest: the differenc…
- L37 `SOCKET_PRIMARY_BORDER: Color = InventoryItemVisuals.OK_COLOR`
- L38 `SOCKET_PRIMARY_WIDTH: int = 2`
- L39 `SOCKET_SECONDARY_BG: Color = InventoryChrome.WELL_BG`
- L40 `SOCKET_SECONDARY_BORDER: Color = InventoryChrome.WELL_BORDER`
- L41 `SOCKET_SECONDARY_WIDTH: int = 1`
- L43 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L44 `SOURCE_EMPTY: String`
- L45 `KEY_SOCKET_PRIMARY: String = "ui.inventory.stone.primary"`
- L46 `SOURCE_SOCKET_PRIMARY: String = "Primary stone slot - the full effect"`
- L47 `KEY_SOCKET_SECONDARY: String = "ui.inventory.stone.secondary"`
- L48 `SOURCE_SOCKET_SECONDARY: String`

State:
- L53 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L55 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L59 `_side: VBoxContainer`
- L60 `_icon: ItemShapeIcon`
- L61 `_recipe_icons: HBoxContainer`
- L62 `_description: Label`
- L63 `_stats_row: Control`
- L64 `_proc_label: Label`
- L65 `_sockets: HBoxContainer`
- L66 `_recipe_line: Label`
- L67 `_empty: Label`
- L68 `_item_id: String = ""`
- L69 `_instance_id: int = 0`

Public API:
- L87-89 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L93-98 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, and reads the stones socketed into `instance_id` when one is named.
- L102-103 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L107-108 `inspected_instance_id() -> int` — The instance whose stones the panel is reading, or 0 while it describes a definition alone.
- L112-115 `socket_button(slot: int) -> Button` — The stone socket of `slot`, so tooling can press the real one.
- L119-120 `socket_count() -> int` — How many stone sockets the described item offers, or 0 while nothing is described.
- L196-238 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L336-337 `proc_text() -> String` — The proc sentence on screen, as a player reads it.

Private:
- L73-78 `_init`
- L81-82 `_ready`
- L125-188 `_build`
- L246-250 `_stones_of`
- L255-258 `_refresh_sockets`
- L261-287 `_socket_button`
- L290-299 `_socket_box`
- L302-305 `_stone_at`
- L310-317 `_swap`
- L320-325 `_clear`
- L330-331 `_on_socket_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

