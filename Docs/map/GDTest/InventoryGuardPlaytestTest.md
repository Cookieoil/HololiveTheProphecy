<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryGuardPlaytestTest.gd` — `class_name InventoryGuardPlaytestTest` extends `GdUnitTestSuite`

`210` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L96-122 `test_a_stone_released_over_the_open_drawer_never_sockets_a_hidden_chip() -> void` — The drawer covers the tray, so a release over it must do nothing: the stash chip underneath is not the target the pointer is on, and a carried stone must not so…

Private:
- L126-145 `_open`
- L148-152 `_dismiss_consent`
- L155-163 `_click`
- L166-169 `_bag_button`
- L172-176 `_clear_bag`
- L179-184 `_show_bag`
- L187-189 `_frames`
- L192-197 `_wait_for_player_action`
- L200-208 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, InventoryBinding, InventoryInspector, InventoryItemVisuals, InventoryPopup, PlacedItem, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

