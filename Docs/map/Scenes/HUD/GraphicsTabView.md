<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GraphicsTabView.gd` — `class_name GraphicsTabView` extends `VBoxContainer`

`390` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Graphics page of the options window: fullscreen, monitor, resolution, aspect ratio, window resizing, VSync, frame cap and MSAA. View-only, like the Sound an…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L19 `settings_changed(snapshot: Dictionary)` — A control changed. The payload is a fresh GraphicsSettings.to_dict().

Constants:
- L23 `TAB_TITLE: String = "Graphics"`
- L24 `DISPLAY_SECTION: String = "Display"`
- L25 `RENDERING_SECTION: String = "Rendering"`
- L26 `NONE_TEXT: String = "N/A"`
- L29 `MSAA_UNAVAILABLE_TEXT: String = "N/A (renderer)"` — What the MSAA stepper reads when the renderer cannot anti-alias 2D - the GL Compatibility renderer this project ships on cannot.
- L33 `EDITOR_NOTICE_TEXT: String = (` — Shown while the game runs inside the editor's embedded game window, where the engine refuses every window call. Says what is locked and how to unlock it, becaus…

State:
- L42 `fullscreen_check: CheckBox` — The Fullscreen switch, exposed so tooling can click the real control.
- L44 `display_option: OptionButton` — The monitor dropdown.
- L46 `resolution_option: OptionButton` — The windowed-resolution dropdown.
- L48 `aspect_option: OptionButton` — The aspect-ratio dropdown.
- L50 `resizing_check: CheckBox` — The window-resizing switch.
- L53 `editor_notice: Label` — The notice that explains why the window options are locked, shown only while the game runs inside the editor's embedded game window. Exposed so a test can read…
- L55 `vsync_prev: Button` — The VSync stepper's arrows and its value label.
- L56 `vsync_next: Button`
- L57 `vsync_label: Label`
- L59 `fps_prev: Button` — The frame-cap stepper's arrows and its value label.
- L60 `fps_next: Button`
- L61 `fps_label: Label`
- L63 `msaa_prev: Button` — The MSAA stepper's arrows and its value label.
- L64 `msaa_next: Button`
- L65 `msaa_label: Label`
- L69 `_source: GraphicsSettings`
- L72 `_syncing: bool = false`
- L76 `_embedded: bool = false`
- L79 `_msaa_supported: bool = true`

Public API:
- L98-113 `refresh(settings: GraphicsSettings, monitor_count: int, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings into the controls without emitting a change signal, so a refresh from the scene is never mistaken for a player edit. `embedded` says t…

Private:
- L83-86 `_init`
- L118-129 `_build_layout`
- L132-140 `_build_editor_notice`
- L143-148 `_build_fullscreen_row`
- L151-156 `_build_display_row`
- L159-164 `_build_resolution_row`
- L167-172 `_build_aspect_row`
- L175-180 `_build_resizing_row`
- L183-189 `_build_vsync_row`
- L192-198 `_build_fps_row`
- L201-207 `_build_msaa_row`
- L210-221 `_apply_monitors`
- L224-228 `_apply_fullscreen`
- L231-234 `_apply_editor_notice`
- L237-247 `_apply_aspect`
- L250-268 `_apply_resolution`
- L271-276 `_apply_steppers`
- L279-287 `_apply_msaa_stepper`
- L290-294 `_apply_resizing`
- L297-302 `_step_vsync`
- L305-310 `_step_fps`
- L313-318 `_step_msaa`
- L323-328 `_on_fullscreen_toggled`
- L331-336 `_on_display_selected`
- L339-348 `_on_resolution_selected`
- L351-356 `_on_aspect_selected`
- L359-364 `_on_resizing_toggled`
- L367-368 `_on_vsync_prev`
- L371-372 `_on_vsync_next`
- L375-376 `_on_fps_prev`
- L379-380 `_on_fps_next`
- L383-384 `_on_msaa_prev`
- L387-388 `_on_msaa_next`

Uses: GraphicsSettings, SettingsRowChrome
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

