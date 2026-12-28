<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GraphicsTabView.gd` — `class_name GraphicsTabView` extends `VBoxContainer`

`403` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Graphics page of the options window: fullscreen, monitor, resolution, aspect ratio, window resizing, VSync, frame cap and MSAA. View-only, like the Sound an…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L23 `settings_changed(snapshot: Dictionary)` — A control changed. The payload is a fresh GraphicsSettings.to_dict().

Constants:
- L27 `TAB_TITLE: String = "Graphics"`
- L28 `DISPLAY_SECTION: String = "Display"`
- L29 `RENDERING_SECTION: String = "Rendering"`
- L30 `NOTICE_FONT_SIZE: int = 12`
- L31 `NONE_TEXT: String = "N/A"`
- L34 `MSAA_UNAVAILABLE_TEXT: String = "N/A (renderer)"` — What the MSAA stepper reads when the renderer cannot anti-alias 2D - the GL Compatibility renderer this project ships on cannot.
- L38 `EDITOR_NOTICE_TEXT: String = (` — Shown while the game runs inside the editor's embedded game window, where the engine refuses every window call. Says what is locked and how to unlock it, becaus…

State:
- L47 `fullscreen_check: CheckBox` — The Fullscreen switch, exposed so tooling can click the real control.
- L49 `display_option: CanvasDropdown` — The monitor dropdown.
- L51 `resolution_option: CanvasDropdown` — The windowed-resolution dropdown.
- L53 `aspect_option: CanvasDropdown` — The aspect-ratio dropdown.
- L55 `resizing_check: CheckBox` — The window-resizing switch.
- L58 `editor_notice: Label` — The notice that explains why the window options are locked, shown only while the game runs inside the editor's embedded game window. Exposed so a test can read…
- L60 `vsync_prev: Button` — The VSync stepper's arrows and its value label.
- L61 `vsync_next: Button`
- L62 `vsync_label: Label`
- L64 `fps_prev: Button` — The frame-cap stepper's arrows and its value label.
- L65 `fps_next: Button`
- L66 `fps_label: Label`
- L68 `msaa_prev: Button` — The MSAA stepper's arrows and its value label.
- L69 `msaa_next: Button`
- L70 `msaa_label: Label`
- L74 `_source: GraphicsSettings`
- L76 `_syncing: bool = false`
- L78 `_embedded: bool = false`
- L79 `_msaa_supported: bool = true`
- L80 `_primary: int = 0`

Public API:
- L97-113 `refresh(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings into the controls without emitting a change signal, so a refresh from the scene is never mistaken for a player edit. `monitors` is one…

Private:
- L84-87 `_init`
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
- L224-234 `_monitor_title`
- L237-241 `_apply_fullscreen`
- L244-247 `_apply_editor_notice`
- L250-260 `_apply_aspect`
- L263-281 `_apply_resolution`
- L284-289 `_apply_steppers`
- L292-300 `_apply_msaa_stepper`
- L303-307 `_apply_resizing`
- L310-315 `_step_vsync`
- L318-323 `_step_fps`
- L326-331 `_step_msaa`
- L336-341 `_on_fullscreen_toggled`
- L344-349 `_on_display_selected`
- L352-361 `_on_resolution_selected`
- L364-369 `_on_aspect_selected`
- L372-377 `_on_resizing_toggled`
- L380-381 `_on_vsync_prev`
- L384-385 `_on_vsync_next`
- L388-389 `_on_fps_prev`
- L392-393 `_on_fps_next`
- L396-397 `_on_msaa_prev`
- L400-401 `_on_msaa_next`

Uses: CanvasDropdown, GraphicsSettings, HudOptionsChrome, SettingsRowChrome, UiPalette
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

