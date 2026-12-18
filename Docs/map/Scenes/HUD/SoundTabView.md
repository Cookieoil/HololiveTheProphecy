<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SoundTabView.gd` — `class_name SoundTabView` extends `VBoxContainer`

`311` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Sound page of the options window: one row per audio bus, with the readout the reference options screen shows, a mute button beside each slider, and the two…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L17 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L19 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L21 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L23 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.

Constants:
- L28 `TAB_TITLE: String = "Sound"` — The tab title, and the node name the TabContainer shows as the tab label.
- L29 `SLIDER_MIN_WIDTH: float = 260.0`
- L30 `READOUT_WIDTH: float = 34.0`
- L31 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L32 `ROW_SEPARATION: int = 8`
- L33 `CAPTION_SIZE: int = 12`
- L34 `VALUE_SIZE: int = 12`
- L35 `BUTTON_STATES: Array[String]`
- L36 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L37 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L39 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)` — A muted channel's number, so silence reads as a state rather than as a volume of zero.
- L42 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L44 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L45 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L48 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L49 `UNMUTE_ICON: Texture2D`

State:
- L55 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L56 `mute_buttons: Dictionary = {}`
- L57 `readouts: Dictionary = {}`
- L59 `mute_all_box: CheckBox` — The two global switches.
- L60 `mute_unfocused_box: CheckBox`
- L65 `_syncing: bool = false`

Public API:
- L78-82 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…

Private:
- L69-72 `_init`
- L88-108 `_build_layout`
- L111-161 `_build_channel_row`
- L164-169 `_make_check`
- L172-178 `_make_label`
- L181-186 `_bus_title`
- L189-194 `_slider_for`
- L197-202 `_mute_button_for`
- L205-217 `_apply_volumes`
- L220-235 `_apply_mutes`
- L238-243 `_apply_readout`
- L246-255 `_style_mute_button`
- L258-267 `_percent_of`
- L270-280 `_truthy`
- L285-290 `_on_slider_changed`
- L293-297 `_on_mute_toggled`
- L300-303 `_on_mute_all_toggled`
- L306-309 `_on_mute_unfocused_toggled`

Uses: AudioSettings, DebugMenuPopup, HudOptionsChrome, SettingsRowChrome
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

