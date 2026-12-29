<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Accessibility/AccessibilitySettings.gd` — `class_name AccessibilitySettings` extends `RefCounted`

`233` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's accessibility preferences: colour-blind correction, UI scale, reduced motion and reduced screen flashes. Pure on purpose, like GraphicsSettings: no…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L11 `SCHEMA_VERSION: int = 1`
- L12 `DEFAULT_PATH: String = "user://accessibility_settings.json"`
- L14 `COLORBLIND_OFF: String = "off"`
- L15 `COLORBLIND_PROTANOPIA: String = "protanopia"`
- L16 `COLORBLIND_DEUTERANOPIA: String = "deuteranopia"`
- L17 `COLORBLIND_TRITANOPIA: String = "tritanopia"`
- L18 `ALL_COLORBLIND_MODES: Array[String] = [`
- L24 `COLORBLIND_TITLES: Dictionary = {`
- L32 `SHADER_OFF: int = 0` — Shader mode indices, in the order the fragment shader's branch reads them.
- L33 `SHADER_PROTANOPIA: int = 1`
- L34 `SHADER_DEUTERANOPIA: int = 2`
- L35 `SHADER_TRITANOPIA: int = 3`
- L38 `SCALE_CHOICES: Array[int] = [100, 115, 130, 150]` — UI scales offered by the stepper, as percentages of the shipped layout.
- L39 `MIN_INTENSITY: float = 0.0`
- L40 `MAX_INTENSITY: float = 1.0`
- L42 `DEFAULT_COLORBLIND_MODE: String = COLORBLIND_OFF`
- L43 `DEFAULT_INTENSITY: float = 1.0`
- L44 `DEFAULT_SCALE: int = 100`
- L45 `DEFAULT_REDUCED_MOTION: bool = false`
- L46 `DEFAULT_REDUCE_FLASHES: bool = false`
- L47 `DEFAULT_HIGH_CONTRAST_TEXT: bool = false`

State:
- L52 `storage_path: String = DEFAULT_PATH` — Where the record is saved. Injectable so tooling never overwrites a real answer.
- L54 `colorblind_mode: String = DEFAULT_COLORBLIND_MODE` — "off", "protanopia", "deuteranopia" or "tritanopia".
- L57 `colorblind_intensity: float = DEFAULT_INTENSITY` — How strongly the correction is mixed in. 0.0 leaves the frame untouched, 1.0 is the full daltonisation, so a partial deficiency can dial the amount down.
- L59 `ui_scale_percent: int = DEFAULT_SCALE` — UI text and control scale, as a percentage of the shipped layout.
- L61 `reduced_motion: bool = DEFAULT_REDUCED_MOTION` — Skips the card-deal and merge glides for players who find the motion uncomfortable.
- L63 `reduce_flashes: bool = DEFAULT_REDUCE_FLASHES` — Suppresses the bright hit and auto-select flashes for photosensitive players.
- L65 `high_contrast_text: bool = DEFAULT_HIGH_CONTRAST_TEXT` — Draws the battle log in a high-contrast colour for low-vision players.

Public API:
- L78-81 `copy() -> AccessibilitySettings` — A detached copy, so a preview can be edited and thrown away without touching the record the scene is holding.
- L85-91 `restore_defaults() -> void` — Puts every option back where it shipped.
- L95-103 `to_dict() -> Dictionary` — A plain snapshot for the Cancel rollback and for the JSON file.
- L107-117 `apply_dict(snapshot: Dictionary) -> void` — Restores a snapshot. A missing or malformed key keeps the current value.
- L121-122 `colorblind_enabled() -> bool` — True when a correction should be drawn at all.
- L127-136 `shader_mode() -> int` — The index the overlay's shader reads: 0 off, 1 protanopia, 2 deuteranopia, 3 tritanopia.
- L140-145 `colorblind_title() -> String` — The colour-blind label the stepper shows.
- L149-150 `scale_title() -> String` — The UI-scale label the stepper shows.
- L154-155 `scale_factor() -> float` — The scale multiplier the window applies, e.g. 1.15 for 115%.
- L160-164 `cycle_colorblind(direction: int) -> void` — The colour-blind stepper's left/right move. Wraps, so the player can never walk off the end of the list.
- L168-172 `cycle_scale(direction: int) -> void` — The UI-scale stepper's left/right move.
- L176-181 `load_from_path(path: String = "") -> void` — Loads the record from disk. A missing or corrupt file leaves the defaults in place.
- L185-187 `save_to_path(path: String = "") -> bool` — Saves the record. Returns false when the file cannot be written.

Private:
- L69-71 `_init`
- L192-197 `_read_mode`
- L200-204 `_read_scale`
- L207-211 `_read_bool`
- L214-221 `_read_int`
- L224-231 `_read_float`

Uses: SettingsStorage
Used by: Core/Accessibility/AccessibilityProfile.gd, GDTest/AccessibilitySettingsTest.gd, GDTest/ColorblindOverlayTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/TooltipDisciplineTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/HUD/AccessibilityTabView.gd, Scenes/HUD/SettingsPopup.gd
Loads: —

