<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`291` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: its name, the bare icons of the parts it is built from, the bare icons of the numbers it moves, the proc it resolves with its…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · (+2 more)

Signals:
- L15 `socket_pressed(slot: int)` — The player pressed stone slot `slot`. Nothing has moved yet.

Constants:
- L19 `HEIGHT: float = 176.0`
- L20 `PADDING: int = 14`
- L21 `CELL: float = 11.0`
- L23 `SOCKET_SIZE: Vector2 = Vector2(30.0, 30.0)` — One stone socket's square. Big enough to take a click, small enough that two fit under a name.
- L24 `NAME_FONT_SIZE: int = 12`
- L25 `ROW_FONT_SIZE: int = 11`
- L26 `SMALL_FONT_SIZE: int = 10`
- L28 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L29 `SOURCE_EMPTY: String`
- L30 `KEY_SOCKET_PRIMARY: String = "ui.inventory.stone.primary"`
- L31 `SOURCE_SOCKET_PRIMARY: String = "Primary stone slot"`
- L32 `KEY_SOCKET_SECONDARY: String = "ui.inventory.stone.secondary"`
- L33 `SOURCE_SOCKET_SECONDARY: String = "Secondary stone slot"`

State:
- L38 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L40 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L44 `_icon: ItemShapeIcon`
- L45 `_recipe_icons: HBoxContainer`
- L46 `_description: Label`
- L47 `_stats_row: Control`
- L48 `_proc_label: Label`
- L49 `_sockets: HBoxContainer`
- L50 `_recipe_line: Label`
- L51 `_empty: Label`
- L52 `_item_id: String = ""`
- L53 `_instance_id: int = 0`

Public API:
- L71-73 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L77-82 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, and reads the stones socketed into `instance_id` when one is named.
- L86-87 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L91-92 `inspected_instance_id() -> int` — The instance whose stones the panel is reading, or 0 while it describes a definition alone.
- L96-99 `socket_button(slot: int) -> Button` — The stone socket of `slot`, so tooling can press the real one.
- L103-104 `socket_count() -> int` — How many stone sockets the described item offers, or 0 while nothing is described.
- L169-211 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L288-289 `proc_text() -> String` — The proc sentence on screen, as a player reads it.

Private:
- L57-62 `_init`
- L65-66 `_ready`
- L109-161 `_build`
- L219-223 `_stones_of`
- L228-231 `_refresh_sockets`
- L234-251 `_socket_button`
- L254-257 `_stone_at`
- L262-269 `_swap`
- L272-277 `_clear`
- L282-283 `_on_socket_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

