<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GraphicsTabView.gd` — `class_name GraphicsTabView` extends `VBoxContainer`

`417` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L109-125 `refresh(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings into the controls without emitting a change signal, so a refresh from the scene is never mistaken for a player edit. `monitors` is one…

Private:
- L90-93 `_init`
- L130-141 `_build_layout`
- L144-152 `_build_editor_notice`
- L155-160 `_build_fullscreen_row`
- L163-168 `_build_display_row`
- L171-176 `_build_resolution_row`
- L179-184 `_build_aspect_row`
- L187-192 `_build_resizing_row`
- L195-201 `_build_vsync_row`
- L204-210 `_build_fps_row`
- L213-219 `_build_msaa_row`
- L222-233 `_apply_monitors`
- L238-248 `_monitor_title`
- L251-255 `_apply_fullscreen`
- L258-261 `_apply_editor_notice`
- L264-274 `_apply_aspect`
- L277-295 `_apply_resolution`
- L298-303 `_apply_steppers`
- L306-314 `_apply_msaa_stepper`
- L317-321 `_apply_resizing`
- L324-329 `_step_vsync`
- L332-337 `_step_fps`
- L340-345 `_step_msaa`
- L350-355 `_on_fullscreen_toggled`
- L358-363 `_on_display_selected`
- L366-375 `_on_resolution_selected`
- L378-383 `_on_aspect_selected`
- L386-391 `_on_resizing_toggled`
- L394-395 `_on_vsync_prev`
- L398-399 `_on_vsync_next`
- L402-403 `_on_fps_prev`
- L406-407 `_on_fps_next`
- L410-411 `_on_msaa_prev`
- L414-415 `_on_msaa_next`

Uses: CanvasDropdown, GraphicsSettings, HudOptionsChrome, SettingsRowChrome
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

