<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudValues.gd` — `class_name HudValues` extends `RefCounted`

`47` lines · [back to the map](../../../CODEBASE_MAP.md)

> Shared HUD helpers for percent conversion, loose booleans and fade-in tweens.

Sections: Public Methods

Public API:
- L7-16 `static percent_of(raw: Variant) -> int` — Converts a 0.0-1.0 linear value to the 0-100 HUD percentage scale.
- L20-30 `static truthy(raw: Variant) -> bool` — Coerces a bool or non-zero number to a loose boolean; other types are false.
- L34-45 `static fade_in(owner: CanvasItem, existing: Tween, duration: float, reduced_motion: bool) -> Tween` — Starts a fade-in tween, or snaps visible under reduced motion; returns the tween or null.

Uses: AccessibilityProfile, AudioSettings
Used by: Scenes/HUD/ResumeRunPrompt.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SoundTabView.gd, Scenes/HUD/TelemetryConsentPopup.gd
Loads: —

