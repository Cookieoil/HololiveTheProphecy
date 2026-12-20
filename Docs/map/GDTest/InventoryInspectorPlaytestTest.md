<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryInspectorPlaytestTest.gd` — `class_name InventoryInspectorPlaytestTest` extends `GdUnitTestSuite`

`350` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the item viewer's layout through real input: the recipe icons sit right beside the item's name, the socket row sits right under the item's description ins…

Sections: Constants · Private Variables · Lifecycle Methods · Tests · Private Methods

Constants:
- L11 `SCENE_PATH: String`
- L12 `SEED: int = 424247`
- L13 `MAX_WAIT_FRAMES: int = 900`
- L14 `SETTLE_FRAMES: int = 24`
- L16 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L18 `CONSENT_PATH: String = "user://_bag_inspector_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer.
- L19 `AUDIO_PATH: String = "user://_bag_inspector_audio.json"`
- L20 `HOTKEY_PATH: String = "user://_bag_inspector_hotkeys.json"`
- L21 `CONTROLLER_PATH: String = "user://_bag_inspector_controller.json"`
- L22 `LANGUAGE_PATH: String = "user://_bag_inspector_language.json"`
- L23 `DISPLAY_DIR: String = "user://_bag_inspector_display"`

State:
- L27 `_scene: BattleScene`
- L28 `_driver: UiInteractionDriver`

Public API:
- L32-34 `before_test() -> void`
- L37-45 `after_test() -> void`
- L52-80 `test_the_socket_row_sits_under_the_items_description() -> void` — The stone slots are a line under the description, not a footer at the panel's floor: the row follows the words it belongs to with the panel's own small gap, ins…
- L86-113 `test_the_recipe_icons_sit_beside_the_item_name() -> void` — The parts an item is built from are read with its name: the bare icons sit right after the name text on the same line, with the lock button still at the row's r…
- L120-169 `test_a_long_item_name_trims_before_the_lock_button() -> void` — A translated name longer than the row can hold trims with an ellipsis inside the room the recipe icons and the lock button leave it: the icons and the lock stay…
- L175-203 `test_a_long_name_keeps_the_panel_on_screen_when_the_window_shrinks() -> void` — A panel showing a long item name still shrinks back inside a smaller window: the room the fitted column promises bounds the name, so the row's content minimum c…
- L210-250 `test_a_socket_scrolled_out_of_view_is_not_a_drop_target() -> void` — A socket the scroll has pushed out of the item viewer's view is not a drop target: the button still reports itself visible from under the clip, and a stone let…

Private:
- L255-274 `_open`
- L277-281 `_dismiss_consent`
- L284-292 `_click`
- L295-298 `_bag_button`
- L301-305 `_clear_bag`
- L308-313 `_show_bag`
- L316-323 `_name_text_width`
- L326-328 `_frames`
- L331-336 `_wait_for_player_action`
- L339-347 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, InventoryBinding, InventoryInspector, InventoryPopup, InventoryScreenFit, ItemDefinition, PlacedItem, StoneEffect, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

