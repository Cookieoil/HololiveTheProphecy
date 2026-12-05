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
- L25 `CHIP_HEIGHT: float = 40.0`
- L26 `CHIP_CELL: float = 8.0`
- L27 `CHIP_GAP: int = 6`
- L28 `CHIP_PAD_H: float = 8.0`
- L29 `CHIP_PAD_V: float = 5.0`
- L30 `ROW_FONT_SIZE: int = 12`
- L31 `BORDER_WIDTH: int = 1`
- L32 `CORNER_RADIUS: int = 0`
- L33 `PAD: int = 8`
- L34 `MIN_HEIGHT: float = 130.0`
- L37 `DROP_BORDER: Color = InventoryItemVisuals.OK_COLOR` — The tray lights up while a piece is over it: the one surface in the window that takes a *drag* has to say so before the player lets go, or the drop is a guess.
- L38 `DROP_WIDTH: int = 2`
- L40 `PREVIEW_ALPHA: float = 0.45` — What the chip that is about to appear is drawn at: enough to read, plainly not there yet.
- L42 `KEY_EMPTY: String = "ui.inventory.stash.empty"`
- L43 `SOURCE_EMPTY: String = "Empty - every item is placed."`

State:
- L48 `state: GameState` — The run whose stash is drawn. Set by `setup`.
- L52 `_scroll: ScrollContainer`
- L53 `_row: HFlowContainer`
- L54 `_preview: Control = null`
- L55 `_drop_item_id: String = ""`

Public API:
- L86-88 `setup(run: GameState) -> void` — Binds the tray to `run` and draws its chips.
- L92-105 `refresh() -> void` — Redraws every chip from the run's stash, keeping whatever drop preview is up.
- L109-110 `count() -> int` — How many chips the tray holds, so the section title can state the count.
- L114-115 `chip(instance_id: int) -> Control` — The chip of one stashed instance, so a test can click it where a player would.
- L120-126 `set_drop_preview(item_id: String, active: bool) -> void` — Shows or hides the chip that is about to appear. `item_id` names the piece being carried; an empty id - or `active` false - takes the preview away again.
- L130-131 `is_drop_target() -> bool` — True while the tray is lit as a drop target.
- L135-136 `drop_preview() -> Control` — The preview chip, so a test can prove a carried item was previewed before it landed.

Private:
- L59-81 `_init`
- L140-151 `_refresh_preview`
- L156-183 `_chip`
- L186-190 `_chip_box`
- L193-198 `_well_box`
- L201-205 `_clear_row`
- L211-218 `_on_well_input`
- L221-228 `_on_chip_input`
- L231-232 `_on_chip_entered`

Uses: GameState, InventoryChrome, InventoryGridCanvas, InventoryItemVisuals, ItemShapeIcon, PlacedItem
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

