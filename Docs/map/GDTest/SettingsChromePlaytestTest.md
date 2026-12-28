<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SettingsChromePlaytestTest.gd` — `class_name SettingsChromePlaytestTest` extends `GdUnitTestSuite`

`150` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the chrome the options window wears above and around its pages: the heading band that opens a group, the tab strip, the focus ring and the slider handle.…

Constants:
- L11 `AUDIO_PATH: String = "user://_chrome_playtest_audio.json"`
- L12 `HOTKEY_PATH: String = "user://_chrome_playtest_hotkeys.json"`
- L13 `CONTROLLER_PATH: String`
- L14 `SETTLE_FRAMES: int = 12`
- L15 `POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"`

State:
- L17 `_popup: SettingsPopup`
- L18 `_driver: UiInteractionDriver`

Public API:
- L21-24 `after_test() -> void`
- L31-42 `test_the_tab_ring_waits_for_the_keyboard() -> void` — The window opens with the keyboard parked on the tab strip, so Left and Right work from the first press - but the ring that boxed the selected tab on the frame…
- L47-72 `test_every_options_group_opens_with_a_heading_band() -> void` — A heading is a band, not another caption: every group on the Hotkeys and Controller pages opens with one, and neither page repeats its own tab name above its fi…
- L78-94 `test_every_mixer_slider_wears_an_opaque_handle() -> void` — The handle on every mixer slider is drawn at full alpha. The engine's own grabber art is semi-transparent, so the one control the player is meant to grab sat on…
- L99-110 `test_the_bulk_cast_buttons_explain_themselves() -> void` — The two bulk cast buttons explain themselves: a tooltip that only repeats the name of the button under it is a guess, not an answer.

Private:
- L113-125 `_mount`
- L128-130 `_frames`
- L133-136 `_tabs_of`
- L139-141 `_has_band`
- L144-149 `_has_label_text`

Uses: AccessibilitySettings, AudioSettings, ControllerSettings, ControllerTabView, GraphicsSettings, HotkeySettings, HotkeysTabView, SettingsPopup, SettingsRowChrome, UiInteractionDriver
Used by: —
Loads: res://Scenes/HUD/SettingsPopup.tscn

