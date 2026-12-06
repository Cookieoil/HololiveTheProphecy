<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryWindowPlaytestTest.gd` — `class_name InventoryWindowPlaytestTest` extends `GdUnitTestSuite`

`707` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the bag window's own furniture through real input: the eight-by-eight grid it now draws, the chip a stashed item is lifted as and the travel home when it…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods · Tests

Constants:
- L13 `SCENE_PATH: String`
- L15 `SEED: int = 424243` — A fixed seed, so the dealt hand is the same on every run.
- L16 `MAX_WAIT_FRAMES: int = 900`
- L17 `SETTLE_FRAMES: int = 24`
- L19 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L21 `CONSENT_PATH: String = "user://_bag_window_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer.
- L22 `AUDIO_PATH: String = "user://_bag_window_audio.json"`
- L23 `HOTKEY_PATH: String = "user://_bag_window_hotkeys.json"`
- L24 `CONTROLLER_PATH: String = "user://_bag_window_controller.json"`
- L25 `LANGUAGE_PATH: String = "user://_bag_window_language.json"`
- L26 `DISPLAY_DIR: String = "user://_bag_window_display"`
- L28 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"` — The board's own tooltip node, so a hover can be read back as the slab a player sees.

State:
- L32 `_scene: BattleScene`
- L33 `_driver: UiInteractionDriver`

Public API:
- L37-39 `before_test() -> void`
- L42-49 `after_test() -> void`
- L161-174 `test_the_shipped_bag_is_an_eight_by_eight_grid() -> void` — The shipped bag is the bigger grid: eight by eight is sixty-four cells, and the far corner is on screen and reachable, because a zone nobody can click is not a…
- L181-220 `test_a_stash_item_is_lifted_as_a_chip_and_turns_into_the_piece_outside_the_tray() -> void` — A stashed item is lifted as the chip it sits in, and only turns into the grid footprint once it leaves the tray. The slot it came from is left blank while it is…
- L227-258 `test_a_stash_item_let_go_over_the_tray_travels_back_to_its_chip() -> void` — A stashed item let go over the tray it came from has not moved: the piece travels back to its own chip instead of staying in the hand, and the bag is untouched…
- L263-303 `test_a_recipe_card_states_itself_in_the_item_header() -> void` — Hovering a recipe card states it in the header the item panel draws - the name, then the bare icons of the parts it eats - rather than a written-out "built from…
- L310-341 `test_a_dragged_piece_is_previewed_in_the_slot_it_will_take() -> void` — A piece dragged over an empty tray is previewed in the slot it will take - the first place in the tray - and the line that says the tray is empty steps out of t…
- L347-376 `test_the_piece_in_hand_is_solid_and_refuses_where_the_bag_is_full() -> void` — The piece in the hand is the item itself, drawn solid: at full opacity the slot borders underneath cannot show through it. What the landing ghost used to say in…
- L382-410 `test_the_item_panel_brackets_its_words_with_two_pictures() -> void` — The item panel brackets its words with two pictures of the item: the item's own art at the top of the left edge, bare, and its footprint at the top of the right…
- L416-451 `test_the_squad_bonus_lists_each_number_behind_its_icon() -> void` — The bonus fold states what the bag is worth as the numbers themselves, not as a sentence: every stat is a bare icon with its own name and signed value beside it…
- L458-484 `test_the_stashed_starting_stone_can_be_carried_into_the_bag() -> void` — A stone a loaded run starts with sits in the stash rather than in the bag: the chip is lifted off the tray by a plain click, carried to a free group of cells an…
- L501-534 `test_a_held_stone_fills_a_socket_and_the_socket_gives_it_back() -> void` — A stone in the tray reaches a finished item's slot through the controls a player reaches: hover the item so the panel describes it, lift the stone off the tray,…
- L540-567 `test_a_held_stone_keeps_the_slotted_item_on_screen() -> void` — The socket row has to survive the trip to it. Lifting a stone must not move the panel onto the stone, and neither must the pointer crossing another piece on its…
- L573-593 `test_a_stone_lifted_first_finds_the_item_it_belongs_in() -> void` — A player who lifts the stone first - without ever pointing at the item it belongs in - still gets the socket row: the panel goes to the first item the bag owns…
- L599-624 `test_a_stone_dragged_onto_a_socket_fills_that_socket() -> void` — A stone dragged from the tray onto a socket button lands in that socket, not in the first one and not back in the tray. `begin_drag` presses on the chip and dra…
- L630-646 `test_the_panel_states_what_a_stone_does_in_each_slot() -> void` — A stone is worth two lines its description never carries: what it does in the primary slot, where it twists the item's own mechanic, and what it does in a later…
- L652-677 `test_the_panel_rewrites_a_socketed_items_line() -> void` — A socketed item reads as the effect its row actually compiles to, in this item's own numbers: the panel must not keep promising the authored line once a stone h…
- L683-705 `test_the_carried_piece_glides_to_the_cell_it_is_heading_for() -> void` — The carried piece travels to the spot it is heading for instead of being written there. The frame the pointer lands on a far cell it is still where it was - the…

Private:
- L53-61 `_remove_tree`
- L64-86 `_open`
- L89-93 `_dismiss_consent`
- L96-98 `_frames`
- L101-106 `_wait_for_player_action`
- L110-118 `_click`
- L121-124 `_bag_button`
- L129-133 `_clear_bag`
- L138-143 `_show_bag`
- L148-154 `_bonus_words`
- L489-494 `_first_stashed_stone`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, GridInventory, HudTooltipOverlay, InventoryBenchView, InventoryBinding, InventoryBonusView, InventoryGridCanvas, InventoryItemVisuals, InventoryPopup, ItemDefinition, PlacedItem, StoneEffect, StoneText, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

