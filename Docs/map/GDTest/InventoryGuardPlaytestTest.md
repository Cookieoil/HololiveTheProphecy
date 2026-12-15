<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryGuardPlaytestTest.gd` — `class_name InventoryGuardPlaytestTest` extends `GdUnitTestSuite`

`839` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the bag window's guard rails through real input: a locked item stays in the viewer while another item is picked up or crafted, and a stone released over t…

Sections: Constants · Private Variables · Lifecycle Methods · Tests · Private Methods

Constants:
- L8 `SCENE_PATH: String`
- L9 `SEED: int = 424245`
- L10 `MAX_WAIT_FRAMES: int = 900`
- L11 `SETTLE_FRAMES: int = 24`
- L13 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L15 `CONSENT_PATH: String = "user://_bag_guard_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer.
- L16 `AUDIO_PATH: String = "user://_bag_guard_audio.json"`
- L17 `HOTKEY_PATH: String = "user://_bag_guard_hotkeys.json"`
- L18 `CONTROLLER_PATH: String = "user://_bag_guard_controller.json"`
- L19 `LANGUAGE_PATH: String = "user://_bag_guard_language.json"`
- L20 `DISPLAY_DIR: String = "user://_bag_guard_display"`

State:
- L24 `_scene: BattleScene`
- L25 `_driver: UiInteractionDriver`

Public API:
- L29-31 `before_test() -> void`
- L34-41 `after_test() -> void`
- L49-91 `test_a_locked_item_keeps_the_viewer_when_another_item_is_held_or_crafted() -> void` — A locked item stays in the viewer whatever else the player picks up or crafts: the lock is a promise the panel keeps until Unlock, so grabbing another piece or…
- L96-125 `test_the_lock_button_keeps_a_carried_stone_in_hand() -> void` — The Lock button pins the host while a stone is already in hand: locking the host must not release the stone the player carried to its socket, so the next press…
- L130-156 `test_opening_the_drawer_releases_the_stone_before_it_can_socket_a_hidden_chip() -> void` — The drawer covers the tray, so opening it releases the stone in hand: nothing is left to socket into the chip hidden underneath, and a press on that covered sur…
- L162-189 `test_a_stone_dropped_onto_a_placed_item_sockets_it() -> void` — A stone dragged from the tray and dropped onto a placed item on the grid fills that item's first socket - the same result as clicking the item while the stone i…
- L195-225 `test_a_stone_dragged_onto_a_stashed_host_keeps_its_pile_on_screen() -> void` — A stone dragged onto a stashed host fills that host's socket instead of parking the stone, and the tray keeps the pile the chip is on even though the pointer cr…
- L231-249 `test_clicking_a_stashed_host_while_holding_a_stone_sockets_it() -> void` — Clicking a stashed host while a stone is in hand fills its first socket, exactly as clicking a placed host does: the click-to-place the window's hint advertises…
- L254-263 `test_clicking_the_scrim_closes_the_open_drawer() -> void` — The scrim dims the bag behind an open drawer, so a press on that dimmed surface closes the drawer instead of being swallowed: a covered surface reads as blocked…
- L268-277 `test_escape_closes_the_drawer_before_the_window() -> void` — Escape unwinds one layer at a time: it closes the open drawer before it closes the window, so a player who opened Craft by accident does not lose the whole inve…
- L282-294 `test_reopening_the_window_starts_with_the_drawer_closed() -> void` — Reopening the bag starts from the closed rail: a drawer left open when the window closed must not come back covering the grid on the next open.
- L299-311 `test_opening_a_drawer_releases_the_piece_in_hand() -> void` — Opening a drawer drops the piece in hand: a carried piece cannot float over a bag the drawer just covered, where every drop target behind the scrim is blocked.
- L316-333 `test_a_double_click_locks_the_item_without_leaving_it_in_hand() -> void` — A double click locks the item without leaving a copy in the hand: the second press is consumed by the window, so the grabbed tile it would otherwise hit never p…
- L338-369 `test_a_refused_drag_does_not_stash_the_piece_on_the_next_click() -> void` — A drop that lands nowhere leaves nothing armed: after a refused drag the next press is a press, not the release half of a drag that parks the piece in the tray…
- L374-392 `test_right_clicking_a_placed_stone_shows_it_in_the_stones_pile() -> void` — A stone right-clicked off the grid is in the pile the player is not looking at: the tray has to show it, or parking the piece reads as deleting it.
- L397-436 `test_a_support_stone_pip_does_not_wear_the_primary_border() -> void` — A stone in a support slot is drawn as a support stone: the lit pip marks the primary slot, so a slot 1 stone with slot 0 empty must not claim the item's own eff…
- L441-465 `test_unsocketing_a_stone_shows_the_pile_it_landed_in() -> void` — A stone taken out of a socket lands in the tray, so the switch must name the pile it landed in: a stone the tray is not showing reads as one the panel deleted.
- L470-489 `test_returning_a_stashed_piece_shows_the_pile_it_is_on() -> void` — A piece put back on the tray's pile while the tray shows the other one reappears where the player put it: a landing out of sight reads as a press that did nothi…
- L494-513 `test_the_tray_header_does_not_park_the_piece_in_hand() -> void` — The tray's header is the strip that switches its pile: a press that misses a tab by a few pixels must not park the piece in hand the way a press on the well und…
- L518-547 `test_a_socket_pip_sits_inside_the_cell_it_marks() -> void` — A socket pip is drawn inside the cell it marks: a choir's footprint corner is empty, so a pip anchored to the box would hang over the grid beside the item - or…
- L553-599 `test_a_full_socket_row_fits_the_cell_when_the_grid_shrinks() -> void` — A full socket row fits the cell it marks on the smallest grid the window shrinks to: three pips at their full size plus their gaps are wider than a `MIN_CELL_SI…
- L604-621 `test_a_drag_released_on_the_tray_header_keeps_the_piece_in_hand() -> void` — A piece dragged across the window and let go on the tray's header stays in hand: that strip switches the pile, so it must not park the piece the way the well un…
- L626-651 `test_a_stashed_piece_dragged_onto_the_header_keeps_its_grid_look() -> void` — A stashed piece carried onto the header keeps its grid look: the strip takes the pointer off the chip, not the piece out of the tray, so the chip the player see…
- L657-680 `test_crafting_a_piece_onto_the_tray_shows_the_pile_it_landed_in() -> void` — A piece the bench builds with nowhere to place it lands in the tray, so the switch must name the pile it landed in: a landing out of sight is the same "where di…
- L686-718 `test_replacing_a_socketed_stone_shows_where_the_old_one_landed() -> void` — A stone dropped into a slot that already holds one swaps the old stone into the tray, so the switch must name the pile it landed in: the piece the player now mi…
- L724-745 `test_a_piece_with_no_socket_cannot_be_locked() -> void` — The lock exists so a stone can travel to a host's socket without the viewer following the pointer, so a piece that offers no slot has nothing to hold: locking o…

Private:
- L749-768 `_open`
- L771-775 `_dismiss_consent`
- L778-786 `_click`
- L789-792 `_bag_button`
- L795-799 `_clear_bag`
- L802-807 `_show_bag`
- L811-813 `_stash_floor`
- L816-818 `_frames`
- L821-826 `_wait_for_player_action`
- L829-837 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, InventoryBinding, InventoryGridCanvas, InventoryInspector, InventoryItemVisuals, InventoryPopup, InventoryScreenFit, InventorySockets, InventoryStashView, PlacedItem, StoneEffect, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

