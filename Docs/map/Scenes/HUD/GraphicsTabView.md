<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GraphicsTabView.gd` — `class_name GraphicsTabView` extends `VBoxContainer`

`414` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Graphics page of the options window: fullscreen, monitor, resolution, aspect ratio, window resizing, VSync, frame cap and MSAA. View-only, like the Sound an…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L13 `settings_changed(snapshot: Dictionary)` — A control changed. The payload is a fresh GraphicsSettings.to_dict().
- L15 `reset_requested` — The page's own "Reset to Default" was pressed.

Constants:
- L19 `TAB_TITLE: String = "Graphics"`
- L20 `ROW_SEPARATION: int = 6`
- L21 `DIVIDER_HEIGHT: int = 1`
- L22 `DIVIDER_COLOR: Color = Color(0.45, 0.78, 0.95, 0.22)`
- L23 `CAPTION_SIZE: int = 12`
- L24 `STEP_SIZE: int = 12`
- L25 `CAPTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L26 `VALUE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L27 `STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)`
- L28 `STEP_LEFT_TEXT: String = "<"`
- L29 `STEP_RIGHT_TEXT: String = ">"`
- L30 `VALUE_MIN_WIDTH: float = 120.0`
- L31 `DROPDOWN_MIN_WIDTH: float = 190.0`
- L32 `NONE_TEXT: String = "N/A"`
- L33 `RESET_TEXT: String = "Reset to Default"`

State:
- L38 `fullscreen_check: CheckBox` — The Fullscreen switch, exposed so tooling can click the real control.
- L40 `display_option: OptionButton` — The monitor dropdown.
- L42 `resolution_option: OptionButton` — The windowed-resolution dropdown.
- L44 `aspect_option: OptionButton` — The aspect-ratio dropdown.
- L46 `resizing_check: CheckBox` — The window-resizing switch.
- L48 `vsync_prev: Button` — The VSync stepper's arrows and its value label.
- L49 `vsync_next: Button`
- L50 `vsync_label: Label`
- L52 `fps_prev: Button` — The frame-cap stepper's arrows and its value label.
- L53 `fps_next: Button`
- L54 `fps_label: Label`
- L56 `msaa_prev: Button` — The MSAA stepper's arrows and its value label.
- L57 `msaa_next: Button`
- L58 `msaa_label: Label`
- L60 `reset_button: Button` — The page's own reset button.
- L64 `_source: GraphicsSettings`
- L67 `_syncing: bool = false`

Public API:
- L80-89 `refresh(settings: GraphicsSettings, monitor_count: int) -> void` — Pushes a GraphicsSettings into the controls without emitting a change signal, so a refresh from the scene is never mistaken for a player edit.

Private:
- L71-74 `_init`
- L94-103 `_build_layout`
- L106-113 `_build_fullscreen_row`
- L116-121 `_build_display_row`
- L124-129 `_build_resolution_row`
- L132-137 `_build_aspect_row`
- L140-147 `_build_resizing_row`
- L150-156 `_build_vsync_row`
- L159-165 `_build_fps_row`
- L168-174 `_build_msaa_row`
- L177-185 `_build_reset_row`
- L188-207 `_build_row`
- L210-225 `_build_stepper_group`
- L228-236 `_make_step_button`
- L239-244 `_make_dropdown`
- L247-258 `_apply_monitors`
- L261-264 `_apply_fullscreen`
- L267-277 `_apply_aspect`
- L280-298 `_apply_resolution`
- L301-307 `_apply_steppers`
- L310-314 `_apply_resizing`
- L317-322 `_step_vsync`
- L325-330 `_step_fps`
- L333-338 `_step_msaa`
- L343-348 `_on_fullscreen_toggled`
- L351-356 `_on_display_selected`
- L359-368 `_on_resolution_selected`
- L371-376 `_on_aspect_selected`
- L379-384 `_on_resizing_toggled`
- L387-388 `_on_vsync_prev`
- L391-392 `_on_vsync_next`
- L395-396 `_on_fps_prev`
- L399-400 `_on_fps_next`
- L403-404 `_on_msaa_prev`
- L407-408 `_on_msaa_next`
- L411-412 `_on_reset_pressed`

Uses: DebugMenuPopup, GraphicsSettings
Used by: GDTest/BattleScenePlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

