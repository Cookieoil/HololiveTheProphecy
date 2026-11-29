<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ColorblindOverlayTest.gd` — `class_name ColorblindOverlayTest` extends `GdUnitTestSuite`

`71` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the full-screen correction layer's off/on contract: the layer must cost nothing while the correction is off, must never swallow a pointer, and must sit ab…

Constants:
- L7 `MODE_PARAMETER: StringName = &"mode"`
- L8 `INTENSITY_PARAMETER: StringName = &"intensity"`

Public API:
- L17-20 `test_a_new_overlay_is_hidden_so_the_extra_pass_costs_nothing() -> void`
- L23-26 `test_the_layer_sits_above_the_settings_window_and_the_consent_gate() -> void`
- L29-32 `test_the_filter_never_swallows_a_click() -> void`
- L35-38 `test_a_mode_off_keeps_the_layer_hidden_whatever_the_strength() -> void`
- L41-44 `test_a_zero_strength_keeps_the_layer_hidden_whatever_the_mode() -> void`
- L47-51 `test_a_mode_and_a_strength_show_the_correction() -> void`
- L54-62 `test_the_shader_receives_the_mode_and_the_clamped_strength() -> void`
- L65-70 `test_turning_the_correction_off_hides_the_layer_again() -> void`

Private:
- L11-14 `_overlay`

Uses: AccessibilitySettings, ColorblindOverlay
Used by: —
Loads: —

