<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ConvertButtonTest.gd` — `class_name ConvertButtonTest` extends `GdUnitTestSuite`

`398` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the Convert plate (`Scenes/HUD/ConvertButton.gd`): the End Turn plate's square chrome in a calmer voice, the constraint that disables it once the turn has…

Sections: Constants · Private Variables · Harness · The plate's own chrome · The two states of a turn · The plate where a player now finds it

Constants:
- L13 `SCENE_PATH: String`
- L14 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"`
- L15 `ANCHOR_PATH: String = "HUD/EndTurnAnchor"`
- L16 `PLATE_PATH: String = "HUD/EndTurnAnchor/ConvertButton"`
- L17 `END_TURN_PATH: String = "HUD/EndTurnAnchor/EndTurnButton"`
- L19 `OLD_BAR_PATH: String` — The top-bar slot the plate was moved out of.
- L21 `RAIL_PATH: String` — The ally Moxie rail above the corner the plates occupy.
- L25 `RIGHT_MARGIN_MAX: float = 56.0` — The plate is parked in the corner of `HUD/EndTurnAnchor`, whose own `offset_right` sets the gap from the screen edge (50 px). The caps keep this check about the…
- L28 `MIN_GAP: float = 10.0` — The breathing room between the two plates: wide enough that a reach for Convert does not land on End Turn, narrow enough that the pair still reads as one cluste…
- L29 `MAX_GAP: float = 24.0`
- L30 `MAX_HEIGHT: float = 48.0`
- L31 `TITLE_TEXT: String = "Convert"`
- L32 `BODY_TEXT: String = "Spend 1 action to gain 1 merge."`
- L34 `SEED: int = 424242` — A fixed seed, so the deal behind the plate is the same on every run.
- L35 `SETTLE_FRAMES: int = 24`
- L36 `MAX_WAIT_FRAMES: int = 1800`
- L38 `TIME_SCALE: float = 8.0` — The intro, the deal and the fades are animation-driven, and a headless run has no vsync.
- L40 `SCRATCH_DIR: String = "user://convert_button_test"` — Throwaway consent / mix / display files, so playing the game never overwrites a real answer.

State:
- L44 `_scene: BattleScene = null`
- L45 `_driver: UiInteractionDriver = null`

Public API:
- L49-52 `before_test() -> void`
- L55-61 `after_test() -> void`
- L153-185 `test_the_plate_wears_the_end_turn_chrome_in_a_calmer_voice() -> void` — The plate is the End Turn plate's sibling, not a second button: the same keycap surface and the same square corners, told apart by a smaller type and the accent…
- L190-203 `test_the_plate_wraps_its_own_word() -> void` — The bar is its own word and padding, never a fixed frame: it is exactly its content minimum, it never wraps to a second line, and a longer word makes it wider r…
- L208-219 `test_the_plate_keeps_the_engine_tooltip_out() -> void` — The plate names itself on hover, and the engine's own popup stays out of the way: an empty `_get_tooltip()` is what leaves `HudTooltipOverlay` as the only slab…
- L225-242 `test_the_plate_needs_an_action_left_and_an_open_turn() -> void` — A press costs an action, so the plate needs both an action to spend and an open turn - the dead click `_handle_convert()` would only answer with a message never…
- L247-259 `test_the_plate_fades_in_and_out_with_the_turn() -> void` — The plate arrives with the turn and leaves with the press that spends it, so the enemy phase has no button left to press and the next turn opens on a button tha…
- L267-314 `test_the_plate_sits_under_the_end_turn_plate_at_the_bottom_right_of_the_hand() -> void` — The relocation itself: the bar no longer carries the button, and the plate hangs under the End Turn plate in the hand's free corner. The pair shares one right e…
- L319-335 `test_hovering_the_plate_opens_its_tooltip_on_the_board() -> void` — A real pointer on the plate opens the slab the board draws, with the two lines the plate promised: the action it spends and the merge it buys.
- L340-357 `test_pressing_the_plate_spends_one_action_for_one_merge() -> void` — The press still reaches the turn loop from where the plate now stands: one action leaves and one merge arrives, and the turn stays open on the plate a player ca…
- L362-376 `test_spending_the_last_action_turns_the_plate_off() -> void` — The constraint the plate exists to hold: once the last action is spent, Convert is off and the End Turn plate is the only leaf still lit, so the way out of the…
- L381-396 `test_the_plate_leaves_with_the_turn_and_returns_with_the_next() -> void` — Ending the turn takes the plate off screen with the End Turn plate, and the next player phase brings it back pressable.

Private:
- L64-74 `_remove_tree`
- L77-79 `_frames`
- L82-85 `_make_plate`
- L88-108 `_open`
- L111-115 `_dismiss_consent`
- L118-123 `_wait_for_player_action`
- L126-131 `_wait_until`
- L134-135 `_wait_until_hidden`
- L138-146 `_texts`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, ConvertButton, EndTurnButton, HotkeysTabView, HudTooltip, HudTooltipOverlay, RunSaveBinding, SettingsRowChrome, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

