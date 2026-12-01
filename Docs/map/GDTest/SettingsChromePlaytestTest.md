<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SettingsChromePlaytestTest.gd` — `class_name SettingsChromePlaytestTest` extends `GdUnitTestSuite`

`147` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the chrome the options window wears above and around its pages: the heading band that opens a group, the tab strip, the focus ring and the slider handle.…

Constants:
- L11 `AUDIO_PATH: String = "user://_chrome_playtest_audio.json"`
- L12 `HOTKEY_PATH: String = "user://_chrome_playtest_hotkeys.json"`
- L13 `CONTROLLER_PATH: String`
- L14 `SETTLE_FRAMES: int = 12`

State:
- L16 `_popup: SettingsPopup`
- L17 `_driver: UiInteractionDriver`

Public API:
- L20-23 `after_test() -> void`
- L30-41 `test_the_tab_ring_waits_for_the_keyboard() -> void` — The window opens with the keyboard parked on the tab strip, so Left and Right work from the first press - but the ring that boxed the selected tab on the frame…
- L46-71 `test_every_options_group_opens_with_a_heading_band() -> void` — A heading is a band, not another caption: every group on the Hotkeys and Controller pages opens with one, and neither page repeats its own tab name above its fi…
- L77-91 `test_every_mixer_slider_wears_an_opaque_handle() -> void` — The handle on every mixer slider is drawn at full alpha. The engine's own grabber art is semi-transparent, so the one control the player is meant to grab sat on…
- L96-107 `test_the_bulk_cast_buttons_explain_themselves() -> void` — The two bulk cast buttons explain themselves: a tooltip that only repeats the name of the button under it is a guess, not an answer.

Private:
- L110-121 `_mount`
- L124-126 `_frames`
- L129-132 `_tabs_of`
- L136-138 `_has_band`
- L141-146 `_has_label_text`

Uses: AccessibilitySettings, AudioSettings, ControllerSettings, ControllerTabView, GraphicsSettings, HotkeySettings, HotkeysTabView, HudOptionsChrome, SettingsPopup, UiInteractionDriver
Used by: —
Loads: —

