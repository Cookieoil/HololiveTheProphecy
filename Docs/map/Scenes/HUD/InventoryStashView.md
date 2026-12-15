<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryStashView.gd` — `class_name InventoryStashView` extends `PanelContainer`

`436` lines · [back to the map](../../../CODEBASE_MAP.md)

> The stash tray: the items the bag has no room for yet, where they grant nothing until they fit. Split out of the bag window because the tray is the one surface…

Sections: Signals · Enums · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)
- L27 `enum Tab` = ITEMS, STONES

Signals:
- L15 `instance_pressed(instance_id: int)` — The player pressed the chip of a stashed item, so the window can pick it up.
- L17 `instance_hovered(instance_id: int)` — The pointer entered a chip, so the window can describe it.
- L19 `drop_pressed` — The player pressed the tray itself while holding an item, the click that parks it.
- L21 `drop_released` — The player released over the tray, which is how a dragged piece is dropped into it.

Constants:
- L31 `CHIP_GAP: int = 6`
- L32 `ROW_FONT_SIZE: int = 12`
- L33 `BORDER_WIDTH: int = 1`
- L34 `CORNER_RADIUS: int = 0`
- L35 `PAD: int = 8`
- L38 `MIN_HEIGHT: float = 132.0` — Two rows of chips under the switch, so a tray with a few pieces in it still shows them without a scroll.
- L41 `COMPACT_HEIGHT: float = 96.0` — The shorter tray the window asks for when the grid had to shrink to fit the viewport: one chip row, with the rest of the pile behind the tray's own scroll.
- L45 `DROP_BORDER: Color = Color.WHITE` — The tray lights up while a piece is over it: the one surface in the window that takes a *drag* has to say so before the player lets go, or the drop is a guess.…
- L46 `DROP_WIDTH: int = 2`
- L48 `PREVIEW_ALPHA: float = 0.45` — What the chip that is about to appear is drawn at: enough to read, plainly not there yet.
- L52 `FILL_TIME: float = 0.14` — How long the chip of a slot that has just been filled takes to fade back in, in seconds. Only used for a let-go with no travel to bring the chip home; a piece t…
- L54 `KEY_EMPTY: String = "ui.inventory.stash.empty"`
- L55 `SOURCE_EMPTY: String = "Empty - every item is placed."`
- L56 `KEY_EMPTY_STONES: String = "ui.inventory.stash.empty.stones"`
- L57 `SOURCE_EMPTY_STONES: String`
- L58 `KEY_TITLE: String = "ui.inventory.stash"`
- L59 `SOURCE_TITLE: String = "STASH (%d)"`
- L60 `KEY_TAB_ITEMS: String = "ui.inventory.stash.tab.items"`
- L61 `SOURCE_TAB_ITEMS: String = "Items (%d)"`
- L62 `KEY_TAB_STONES: String = "ui.inventory.stash.tab.stones"`
- L63 `SOURCE_TAB_STONES: String = "Stones (%d)"`
- L64 `TAB_GAP: int = 6`
- L65 `TAB_FONT_SIZE: int = 11`

State:
- L70 `state: GameState` — The run whose stash is drawn. Set by `setup`.
- L73 `tooltip_guard: Callable = Callable()` — Answers `(item_id, instance_id)` true when the window already describes the item, so the floating hover card stays shut instead of repeating the item viewer.
- L77 `_scroll: ScrollContainer`
- L78 `_row: HFlowContainer`
- L79 `_preview: Control = null`
- L80 `_empty: Label = null`
- L81 `_drop_item_id: String = ""`
- L82 `_lifted_id: int = 0`
- L83 `_fill_tween: Tween = null`
- L84 `_tab: int = Tab.ITEMS`
- L85 `_title: Label = null`
- L86 `_tab_buttons: Dictionary = {}`

Public API:
- L122-124 `setup(run: GameState) -> void` — Binds the tray to `run` and draws its chips.
- L128-147 `refresh() -> void` — Redraws every chip from the run's stash, keeping whatever drop preview is up.
- L151-156 `tab_button(tab: int) -> Button` — The button for `tab`, so tooling can switch the pile the way a player does.
- L161-166 `set_tab(tab: int) -> void` — Shows `tab`'s pile. A tab already on screen is left alone, so a drag crossing the tray never rebuilds the chips under the pointer; an unknown value falls back t…
- L170-171 `active_tab() -> int` — The pile the tray is showing.
- L175-176 `static tab_for(definition: ItemDefinition) -> int` — The pile `item_id` belongs in, so the window can meet a dragged piece with the pile it lands in.
- L180-183 `show_tab_for(item_id: String) -> void` — Switches to the pile `item_id` belongs in. A no-op while the tray already shows it.
- L187-188 `item_count() -> int` — How many non-stone instances the stash holds, whatever pile the tray is showing.
- L192-193 `stone_count() -> int` — How many stones the stash holds.
- L197-198 `count() -> int` — How many chips the tray holds, so the section title can state the count.
- L202-203 `chip(instance_id: int) -> Control` — The chip of one stashed instance, so a test can click it where a player would.
- L209-216 `instance_at(point: Vector2) -> int` — The instance id of the chip whose rect contains `point`, or 0. Read by the window when a carried stone is let go over the tray, so a drop on a finished item's c…
- L223-229 `set_drop_preview(item_id: String, active: bool) -> void` — Shows or hides the chip that is about to appear. `item_id` names the piece being carried; an empty id - or `active` false - takes the preview away again. A piec…
- L233-234 `is_drop_target() -> bool` — True while the tray is lit as a drop target.
- L238-239 `drop_preview() -> Control` — The preview chip, so a test can prove a carried item was previewed before it landed.
- L246-253 `set_lifted(instance_id: int, animate: bool = false) -> void` — Empties the slot of `instance_id` while that item is the piece in hand, so the tray never shows the same item twice. 0 fills that slot again - in place, from th…

Private:
- L90-117 `_init`
- L257-273 `_build_header`
- L276-283 `_tab_button`
- L286-303 `_refresh_tabs`
- L306-319 `_refresh_preview`
- L322-338 `_chip`
- L341-348 `_tooltip_for`
- L351-360 `_count_stones`
- L363-364 `_empty_key`
- L367-368 `_empty_source`
- L371-387 `_fill_in`
- L390-393 `_kill_fill`
- L396-400 `_well_box`
- L403-409 `_clear_row`
- L413-420 `_on_well_input`
- L423-430 `_on_chip_input`
- L433-434 `_on_chip_entered`

Uses: AccessibilityProfile, GameState, HudTooltipOverlay, InventoryChrome, InventoryItemVisuals, InventoryTooltipBuilder, ItemDefinition, PlacedItem
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryScreenFitTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryScreenFit.gd
Loads: —

