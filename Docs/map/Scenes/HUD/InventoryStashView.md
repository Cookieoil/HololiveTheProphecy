<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryStashView.gd` — `class_name InventoryStashView` extends `PanelContainer`

`281` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L42 `FILL_TIME: float = 0.14` — How long the chip of a piece that has just come home takes to settle into its slot, in seconds. A let-go that left the slot empty until the piece landed and the…
- L45 `FILL_SCALE: float = 0.82` — What that chip is drawn at on the first frame of the fill, as a share of its size: small enough to read as settling, large enough that the fade is a landing rat…
- L47 `KEY_EMPTY: String = "ui.inventory.stash.empty"`
- L48 `SOURCE_EMPTY: String = "Empty - every item is placed."`

State:
- L53 `state: GameState` — The run whose stash is drawn. Set by `setup`.
- L57 `_scroll: ScrollContainer`
- L58 `_row: HFlowContainer`
- L59 `_preview: Control = null`
- L60 `_empty: Label = null`
- L61 `_drop_item_id: String = ""`
- L62 `_lifted_id: int = 0`
- L64 `_fill_id: int = 0`
- L65 `_fill_tween: Tween = null`

Public API:
- L96-98 `setup(run: GameState) -> void` — Binds the tray to `run` and draws its chips.
- L102-116 `refresh() -> void` — Redraws every chip from the run's stash, keeping whatever drop preview is up.
- L120-121 `count() -> int` — How many chips the tray holds, so the section title can state the count.
- L125-126 `chip(instance_id: int) -> Control` — The chip of one stashed instance, so a test can click it where a player would.
- L133-139 `set_drop_preview(item_id: String, active: bool) -> void` — Shows or hides the chip that is about to appear. `item_id` names the piece being carried; an empty id - or `active` false - takes the preview away again. A piec…
- L143-144 `is_drop_target() -> bool` — True while the tray is lit as a drop target.
- L148-149 `drop_preview() -> Control` — The preview chip, so a test can prove a carried item was previewed before it landed.
- L156-162 `set_lifted(instance_id: int, animate: bool = false) -> void` — Empties the slot of `instance_id` while that item is the piece in hand, so the tray never shows the same item twice. 0 fills every slot again; with `animate`, t…

Private:
- L69-91 `_init`
- L166-182 `_refresh_preview`
- L188-203 `_chip`
- L208-227 `_settle_filled`
- L230-233 `_kill_fill`
- L236-243 `_well_box`
- L246-252 `_clear_row`
- L258-265 `_on_well_input`
- L268-275 `_on_chip_input`
- L278-279 `_on_chip_entered`

Uses: AccessibilityProfile, GameState, InventoryChrome, InventoryItemVisuals, PlacedItem
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

