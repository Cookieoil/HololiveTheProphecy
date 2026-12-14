<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryStashView.gd` — `class_name InventoryStashView` extends `PanelContainer`

`425` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L42 `DROP_BORDER: Color = Color.WHITE` — The tray lights up while a piece is over it: the one surface in the window that takes a *drag* has to say so before the player lets go, or the drop is a guess.…
- L43 `DROP_WIDTH: int = 2`
- L45 `PREVIEW_ALPHA: float = 0.45` — What the chip that is about to appear is drawn at: enough to read, plainly not there yet.
- L49 `FILL_TIME: float = 0.14` — How long the chip of a slot that has just been filled takes to fade back in, in seconds. Only used for a let-go with no travel to bring the chip home; a piece t…
- L51 `KEY_EMPTY: String = "ui.inventory.stash.empty"`
- L52 `SOURCE_EMPTY: String = "Empty - every item is placed."`
- L53 `KEY_EMPTY_STONES: String = "ui.inventory.stash.empty.stones"`
- L54 `SOURCE_EMPTY_STONES: String`
- L55 `KEY_TITLE: String = "ui.inventory.stash"`
- L56 `SOURCE_TITLE: String = "STASH (%d)"`
- L57 `KEY_TAB_ITEMS: String = "ui.inventory.stash.tab.items"`
- L58 `SOURCE_TAB_ITEMS: String = "Items (%d)"`
- L59 `KEY_TAB_STONES: String = "ui.inventory.stash.tab.stones"`
- L60 `SOURCE_TAB_STONES: String = "Stones (%d)"`
- L61 `TAB_GAP: int = 6`
- L62 `TAB_FONT_SIZE: int = 11`

State:
- L67 `state: GameState` — The run whose stash is drawn. Set by `setup`.
- L71 `_scroll: ScrollContainer`
- L72 `_row: HFlowContainer`
- L73 `_preview: Control = null`
- L74 `_empty: Label = null`
- L75 `_drop_item_id: String = ""`
- L76 `_lifted_id: int = 0`
- L77 `_fill_tween: Tween = null`
- L78 `_tab: int = Tab.ITEMS`
- L79 `_title: Label = null`
- L80 `_tab_buttons: Dictionary = {}`

Public API:
- L116-118 `setup(run: GameState) -> void` — Binds the tray to `run` and draws its chips.
- L122-141 `refresh() -> void` — Redraws every chip from the run's stash, keeping whatever drop preview is up.
- L145-150 `tab_button(tab: int) -> Button` — The button for `tab`, so tooling can switch the pile the way a player does.
- L155-160 `set_tab(tab: int) -> void` — Shows `tab`'s pile. A tab already on screen is left alone, so a drag crossing the tray never rebuilds the chips under the pointer.
- L164-165 `active_tab() -> int` — The pile the tray is showing.
- L169-170 `static tab_for(definition: ItemDefinition) -> int` — The pile `item_id` belongs in, so the window can meet a dragged piece with the pile it lands in.
- L174-177 `show_tab_for(item_id: String) -> void` — Switches to the pile `item_id` belongs in. A no-op while the tray already shows it.
- L181-182 `item_count() -> int` — How many non-stone instances the stash holds, whatever pile the tray is showing.
- L186-187 `stone_count() -> int` — How many stones the stash holds.
- L191-192 `count() -> int` — How many chips the tray holds, so the section title can state the count.
- L196-197 `chip(instance_id: int) -> Control` — The chip of one stashed instance, so a test can click it where a player would.
- L203-210 `instance_at(point: Vector2) -> int` — The instance id of the chip whose rect contains `point`, or 0. Read by the window when a carried stone is let go over the tray, so a drop on a finished item's c…
- L217-223 `set_drop_preview(item_id: String, active: bool) -> void` — Shows or hides the chip that is about to appear. `item_id` names the piece being carried; an empty id - or `active` false - takes the preview away again. A piec…
- L227-228 `is_drop_target() -> bool` — True while the tray is lit as a drop target.
- L232-233 `drop_preview() -> Control` — The preview chip, so a test can prove a carried item was previewed before it landed.
- L240-247 `set_lifted(instance_id: int, animate: bool = false) -> void` — Empties the slot of `instance_id` while that item is the piece in hand, so the tray never shows the same item twice. 0 fills that slot again - in place, from th…

Private:
- L84-111 `_init`
- L251-267 `_build_header`
- L270-277 `_tab_button`
- L280-296 `_refresh_tabs`
- L299-312 `_refresh_preview`
- L315-331 `_chip`
- L334-337 `_tooltip_for`
- L340-349 `_count_stones`
- L352-353 `_empty_key`
- L356-357 `_empty_source`
- L360-376 `_fill_in`
- L379-382 `_kill_fill`
- L385-389 `_well_box`
- L392-398 `_clear_row`
- L402-409 `_on_well_input`
- L412-419 `_on_chip_input`
- L422-423 `_on_chip_entered`

Uses: AccessibilityProfile, GameState, HudTooltipOverlay, InventoryChrome, InventoryItemVisuals, InventoryTooltipBuilder, ItemDefinition, PlacedItem
Used by: GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

