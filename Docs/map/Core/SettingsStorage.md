<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/SettingsStorage.gd` — `class_name SettingsStorage` extends `RefCounted`

`24` lines · [back to the map](../../CODEBASE_MAP.md)

> File IO shared by schema-versioned settings records.

Sections: Public Methods

Public API:
- L7-10 `static read_json(target: String) -> Variant` — Reads and parses a JSON file; returns null when missing, unreadable or corrupt.
- L14-22 `static write_schema_json(target: String, data: Dictionary, schema_version: int) -> bool` — Writes `data` with `schema_version` to a JSON file; returns false when it cannot open.

Uses: —
Used by: Core/Accessibility/AccessibilitySettings.gd, Core/Audio/AudioSettings.gd, Core/Gameplay/GameplaySettings.gd, Core/Graphics/GraphicsSettings.gd, Core/Input/ControllerSettings.gd, Core/Input/HotkeySettings.gd, Core/Localization/LanguageSettings.gd, GDTest/SettingsStorageTest.gd
Loads: —

