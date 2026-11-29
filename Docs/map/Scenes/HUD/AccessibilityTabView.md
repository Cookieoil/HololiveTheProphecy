<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/AccessibilityTabView.gd` — `class_name AccessibilityTabView` extends `VBoxContainer`

`327` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Accessibility page of the options window: colour-blind correction and its strength, UI scale, reduced motion, reduced flashes and high-contrast text. View-o…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L12 `settings_changed(snapshot: Dictionary)` — A control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L14 `reset_requested` — The page's own "Reset to Default" was pressed.

Constants:
- L18 `TAB_TITLE: String = "Accessibility"`
- L19 `ROW_SEPARATION: int = 6`
- L20 `DIVIDER_HEIGHT: int = 1`
- L21 `DIVIDER_COLOR: Color = Color(0.45, 0.78, 0.95, 0.22)`
- L22 `CAPTION_SIZE: int = 12`
- L23 `STEP_SIZE: int = 12`
- L24 `SECTION_SIZE: int = 11`
- L25 `CAPTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L26 `VALUE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L27 `SECTION_COLOR: Color = Color(0.55, 0.86, 0.95)`
- L28 `STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)`
- L29 `STEP_LEFT_TEXT: String = "<"`
- L30 `STEP_RIGHT_TEXT: String = ">"`
- L31 `VALUE_MIN_WIDTH: float = 120.0`
- L32 `SLIDER_MIN_WIDTH: float = 220.0`
- L33 `READOUT_WIDTH: float = 40.0`
- L34 `RESET_TEXT: String = "Reset to Default"`

State:
- L39 `colorblind_prev: Button` — The colour-blind mode stepper's arrows and its value label.
- L40 `colorblind_next: Button`
- L41 `colorblind_label: Label`
- L43 `intensity_slider: HSlider` — The correction strength slider and its readout.
- L44 `intensity_readout: Label`
- L46 `scale_prev: Button` — The UI-scale stepper's arrows and its value label.
- L47 `scale_next: Button`
- L48 `scale_label: Label`
- L50 `reduced_motion_check: CheckBox` — The three switches.
- L51 `reduce_flashes_check: CheckBox`
- L52 `high_contrast_check: CheckBox`
- L54 `reset_button: Button` — The page's own reset button.
- L58 `_source: AccessibilitySettings`
- L61 `_syncing: bool = false`

Public API:
- L73-77 `refresh(settings: AccessibilitySettings) -> void` — Pushes a record into the controls without emitting any change signal.

Private:
- L65-68 `_init`
- L82-92 `_build_layout`
- L95-101 `_add_section`
- L104-110 `_build_colorblind_row`
- L113-136 `_build_intensity_row`
- L139-146 `_build_high_contrast_row`
- L149-155 `_build_scale_row`
- L158-165 `_build_reduced_motion_row`
- L168-175 `_build_reduce_flashes_row`
- L178-186 `_build_reset_row`
- L189-208 `_build_row`
- L211-226 `_build_stepper_group`
- L229-237 `_make_step_button`
- L240-255 `_apply_values`
- L258-263 `_step_colorblind`
- L266-271 `_step_scale`
- L276-277 `_on_colorblind_prev`
- L280-281 `_on_colorblind_next`
- L284-289 `_on_intensity_changed`
- L292-297 `_on_high_contrast_toggled`
- L300-301 `_on_scale_prev`
- L304-305 `_on_scale_next`
- L308-313 `_on_reduced_motion_toggled`
- L316-321 `_on_reduce_flashes_toggled`
- L324-325 `_on_reset_pressed`

Uses: AccessibilitySettings, DebugMenuPopup
Used by: GDTest/BattleScenePlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

