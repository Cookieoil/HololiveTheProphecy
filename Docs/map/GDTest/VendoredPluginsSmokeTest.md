<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/VendoredPluginsSmokeTest.gd` — `class_name VendoredPluginsSmokeTest` extends `GdUnitTestSuite`

`101` lines · [back to the map](../../CODEBASE_MAP.md)

> Smoke tests for the two vendored editor plugins (Controller Icons v3.1.8 and Dialogue Manager v4.2.0). Both live under `addons/`, which the compile, lint and in…

Constants:
- L19 `ICONS_AUTOLOAD: String = "/root/ControllerIcons"`
- L20 `DIALOGUE_AUTOLOAD: String = "/root/DialogueManager"`
- L21 `ICONS_SETTINGS: String`
- L22 `ICONS_SETTINGS_CLASS: String`
- L23 `GAME_SETTINGS_CLASS: String = "res://Core/Input/ControllerSettings.gd"`
- L27 `INPUT_TYPE_CONTROLLER: int = 1` — `parse_path`'s second argument is `ControllerIcons.InputType.CONTROLLER`. The enum is declared on the autoload's own script, which has no `class_name`, so the v…
- L30 `JOYPAD_FALLBACK_XBOX360: int = 9` — The Xbox 360 member of the `Devices` enum the vendored settings class declares, which is the value `settings.tres` pins `joypad_fallback` to.
- L31 `DIALOGUE_SCRIPT: String = "~ start\nBot: Hello\n=> END\n"`
- L35 `SCRATCH_SETTINGS: String` — A throwaway controller-settings file, so instantiating the game's own model never reads or writes the developer's real bindings.

Public API:
- L51-53 `test_both_autoloads_are_live() -> void`
- L56-63 `test_the_vendored_settings_resource_loads_as_the_renamed_class() -> void`
- L69-76 `test_the_games_own_controller_settings_keeps_its_global_name() -> void` — The collision the local patch resolves: both global class names exist, and each still points at its own file. This is what fails first if a future upgrade resto…
- L80-86 `test_controller_icons_resolves_a_joypad_path_to_an_icon() -> void` — The whole path - device mapping, asset path, imported texture - through the real API.
- L89-100 `test_dialogue_manager_compiles_a_script_and_returns_a_line() -> void`

Private:
- L38-40 `_autoload`
- L47-48 `_call`

Uses: ControllerSettings
Used by: —
Loads: res://Core/Input/ControllerSettings.gd

