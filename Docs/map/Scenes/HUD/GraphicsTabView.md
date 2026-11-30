<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GraphicsTabView.gd` — `class_name GraphicsTabView` extends `VBoxContainer`

`328` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Graphics page of the options window: fullscreen, monitor, resolution, aspect ratio, window resizing, VSync, frame cap and MSAA. View-only, like the Sound an…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L19 `settings_changed(snapshot: Dictionary)` — A control changed. The payload is a fresh GraphicsSettings.to_dict().

Constants:
- L23 `TAB_TITLE: String = "Graphics"`
- L24 `DISPLAY_SECTION: String = "Display"`
- L25 `RENDERING_SECTION: String = "Rendering"`
- L26 `NONE_TEXT: String = "N/A"`

State:
- L31 `fullscreen_check: CheckBox` — The Fullscreen switch, exposed so tooling can click the real control.
- L33 `display_option: OptionButton` — The monitor dropdown.
- L35 `resolution_option: OptionButton` — The windowed-resolution dropdown.
- L37 `aspect_option: OptionButton` — The aspect-ratio dropdown.
- L39 `resizing_check: CheckBox` — The window-resizing switch.
- L41 `vsync_prev: Button` — The VSync stepper's arrows and its value label.
- L42 `vsync_next: Button`
- L43 `vsync_label: Label`
- L45 `fps_prev: Button` — The frame-cap stepper's arrows and its value label.
- L46 `fps_next: Button`
- L47 `fps_label: Label`
- L49 `msaa_prev: Button` — The MSAA stepper's arrows and its value label.
- L50 `msaa_next: Button`
- L51 `msaa_label: Label`
- L55 `_source: GraphicsSettings`
- L58 `_syncing: bool = false`

Public API:
- L71-80 `refresh(settings: GraphicsSettings, monitor_count: int) -> void` — Pushes a GraphicsSettings into the controls without emitting a change signal, so a refresh from the scene is never mistaken for a player edit.

Private:
- L62-65 `_init`
- L85-95 `_build_layout`
- L98-103 `_build_fullscreen_row`
- L106-111 `_build_display_row`
- L114-119 `_build_resolution_row`
- L122-127 `_build_aspect_row`
- L130-135 `_build_resizing_row`
- L138-144 `_build_vsync_row`
- L147-153 `_build_fps_row`
- L156-162 `_build_msaa_row`
- L165-176 `_apply_monitors`
- L179-182 `_apply_fullscreen`
- L185-195 `_apply_aspect`
- L198-216 `_apply_resolution`
- L219-225 `_apply_steppers`
- L228-232 `_apply_resizing`
- L235-240 `_step_vsync`
- L243-248 `_step_fps`
- L251-256 `_step_msaa`
- L261-266 `_on_fullscreen_toggled`
- L269-274 `_on_display_selected`
- L277-286 `_on_resolution_selected`
- L289-294 `_on_aspect_selected`
- L297-302 `_on_resizing_toggled`
- L305-306 `_on_vsync_prev`
- L309-310 `_on_vsync_next`
- L313-314 `_on_fps_prev`
- L317-318 `_on_fps_next`
- L321-322 `_on_msaa_prev`
- L325-326 `_on_msaa_next`

Uses: GraphicsSettings, SettingsRowChrome
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

