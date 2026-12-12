<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/AccessibilityTabView.gd` — `class_name AccessibilityTabView` extends `VBoxContainer`

`243` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Accessibility page of the options window: colour-blind correction and its strength, UI scale, reduced motion, reduced flashes and high-contrast text. View-o…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L18 `settings_changed(snapshot: Dictionary)` — A control changed. The payload is a fresh AccessibilitySettings.to_dict().

Constants:
- L22 `TAB_TITLE: String = "Accessibility"`
- L23 `VISION_SECTION: String = "Vision"`
- L24 `READING_SECTION: String = "Reading"`
- L25 `MOTION_SECTION: String = "Motion"`
- L26 `SLIDER_MIN_WIDTH: float = 220.0`
- L27 `READOUT_WIDTH: float = 40.0`

State:
- L32 `colorblind_prev: Button` — The colour-blind mode stepper's arrows and its value label.
- L33 `colorblind_next: Button`
- L34 `colorblind_label: Label`
- L36 `intensity_slider: HSlider` — The correction strength slider and its readout.
- L37 `intensity_readout: Label`
- L39 `scale_prev: Button` — The UI-scale stepper's arrows and its value label.
- L40 `scale_next: Button`
- L41 `scale_label: Label`
- L43 `reduced_motion_check: CheckBox` — The three switches.
- L44 `reduce_flashes_check: CheckBox`
- L45 `high_contrast_check: CheckBox`
- L49 `_source: AccessibilitySettings`
- L51 `_syncing: bool = false`

Public API:
- L63-67 `refresh(settings: AccessibilitySettings) -> void` — Pushes a record into the controls without emitting any change signal.

Private:
- L55-58 `_init`
- L72-81 `_build_layout`
- L84-92 `_build_colorblind_row`
- L95-115 `_build_intensity_row`
- L118-123 `_build_high_contrast_row`
- L126-134 `_build_scale_row`
- L137-142 `_build_reduced_motion_row`
- L145-150 `_build_reduce_flashes_row`
- L153-171 `_apply_values`
- L174-179 `_step_colorblind`
- L182-187 `_step_scale`
- L190-191 `_apply_inactive`
- L196-197 `_on_colorblind_prev`
- L200-201 `_on_colorblind_next`
- L204-209 `_on_intensity_changed`
- L212-217 `_on_high_contrast_toggled`
- L220-221 `_on_scale_prev`
- L224-225 `_on_scale_next`
- L228-233 `_on_reduced_motion_toggled`
- L236-241 `_on_reduce_flashes_toggled`

Uses: AccessibilitySettings, HudOptionsChrome, SettingsRowChrome
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

