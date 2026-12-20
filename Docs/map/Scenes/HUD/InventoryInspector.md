<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryInspector.gd` — `class_name InventoryInspector` extends `PanelContainer`

`502` lines · [back to the map](../../../CODEBASE_MAP.md)

> The panel that explains one item: the item's own art and its footprint, its name, and the bare icons of the parts it is built from and of the numbers it moves.…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L16 `socket_pressed(slot: int)` — A socket was pressed. The window decides whether that fills it from the hand or empties it.
- L18 `unlock_requested` — The player asked the panel to stop holding its item against hover changes.
- L20 `lock_requested(instance_id: int)` — The player asked to hold the described item in place while a stone is socketed.

Constants:
- L29 `HEIGHT: float = 204.0` — The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest thing the panel ever draws - a picture, the numbers it move…
- L30 `PADDING: int = 10`
- L32 `COLUMN_GAP: int = 12` — The gap between the item's footprint and the words beside it.
- L34 `TITLE_SEPARATION: int = 6` — The gap between the pieces of the title row: the name, the parts it is built from and the lock.
- L38 `SHAPE_CELL: float = 14.0` — The footprint is one size for every item: a one-cell component is drawn at the same cell size as a three-cell one, in a box every shape shares, so the words nev…
- L39 `SHAPE_BOX: Vector2i = Vector2i(3, 3)`
- L42 `SHAPE_WIDTH: float = 44.0` — The column the footprint sits in, at the panel's right edge: one width for every item, so the words start at the same x whichever item is described.
- L45 `ART_SIZE: Vector2 = Vector2(64.0, 64.0)` — The item's own art, on the left and bare: the panel is already the frame, so a box around the picture would only spend width the words need.
- L46 `NAME_FONT_SIZE: int = 13`
- L47 `ROW_FONT_SIZE: int = 12`
- L49 `SOCKET_SIZE: Vector2 = Vector2(26.0, 26.0)` — A socket is a square the stone drops into, the same shape as a grid cell.
- L50 `SOCKET_GAP: int = 6`
- L51 `SOCKET_LABEL_FONT_SIZE: int = 10`
- L52 `SOCKET_PRIMARY_BG: Color = Color(0.16, 0.22, 0.30, 1.0)`
- L53 `SOCKET_SECONDARY_BG: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L54 `SOCKET_PRIMARY_BORDER: Color = Color(0.55, 0.80, 0.95, 0.95)`
- L55 `SOCKET_SECONDARY_BORDER: Color = Color(0.34, 0.44, 0.56, 0.95)`
- L56 `SOCKET_BORDER_WIDTH: int = 2`
- L59 `LOCK_BUTTON_WIDTH: float = 88.0` — The lock button's fixed width: a translated lock label trims with an ellipsis (the full word stays in its tooltip) instead of widening the title row and pushing…
- L61 `KEY_EMPTY: String = "ui.inventory.inspect.empty"`
- L62 `SOURCE_EMPTY: String`
- L63 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L64 `SOURCE_ENEMIES: String = "Enemies"`
- L65 `KEY_LOCKED: String = "ui.inventory.inspector.locked"`
- L66 `SOURCE_LOCKED: String = "LOCKED"`
- L67 `KEY_LOCK: String = "ui.inventory.inspector.lock"`
- L68 `SOURCE_LOCK: String = "Lock"`
- L69 `KEY_UNLOCK: String = "ui.inventory.inspector.unlock"`
- L70 `SOURCE_UNLOCK: String = "Unlock"`

State:
- L75 `state: GameState` — The run whose bag is being read. Set by `setup`.
- L77 `name_label: Label` — The name the panel draws, so tooling can read back what an inspection produced.
- L79 `lock_button: Button` — The button that releases a locked item, so tooling can press the real one.
- L83 `_shape: VBoxContainer`
- L84 `_icon: ItemShapeIcon`
- L85 `_art: TextureRect`
- L86 `_scroll: ScrollContainer`
- L87 `_recipe_icons: HBoxContainer`
- L88 `_title: HBoxContainer`
- L89 `_description: Label`
- L90 `_stats_row: Control`
- L91 `_sockets: HBoxContainer`
- L92 `_empty: Label`
- L93 `_lock_badge: Label`
- L94 `_item_id: String = ""`
- L95 `_instance_id: int = 0`
- L96 `_locked: bool = false`
- L97 `_frame_width: float = 0.0`

Public API:
- L115-117 `setup(run: GameState) -> void` — Binds the panel to `run` and redraws whatever it was describing.
- L121-128 `inspect(item_id: String, instance_id: int = 0) -> void` — Describes `item_id`, reading the instance `instance_id` when one is named.
- L132-133 `inspected_item_id() -> String` — The item currently described, or an empty id while the prompt is showing.
- L137-138 `inspected_instance_id() -> int` — The instance the panel is reading, or 0 while it describes a definition alone.
- L143-152 `set_locked(locked: bool) -> void` — Holds the described item in place while a stone is socketed into it: the panel keeps the item, and says so, instead of following the pointer away on the next ho…
- L156-157 `is_locked() -> bool` — True while the panel is holding its item against hover changes.
- L163-165 `set_frame_width(width: float) -> void` — Tells the panel how wide the column it sits in is. The fit is the one bound a long name cannot talk its way past: the name's own minimum width feeds the panel's…
- L170-219 `refresh() -> void` — Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds small rows, never the bag.
- L223-226 `socket_button(slot: int) -> Button` — The socket button of one slot, so tooling can press the real one instead of calling the handler.
- L233-242 `socket_at(point: Vector2) -> int` — The slot whose socket button contains `point`, or -1. Read by the window when a carried stone is let go over the panel, so a drop on a socket fills that socket…

Private:
- L101-106 `_init`
- L109-110 `_ready`
- L248-307 `_build`
- L310-350 `_build_title`
- L353-359 `_stones_of`
- L362-368 `_bank_of`
- L371-382 `_stat_row_of`
- L385-390 `_refresh_sockets`
- L393-428 `_socket_button`
- L432-441 `_socket_box`
- L444-451 `_swap`
- L454-459 `_clear`
- L463-479 `_fit_title`
- L482-488 `_name_width`
- L492-493 `_on_socket_pressed`
- L496-500 `_on_lock_pressed`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition, ItemShapeIcon, PlacedItem, StoneEffect, StoneText
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

