<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GraphicsTabView.gd` — `class_name GraphicsTabView` extends `VBoxContainer`

`405` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L81 `_msaa_supported: bool = true`
- L82 `_primary: int = 0`

Public API:
- L99-115 `refresh(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings into the controls without emitting a change signal, so a refresh from the scene is never mistaken for a player edit. `monitors` is one…

Private:
- L86-89 `_init`
- L120-131 `_build_layout`
- L134-142 `_build_editor_notice`
- L145-150 `_build_fullscreen_row`
- L153-158 `_build_display_row`
- L161-166 `_build_resolution_row`
- L169-174 `_build_aspect_row`
- L177-182 `_build_resizing_row`
- L185-191 `_build_vsync_row`
- L194-200 `_build_fps_row`
- L203-209 `_build_msaa_row`
- L212-223 `_apply_monitors`
- L226-236 `_monitor_title`
- L239-243 `_apply_fullscreen`
- L246-249 `_apply_editor_notice`
- L252-262 `_apply_aspect`
- L265-283 `_apply_resolution`
- L286-291 `_apply_steppers`
- L294-302 `_apply_msaa_stepper`
- L305-309 `_apply_resizing`
- L312-317 `_step_vsync`
- L320-325 `_step_fps`
- L328-333 `_step_msaa`
- L338-343 `_on_fullscreen_toggled`
- L346-351 `_on_display_selected`
- L354-363 `_on_resolution_selected`
- L366-371 `_on_aspect_selected`
- L374-379 `_on_resizing_toggled`
- L382-383 `_on_vsync_prev`
- L386-387 `_on_vsync_next`
- L390-391 `_on_fps_prev`
- L394-395 `_on_fps_next`
- L398-399 `_on_msaa_prev`
- L402-403 `_on_msaa_next`

Uses: CanvasDropdown, GraphicsSettings, HudOptionsChrome, SettingsRowChrome
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

