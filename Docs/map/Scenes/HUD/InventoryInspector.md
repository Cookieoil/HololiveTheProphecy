<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`415` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: the item's own art and its footprint, its name, and the bare icons of the parts it is built from and of the numbers it moves.…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Public Methods · (+2 more)

Signals:
- L16 `socket_pressed(slot: int)` — A socket was pressed. The window decides whether that fills it from the hand or empties it.
- L18 `unlock_requested` — The player asked the panel to stop holding its item against hover changes.

Constants:
- L27 `HEIGHT: float = 204.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a picture, the numbers it move…
- L28 `PADDING: int = 10`
- L30 `COLUMN_GAP: int = 12` — The gap between the item's footprint and the words beside it.
- L34 `SHAPE_CELL: float = 14.0` — The footprint is one size for every item: a one-cell component is drawn at the same cell size as a three-cell one, in a box every shape shares, so the words nev…
- L35 `SHAPE_BOX: Vector2i = Vector2i(3, 3)`
- L38 `SHAPE_WIDTH: float = 44.0` — The column the footprint sits in, at the panel's right edge: one width for every item, so the words start at the same x whichever item is described.
- L41 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)` — The item's own art, on the left and bare: the panel is already the frame, so a box around the picture would only spend width the words need.
- L42 `NAME_FONT_SIZE: int = 13`
- L43 `ROW_FONT_SIZE: int = 12`
- L45 `SOCKET_SIZE: Vector2 = Vector2(26.0, 26.0)` — A socket is a square the stone drops into, the same shape as a grid cell.
- L46 `SOCKET_GAP: int = 6`
- L47 `SOCKET_LABEL_FONT_SIZE: int = 10`
- L48 `SOCKET_PRIMARY_BG: Color = Color(0.16, 0.22, 0.30, 1.0)`
- L49 `SOCKET_SECONDARY_BG: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L50 `SOCKET_PRIMARY_BORDER: Color = Color(0.55, 0.80, 0.95, 0.95)`
- L51 `SOCKET_SECONDARY_BORDER: Color = Color(0.34, 0.44, 0.56, 0.95)`
- L52 `SOCKET_BORDER_WIDTH: int = 2`
- L54 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L55 `SOURCE_EMPTY: String`
- L56 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L57 `SOURCE_ENEMIES: String = "Enemies"`
- L58 `KEY_LOCKED: String = "ui.inventory.inspector.locked"`
- L59 `SOURCE_LOCKED: String = "LOCKED"`
- L60 `KEY_UNLOCK: String = "ui.inventory.inspector.unlock"`
- L61 `SOURCE_UNLOCK: String = "Unlock"`

State:
- L66 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L68 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L70 `lock_button: Button` — The button that releases a locked item, so tooling can press the real one.
- L74 `_shape: VBoxContainer`
- L75 `_icon: ItemShapeIcon`
- L76 `_art: TextureRect`
- L77 `_recipe_icons: HBoxContainer`
- L78 `_description: Label`
- L79 `_stats_row: Control`
- L80 `_sockets: HBoxContainer`
- L81 `_empty: Label`
- L82 `_lock_badge: Label`
- L83 `_item_id: String = ""`
- L84 `_instance_id: int = 0`
- L85 `_locked: bool = false`

Public API:
- L103-105 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L109-114 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, reading the instance `instance_id` when one is named.
- L118-119 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L123-124 `inspected_instance_id() -> int` — The instance the panel is reading, or 0 while it describes a definition alone.
- L129-138 `set_locked(locked: bool) -> void` — Holds the described item in place while a stone is socketed into it: the panel keeps the item, and says so, instead of following the pointer away on the next ho…
- L142-143 `is_locked() -> bool` — True while the panel is holding its item against hover changes.
- L229-271 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L275-278 `socket_button(slot: int) -> Button` — The socket button of one slot, so tooling can press the real one instead of calling the handler.
- L284-291 `socket_at(point: Vector2) -> int` — The slot whose socket button contains `point`, or -1. Read by the window when a carried stone is let go over the panel, so a drop on a socket fills that socket…

Private:
- L89-94 `_init`
- L97-98 `_ready`
- L147-221 `_build`
- L297-303 `_stones_of`
- L306-312 `_bank_of`
- L315-326 `_stat_row_of`
- L329-338 `_effect_text`
- L341-344 `_refresh_sockets`
- L347-373 `_socket_button`
- L377-386 `_socket_box`
- L389-396 `_swap`
- L399-404 `_clear`
- L408-409 `_on_socket_pressed`
- L412-413 `_on_unlock_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem, StoneEffect, StoneText
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

