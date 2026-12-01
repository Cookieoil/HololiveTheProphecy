<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/AccessibilityTabView.gd` — `class_name AccessibilityTabView` extends `VBoxContainer`

`246` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L52 `_syncing: bool = false`

Public API:
- L64-68 `refresh(settings: AccessibilitySettings) -> void` — Pushes a record into the controls without emitting any change signal.

Private:
- L56-59 `_init`
- L73-82 `_build_layout`
- L85-93 `_build_colorblind_row`
- L96-116 `_build_intensity_row`
- L119-124 `_build_high_contrast_row`
- L127-135 `_build_scale_row`
- L138-143 `_build_reduced_motion_row`
- L146-151 `_build_reduce_flashes_row`
- L154-172 `_apply_values`
- L175-180 `_step_colorblind`
- L183-188 `_step_scale`
- L193-194 `_apply_inactive`
- L199-200 `_on_colorblind_prev`
- L203-204 `_on_colorblind_next`
- L207-212 `_on_intensity_changed`
- L215-220 `_on_high_contrast_toggled`
- L223-224 `_on_scale_prev`
- L227-228 `_on_scale_next`
- L231-236 `_on_reduced_motion_toggled`
- L239-244 `_on_reduce_flashes_toggled`

Uses: AccessibilitySettings, HudOptionsChrome, SettingsRowChrome
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

