<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryStashView.gd` — `class_name InventoryStashView` extends `PanelContainer`

`234` lines · [back to the map](../../../CODEBASE_MAP.md)

> The stash tray: the items the bag has no room for yet, where they grant nothing until they fit. Split out of the bag window because the tray is the one surface…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L15 `instance_pressed(instance_id: int)` — The player pressed the chip of a stashed item, so the window can pick it up.
- L17 `instance_hovered(instance_id: int)` — The pointer entered a chip, so the window can describe it.
- L19 `drop_pressed` — The player pressed the tray itself while holding an item, the click that parks it.
- L21 `drop_released` — The player released over the tray, which is how a dragged piece is dropped into it.

Constants:
- L25 `CHIP_GAP: int = 6`
- L26 `ROW_FONT_SIZE: int = 12`
- L27 `BORDER_WIDTH: int = 1`
- L28 `CORNER_RADIUS: int = 0`
- L29 `PAD: int = 8`
- L31 `MIN_HEIGHT: float = 104.0` — Two rows of chips, so a tray with a few components in it still shows them without a scroll.
- L35 `DROP_BORDER: Color = Color.WHITE` — The tray lights up while a piece is over it: the one surface in the window that takes a *drag* has to say so before the player lets go, or the drop is a guess.…
- L36 `DROP_WIDTH: int = 2`
- L38 `PREVIEW_ALPHA: float = 0.45` — What the chip that is about to appear is drawn at: enough to read, plainly not there yet.
- L41 `LIFTED_ALPHA: float = 0.35` — What the chip of the item in hand is drawn at: still there, plainly lifted - so the tray keeps saying where the piece in the hand came from, and where it goes b…
- L43 `KEY_EMPTY: String = "ui.inventory.stash.empty"`
- L44 `SOURCE_EMPTY: String = "Empty - every item is placed."`

State:
- L49 `state: GameState` — The run whose stash is drawn. Set by `setup`.
- L53 `_scroll: ScrollContainer`
- L54 `_row: HFlowContainer`
- L55 `_preview: Control = null`
- L56 `_empty: Label = null`
- L57 `_drop_item_id: String = ""`
- L58 `_lifted_id: int = 0`

Public API:
- L89-91 `setup(run: GameState) -> void` — Binds the tray to `run` and draws its chips.
- L95-109 `refresh() -> void` — Redraws every chip from the run's stash, keeping whatever drop preview is up.
- L113-114 `count() -> int` — How many chips the tray holds, so the section title can state the count.
- L118-119 `chip(instance_id: int) -> Control` — The chip of one stashed instance, so a test can click it where a player would.
- L126-132 `set_drop_preview(item_id: String, active: bool) -> void` — Shows or hides the chip that is about to appear. `item_id` names the piece being carried; an empty id - or `active` false - takes the preview away again. A piec…
- L136-137 `is_drop_target() -> bool` — True while the tray is lit as a drop target.
- L141-142 `drop_preview() -> Control` — The preview chip, so a test can prove a carried item was previewed before it landed.
- L147-151 `set_lifted(instance_id: int) -> void` — Dims the chip of `instance_id` while that item is the piece in hand, so the tray keeps pointing at the slot it came from. 0 restores every chip.

Private:
- L62-84 `_init`
- L155-171 `_refresh_preview`
- L177-187 `_chip`
- L190-197 `_well_box`
- L200-205 `_clear_row`
- L211-218 `_on_well_input`
- L221-228 `_on_chip_input`
- L231-232 `_on_chip_entered`

Uses: GameState, InventoryChrome, InventoryItemVisuals, PlacedItem
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

