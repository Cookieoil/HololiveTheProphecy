<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GraphicsTabView.gd` — `class_name GraphicsTabView` extends `VBoxContainer`

`411` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Graphics page of the options window: fullscreen, monitor, resolution, aspect ratio, window resizing, VSync, frame cap and MSAA. View-only, like the Sound an…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L23 `settings_changed(snapshot: Dictionary)` — A control changed. The payload is a fresh GraphicsSettings.to_dict().

Constants:
- L27 `TAB_TITLE: String = "Graphics"`
- L28 `DISPLAY_SECTION: String = "Display"`
- L29 `RENDERING_SECTION: String = "Rendering"`
- L30 `NONE_TEXT: String = "N/A"`
- L33 `MSAA_UNAVAILABLE_TEXT: String = "N/A (renderer)"` — What the MSAA stepper reads when the renderer cannot anti-alias 2D - the GL Compatibility renderer this project ships on cannot.
- L37 `EDITOR_NOTICE_TEXT: String = (` — Shown while the game runs inside the editor's embedded game window, where the engine refuses every window call. Says what is locked and how to unlock it, becaus…

State:
- L46 `fullscreen_check: CheckBox` — The Fullscreen switch, exposed so tooling can click the real control.
- L48 `display_option: CanvasDropdown` — The monitor dropdown.
- L50 `resolution_option: CanvasDropdown` — The windowed-resolution dropdown.
- L52 `aspect_option: CanvasDropdown` — The aspect-ratio dropdown.
- L54 `resizing_check: CheckBox` — The window-resizing switch.
- L57 `editor_notice: Label` — The notice that explains why the window options are locked, shown only while the game runs inside the editor's embedded game window. Exposed so a test can read…
- L59 `vsync_prev: Button` — The VSync stepper's arrows and its value label.
- L60 `vsync_next: Button`
- L61 `vsync_label: Label`
- L63 `fps_prev: Button` — The frame-cap stepper's arrows and its value label.
- L64 `fps_next: Button`
- L65 `fps_label: Label`
- L67 `msaa_prev: Button` — The MSAA stepper's arrows and its value label.
- L68 `msaa_next: Button`
- L69 `msaa_label: Label`
- L73 `_source: GraphicsSettings`
- L76 `_syncing: bool = false`
- L80 `_embedded: bool = false`
- L83 `_msaa_supported: bool = true`
- L86 `_primary: int = 0`

Public API:
- L103-119 `refresh(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings into the controls without emitting a change signal, so a refresh from the scene is never mistaken for a player edit. `monitors` is one…

Private:
- L90-93 `_init`
- L124-135 `_build_layout`
- L138-146 `_build_editor_notice`
- L149-154 `_build_fullscreen_row`
- L157-162 `_build_display_row`
- L165-170 `_build_resolution_row`
- L173-178 `_build_aspect_row`
- L181-186 `_build_resizing_row`
- L189-195 `_build_vsync_row`
- L198-204 `_build_fps_row`
- L207-213 `_build_msaa_row`
- L216-227 `_apply_monitors`
- L232-242 `_monitor_title`
- L245-249 `_apply_fullscreen`
- L252-255 `_apply_editor_notice`
- L258-268 `_apply_aspect`
- L271-289 `_apply_resolution`
- L292-297 `_apply_steppers`
- L300-308 `_apply_msaa_stepper`
- L311-315 `_apply_resizing`
- L318-323 `_step_vsync`
- L326-331 `_step_fps`
- L334-339 `_step_msaa`
- L344-349 `_on_fullscreen_toggled`
- L352-357 `_on_display_selected`
- L360-369 `_on_resolution_selected`
- L372-377 `_on_aspect_selected`
- L380-385 `_on_resizing_toggled`
- L388-389 `_on_vsync_prev`
- L392-393 `_on_vsync_next`
- L396-397 `_on_fps_prev`
- L400-401 `_on_fps_next`
- L404-405 `_on_msaa_prev`
- L408-409 `_on_msaa_next`

Uses: CanvasDropdown, GraphicsSettings, HudOptionsChrome, SettingsRowChrome
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

