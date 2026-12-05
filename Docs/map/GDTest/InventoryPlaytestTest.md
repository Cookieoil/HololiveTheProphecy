<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryPlaytestTest.gd` — `class_name InventoryPlaytestTest` extends `GdUnitTestSuite`

`512` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route through the shared bag: mount the shipped scene, put a few components in the bag, then open it with a real click on the Bag button…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods · Tests

Constants:
- L16 `SCENE_PATH: String`
- L18 `SEED: int = 424243` — A fixed seed, so the dealt hand is the same on every run.
- L19 `MAX_WAIT_FRAMES: int = 900`
- L20 `SETTLE_FRAMES: int = 24`
- L22 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L24 `CONSENT_PATH: String = "user://_bag_playtest_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer.
- L25 `AUDIO_PATH: String = "user://_bag_playtest_audio.json"`
- L26 `HOTKEY_PATH: String = "user://_bag_playtest_hotkeys.json"`
- L27 `CONTROLLER_PATH: String = "user://_bag_playtest_controller.json"`
- L28 `LANGUAGE_PATH: String = "user://_bag_playtest_language.json"`
- L29 `DISPLAY_DIR: String = "user://_bag_playtest_display"`

State:
- L33 `_scene: BattleScene`
- L34 `_driver: UiInteractionDriver`

Public API:
- L38-40 `before_test() -> void`
- L43-50 `after_test() -> void`
- L145-157 `test_the_bag_button_opens_the_window_and_escape_closes_it() -> void` — The Bag button opens the window, and Escape closes it again without leaking the press to the board behind it.
- L162-178 `test_the_bag_key_toggles_the_window_and_f1_still_opens_the_palette() -> void` — The bag's own key opens the window and closes it again, and F1 still lands on the tester palette: the two keys never claim the same press.
- L183-191 `test_the_button_is_absent_when_the_flag_is_off() -> void` — With the staged flag off the button is not on the bar at all, and its key does nothing: a run that is not in the experiment cannot open a bag it does not have.
- L196-212 `test_an_item_can_be_picked_up_and_moved_to_another_cell() -> void` — A placed item is picked up with a click and put down on another cell with a second click, and the run's numbers follow it - the bag is the only thing that chang…
- L217-238 `test_a_component_tucks_into_the_notch_of_an_l_shaped_item() -> void` — An L-shaped item leaves a notch that a one-cell item fits in. The click lands on the cell the notch sits in, which a bounding-box item panel would have swallowe…
- L243-263 `test_a_held_item_can_be_rotated_and_dropped_on_its_own_cells() -> void` — Rotating the item in hand and dropping it back on the cells it already covers: the held item's own tiles have to stop taking the press, or the same click would…
- L268-288 `test_a_placed_item_can_be_stashed_from_the_tray() -> void` — A click on the tray parks the item in hand in the stash, where it grants nothing, and its chip picks it straight back up.
- L293-305 `test_a_recipe_is_crafted_from_the_bench() -> void` — Two components and a banner are enough to craft a warblade, and the button that does it is a real button in a real list.
- L310-327 `test_hovering_an_item_fills_the_inspector() -> void` — The inspector follows the pointer: hovering a placed item's tile names it and states its bonus, and hovering a stash chip moves the panel to that item.
- L334-354 `test_a_shipped_battle_starts_with_the_example_kit() -> void` — The shipped config grants an example kit, so a first run opens onto four items already packed: a component, a shape, and two stones that can be placed for their…
- L359-371 `test_the_inventory_button_is_one_of_the_bar_icons() -> void` — The inventory wears the bar's one icon-button shape - a 28 px square with a glyph, no label and a two-line tooltip - so it reads as a fourth action beside Conve…
- L377-416 `test_the_inspector_tags_are_bare_icons_with_the_name_in_the_tooltip() -> void` — The tags the inspector draws are bare untinted icons, not a boxed pill with a word beside it: the component's own stand-in art, with its plain name in the icon'…
- L423-465 `test_a_held_item_follows_the_pointer_and_turns_with_it() -> void` — Picking an item up lifts a piece under the pointer and it keeps up: the footprint underneath the cells says where the item lands, the piece says what is in hand…
- L471-510 `test_a_stone_sockets_into_an_item_with_a_real_click() -> void` — A stone the bag owns goes into an item's primary slot with a real click on the socket, and the sentence under the name rewrites itself in the same frame: a stat…

Private:
- L54-62 `_remove_tree`
- L65-87 `_open`
- L90-94 `_dismiss_consent`
- L97-99 `_frames`
- L102-107 `_wait_for_player_action`
- L111-119 `_click`
- L122-125 `_bag_button`
- L128-129 `_bag`
- L134-138 `_clear_bag`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, InventoryBinding, InventoryItemVisuals, InventoryPopup, PlacedItem, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

