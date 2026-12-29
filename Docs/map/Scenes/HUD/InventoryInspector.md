<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`498` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: the item's own art and its footprint, its name, and the bare icons of the parts it is built from and of the numbers it moves.…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L16 `socket_pressed(slot: int)` — A socket was pressed. The window decides whether that fills it from the hand or empties it.
- L18 `unlock_requested` — The player asked the panel to stop holding its item against hover changes.
- L20 `lock_requested(instance_id: int)` — The player asked to hold the described item in place while a stone is socketed.

Constants:
- L28 `HEIGHT: float = 204.0` — The viewer's height: the tallest thing it draws - art, the numbers it moves, a description of a few wrapped lines and the socket row - held fixed so hovering be…
- L29 `COMPACT_HEIGHT: float = 172.0`
- L30 `WELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)`
- L31 `WELL_BORDER: Color = Color(0.2, 0.25, 0.32, 1.0)`
- L33 `COLUMN_GAP: int = 12` — The gap between the item's footprint and the words beside it.
- L35 `TITLE_SEPARATION: int = 6` — The gap between the pieces of the title row: the name, the parts it is built from and the lock.
- L39 `SHAPE_CELL: float = 14.0` — The footprint is one size for every item: a one-cell component is drawn at the same cell size as a three-cell one, in a box every shape shares, so the words nev…
- L40 `SHAPE_BOX: Vector2i = Vector2i(3, 3)`
- L43 `SHAPE_WIDTH: float = 44.0` — The column the footprint sits in, at the panel's right edge: one width for every item, so the words start at the same x whichever item is described.
- L46 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)` — The item's own art, on the left and bare: the panel is already the frame, so a box around the picture would only spend width the words need.
- L47 `NAME_FONT_SIZE: int = 13`
- L48 `ROW_FONT_SIZE: int = 12`
- L50 `SOCKET_SIZE: Vector2 = Vector2(26.0, 26.0)` — A socket is a square the stone drops into, the same shape as a grid cell.
- L51 `SOCKET_GAP: int = 6`
- L52 `SOCKET_LABEL_FONT_SIZE: int = 10`
- L53 `SOCKET_PRIMARY_BG: Color = Color(0.16, 0.22, 0.30, 1.0)`
- L54 `SOCKET_SECONDARY_BG: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L55 `SOCKET_PRIMARY_BORDER: Color = Color(0.55, 0.80, 0.95, 0.95)`
- L56 `SOCKET_SECONDARY_BORDER: Color = Color(0.34, 0.44, 0.56, 0.95)`
- L57 `SOCKET_BORDER_WIDTH: int = 2`
- L60 `LOCK_BUTTON_WIDTH: float = 88.0` — The lock button's fixed width: a translated lock label trims with an ellipsis (the full word stays in its tooltip) instead of widening the title row and pushing…
- L62 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L63 `SOURCE_EMPTY: String`
- L64 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L65 `SOURCE_ENEMIES: String = "Enemies"`
- L66 `KEY_LOCK: String = "ui.inventory.inspector.lock"`
- L67 `SOURCE_LOCK: String = "Lock"`
- L68 `KEY_UNLOCK: String = "ui.inventory.inspector.unlock"`
- L69 `SOURCE_UNLOCK: String = "Unlock"`

State:
- L74 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L76 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L78 `lock_button: Button` — The button that releases a locked item, so tooling can press the real one.
- L82 `_shape: VBoxContainer`
- L83 `_icon: ItemShapeIcon`
- L84 `_art: TextureRect`
- L85 `_scroll: ScrollContainer`
- L86 `_recipe_icons: HBoxContainer`
- L87 `_title: HBoxContainer`
- L88 `_description: Label`
- L89 `_stats_row: Control`
- L90 `_sockets: HBoxContainer`
- L91 `_empty: Label`
- L92 `_item_id: String = ""`
- L93 `_instance_id: int = 0`
- L94 `_locked: bool = false`
- L95 `_frame_width: float = 0.0`

Public API:
- L113-115 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L119-126 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, reading the instance `instance_id` when one is named.
- L130-131 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L135-136 `inspected_instance_id() -> int` — The instance the panel is reading, or 0 while it describes a definition alone.
- L141-148 `set_locked(locked: bool) -> void` — Holds the described item in place while a stone is socketed into it: the panel keeps the item, and says so, instead of following the pointer away on the next ho…
- L152-153 `is_locked() -> bool` — True while the panel is holding its item against hover changes.
- L159-161 `set_frame_width(width: float) -> void` — Tells the panel how wide the column it sits in is. The fit is the one bound a long name cannot talk its way past: the name's own minimum width feeds the panel's…
- L166-170 `set_panel_height(height: float) -> void` — Sets the height the detail column handed this panel: `HEIGHT` at full size, `COMPACT_HEIGHT` on a window too short to pay for it. The rows inside scroll, so a s…
- L175-221 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L225-228 `socket_button(slot: int) -> Button` — The socket button of one slot, so tooling can press the real one instead of calling the handler.
- L235-244 `socket_at(point: Vector2) -> int` — The slot whose socket button contains `point`, or -1. Read by the window when a carried stone is let go over the panel, so a drop on a socket fills that socket…

Private:
- L99-104 `_init`
- L107-108 `_ready`
- L250-309 `_build`
- L312-346 `_build_title`
- L349-355 `_stones_of`
- L358-364 `_bank_of`
- L367-378 `_stat_row_of`
- L381-386 `_refresh_sockets`
- L389-424 `_socket_button`
- L428-437 `_socket_box`
- L440-447 `_swap`
- L450-455 `_clear`
- L459-475 `_fit_title`
- L478-484 `_name_width`
- L488-489 `_on_socket_pressed`
- L492-496 `_on_lock_pressed`

Uses: GameState, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem, StoneEffect, StoneText
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryScreenFitTest.gd, GDTest/ItemShapeIconTest.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryScreenFit.gd
Loads: —

