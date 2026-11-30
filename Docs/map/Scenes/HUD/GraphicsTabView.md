<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GraphicsTabView.gd` — `class_name GraphicsTabView` extends `VBoxContainer`

`370` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Graphics page of the options window: fullscreen, monitor, resolution, aspect ratio, window resizing, VSync, frame cap and MSAA. View-only, like the Sound an…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L19 `settings_changed(snapshot: Dictionary)` — A control changed. The payload is a fresh GraphicsSettings.to_dict().

Constants:
- L23 `TAB_TITLE: String = "Graphics"`
- L24 `DISPLAY_SECTION: String = "Display"`
- L25 `RENDERING_SECTION: String = "Rendering"`
- L26 `NONE_TEXT: String = "N/A"`
- L30 `EDITOR_NOTICE_TEXT: String = (` — Shown while the game runs inside the editor's embedded game window, where the engine refuses every window call. Says what is locked and how to unlock it, becaus…

State:
- L39 `fullscreen_check: CheckBox` — The Fullscreen switch, exposed so tooling can click the real control.
- L41 `display_option: OptionButton` — The monitor dropdown.
- L43 `resolution_option: OptionButton` — The windowed-resolution dropdown.
- L45 `aspect_option: OptionButton` — The aspect-ratio dropdown.
- L47 `resizing_check: CheckBox` — The window-resizing switch.
- L50 `editor_notice: Label` — The notice that explains why the window options are locked, shown only while the game runs inside the editor's embedded game window. Exposed so a test can read…
- L52 `vsync_prev: Button` — The VSync stepper's arrows and its value label.
- L53 `vsync_next: Button`
- L54 `vsync_label: Label`
- L56 `fps_prev: Button` — The frame-cap stepper's arrows and its value label.
- L57 `fps_next: Button`
- L58 `fps_label: Label`
- L60 `msaa_prev: Button` — The MSAA stepper's arrows and its value label.
- L61 `msaa_next: Button`
- L62 `msaa_label: Label`
- L66 `_source: GraphicsSettings`
- L69 `_syncing: bool = false`
- L73 `_embedded: bool = false`

Public API:
- L92-103 `refresh(settings: GraphicsSettings, monitor_count: int, embedded: bool = false) -> void` — Pushes a GraphicsSettings into the controls without emitting a change signal, so a refresh from the scene is never mistaken for a player edit. `embedded` says t…

Private:
- L77-80 `_init`
- L108-119 `_build_layout`
- L122-130 `_build_editor_notice`
- L133-138 `_build_fullscreen_row`
- L141-146 `_build_display_row`
- L149-154 `_build_resolution_row`
- L157-162 `_build_aspect_row`
- L165-170 `_build_resizing_row`
- L173-179 `_build_vsync_row`
- L182-188 `_build_fps_row`
- L191-197 `_build_msaa_row`
- L200-211 `_apply_monitors`
- L214-218 `_apply_fullscreen`
- L221-224 `_apply_editor_notice`
- L227-237 `_apply_aspect`
- L240-258 `_apply_resolution`
- L261-267 `_apply_steppers`
- L270-274 `_apply_resizing`
- L277-282 `_step_vsync`
- L285-290 `_step_fps`
- L293-298 `_step_msaa`
- L303-308 `_on_fullscreen_toggled`
- L311-316 `_on_display_selected`
- L319-328 `_on_resolution_selected`
- L331-336 `_on_aspect_selected`
- L339-344 `_on_resizing_toggled`
- L347-348 `_on_vsync_prev`
- L351-352 `_on_vsync_next`
- L355-356 `_on_fps_prev`
- L359-360 `_on_fps_next`
- L363-364 `_on_msaa_prev`
- L367-368 `_on_msaa_next`

Uses: GraphicsSettings, SettingsRowChrome
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

