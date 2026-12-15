<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`413` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: the item's own art and its footprint, its name, and the bare icons of the parts it is built from and of the numbers it moves.…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · (+2 more)

Signals:
- L16 `socket_pressed(slot: int)` — A socket was pressed. The window decides whether that fills it from the hand or empties it.
- L18 `unlock_requested` — The player asked the panel to stop holding its item against hover changes.
- L20 `lock_requested(instance_id: int)` — The player asked to hold the described item in place while a stone is socketed.

Constants:
- L29 `HEIGHT: float = 204.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a picture, the numbers it move…
- L30 `PADDING: int = 10`
- L32 `COLUMN_GAP: int = 12` — The gap between the item's footprint and the words beside it.
- L36 `SHAPE_CELL: float = 14.0` — The footprint is one size for every item: a one-cell component is drawn at the same cell size as a three-cell one, in a box every shape shares, so the words nev…
- L37 `SHAPE_BOX: Vector2i = Vector2i(3, 3)`
- L40 `SHAPE_WIDTH: float = 44.0` — The column the footprint sits in, at the panel's right edge: one width for every item, so the words start at the same x whichever item is described.
- L43 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)` — The item's own art, on the left and bare: the panel is already the frame, so a box around the picture would only spend width the words need.
- L44 `NAME_FONT_SIZE: int = 13`
- L45 `ROW_FONT_SIZE: int = 12`
- L47 `SOCKET_SIZE: Vector2 = Vector2(26.0, 26.0)` — A socket is a square the stone drops into, the same shape as a grid cell.
- L48 `SOCKET_GAP: int = 6`
- L49 `SOCKET_LABEL_FONT_SIZE: int = 10`
- L50 `SOCKET_PRIMARY_BG: Color = Color(0.16, 0.22, 0.30, 1.0)`
- L51 `SOCKET_SECONDARY_BG: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L52 `SOCKET_PRIMARY_BORDER: Color = Color(0.55, 0.80, 0.95, 0.95)`
- L53 `SOCKET_SECONDARY_BORDER: Color = Color(0.34, 0.44, 0.56, 0.95)`
- L54 `SOCKET_BORDER_WIDTH: int = 2`
- L56 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L57 `SOURCE_EMPTY: String`
- L58 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L59 `SOURCE_ENEMIES: String = "Enemies"`
- L60 `KEY_LOCKED: String = "ui.inventory.inspector.locked"`
- L61 `SOURCE_LOCKED: String = "LOCKED"`
- L62 `KEY_LOCK: String = "ui.inventory.inspector.lock"`
- L63 `SOURCE_LOCK: String = "Lock"`
- L64 `KEY_UNLOCK: String = "ui.inventory.inspector.unlock"`
- L65 `SOURCE_UNLOCK: String = "Unlock"`

State:
- L70 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L72 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L74 `lock_button: Button` — The button that releases a locked item, so tooling can press the real one.
- L78 `_shape: VBoxContainer`
- L79 `_icon: ItemShapeIcon`
- L80 `_art: TextureRect`
- L81 `_recipe_icons: HBoxContainer`
- L82 `_description: Label`
- L83 `_stats_row: Control`
- L84 `_sockets: HBoxContainer`
- L85 `_empty: Label`
- L86 `_lock_badge: Label`
- L87 `_item_id: String = ""`
- L88 `_instance_id: int = 0`
- L89 `_locked: bool = false`

Public API:
- L107-109 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L113-118 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, reading the instance `instance_id` when one is named.
- L122-123 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L127-128 `inspected_instance_id() -> int` — The instance the panel is reading, or 0 while it describes a definition alone.
- L133-142 `set_locked(locked: bool) -> void` — Holds the described item in place while a stone is socketed into it: the panel keeps the item, and says so, instead of following the pointer away on the next ho…
- L146-147 `is_locked() -> bool` — True while the panel is holding its item against hover changes.
- L233-278 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L282-285 `socket_button(slot: int) -> Button` — The socket button of one slot, so tooling can press the real one instead of calling the handler.
- L291-298 `socket_at(point: Vector2) -> int` — The slot whose socket button contains `point`, or -1. Read by the window when a carried stone is let go over the panel, so a drop on a socket fills that socket…

Private:
- L93-98 `_init`
- L101-102 `_ready`
- L151-225 `_build`
- L304-310 `_stones_of`
- L313-319 `_bank_of`
- L322-333 `_stat_row_of`
- L336-339 `_refresh_sockets`
- L342-368 `_socket_button`
- L372-381 `_socket_box`
- L384-391 `_swap`
- L394-399 `_clear`
- L403-404 `_on_socket_pressed`
- L407-411 `_on_lock_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem, StoneEffect, StoneText
Used by: GDTest/InventoryGuardPlaytestTest.gd, Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

