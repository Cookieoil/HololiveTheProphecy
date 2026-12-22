<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitInspectorPlaytestTest.gd` — `class_name UnitInspectorPlaytestTest` extends `GdUnitTestSuite`

`360` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route into the unit inspector: mount the shipped scene, then click a live unit with real pointer input and read the docked panel back. No…

Constants:
- L15 `SCENE_PATH: String`
- L17 `SEED: int = 424242` — A fixed seed, so the dealt hand and both rows are the same on every run.
- L18 `MAX_WAIT_FRAMES: int = 900`
- L19 `SETTLE_FRAMES: int = 24`
- L21 `TIME_SCALE: float = 8.0` — A headless run has no vsync, so a tween needs game time rather than frames.
- L22 `CONSENT_PATH: String`
- L23 `AUDIO_PATH: String = "user://_inspector_playtest_audio.json"`
- L24 `HOTKEY_PATH: String`
- L25 `CONTROLLER_PATH: String`
- L26 `LANGUAGE_PATH: String`
- L27 `DISPLAY_DIR: String = "user://_inspector_playtest_display"`
- L29 `GLOSSARY_TERM: String = "shield"` — A term the shipped glossary already explains, so the card stack has one to open.

State:
- L31 `_scene: BattleScene`
- L32 `_driver: UiInteractionDriver`

Public API:
- L35-37 `before_test() -> void`
- L40-47 `after_test() -> void`
- L137-148 `test_a_click_on_an_ally_opens_the_panel_on_that_ally() -> void` — A click on an ally opens one panel on that ally, with a chip per skill and the first skill already readable - no card is being held, and nothing on the board mo…
- L152-162 `test_a_click_on_an_enemy_opens_the_panel_on_its_row() -> void` — The enemy row reaches the same panel, and its pills are that row's units.
- L166-182 `test_the_side_tabs_switch_rows() -> void` — The two side tabs are real buttons: the enemy tab redraws the panel on that row.
- L186-196 `test_a_unit_pill_switches_the_inspected_unit() -> void` — A pill is the row's unit index: pressing the second one redraws on that unit.
- L200-221 `test_one_skill_is_read_at_a_time() -> void` — One skill at a time: the Even chip replaces the Odd prose instead of stacking it.
- L226-240 `test_a_second_click_on_the_open_chip_keeps_the_prose() -> void` — A second press on the open chip leaves its prose up: an inspector that folds into empty space reads as a broken panel, so the chip is a tab rather than a toggle…
- L245-254 `test_the_frame_docks_on_the_side_of_the_row_it_describes() -> void` — The frame docks on the row's own side - allies right, enemies left - so a player never reads their squad's numbers over the enemy row while the enemies' sit ove…
- L259-269 `test_a_board_click_switches_the_unit_without_closing() -> void` — A click on another unit while the frame is open switches it in place: closing first and reopening is the two-click hunt this surface exists to remove.
- L273-285 `test_the_intended_skill_is_tagged_this_turn() -> void` — An enemy's rolled intent is named on the frame, and it is the skill the chips open on.
- L289-307 `test_a_linked_term_opens_its_card_beside_the_panel() -> void` — A linked term inside the prose docks its card beside the panel, on the panel's own layer.
- L311-328 `test_escape_and_a_blank_click_close_it_without_playing_a_card() -> void` — Escape and a click on the dimmed backdrop both close it, and neither spends an action.
- L332-337 `test_a_target_prompt_leaves_the_panel_closed() -> void` — A board waiting for a skill target keeps the click: no panel may cover the units it names.
- L341-354 `test_the_flag_off_route_keeps_the_callout_and_leaves_enemies_inert() -> void` — With the flag off the shipped ally-kit callout is the route, and an enemy click is inert.

Private:
- L50-58 `_remove_tree`
- L61-86 `_open`
- L89-93 `_dismiss_consent`
- L96-98 `_frames`
- L101-106 `_wait_for_player_action`
- L109-110 `_inspector`
- L113-114 `_panel`
- L117-118 `_living_ally`
- L121-122 `_living_enemy`
- L125-133 `_click_unit`
- L357-358 `_copy`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, KeywordTooltipStack, SkillTooltipPopup, TelemetryConsent, TranslationLoader, UiInteractionDriver, Unit, UnitInspectorBinding, UnitInspectorPanel, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

