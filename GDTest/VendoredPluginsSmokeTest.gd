class_name VendoredPluginsSmokeTest
extends GdUnitTestSuite
## Smoke tests for the two vendored editor plugins (Controller Icons v3.1.8 and Dialogue
## Manager v4.2.0). Both live under `addons/`, which the compile, lint and index gates
## skip, so nothing else would notice a broken install: a bad archive, a dropped `.import`
## sidecar or an unresolved `class_name` would only surface when a player met the feature.
##
## Each test drives the *live* autoload, which is the state the game ships in: Controller
## Icons' settings resource still deserialises into the renamed `ControllerIconSettings`
## class (`addons/controller_icons/VENDORED.md`) and resolves a joypad path to a real
## imported texture; the game's own `Core/Input/ControllerSettings.gd` keeps its global
## class name, which is what made the rename necessary; Dialogue Manager compiles an
## inline script and walks a line out of it.
##
## The addons' classes are reached by script path, never by `class_name`: an editor whose
## class index predates the install reports them as unknown types, so a suite that named
## them could not be judged in a checkout that was never opened.

const ICONS_AUTOLOAD: String = "/root/ControllerIcons"
const DIALOGUE_AUTOLOAD: String = "/root/DialogueManager"
const ICONS_SETTINGS: String = "res://addons/controller_icons/settings.tres"
const ICONS_SETTINGS_CLASS: String = "res://addons/controller_icons/ControllerIconSettings.gd"
const GAME_SETTINGS_CLASS: String = "res://Core/Input/ControllerSettings.gd"
## `parse_path`'s second argument is `ControllerIcons.InputType.CONTROLLER`. The enum is
## declared on the autoload's own script, which has no `class_name`, so the value is spelled
## here rather than reached through a type that does not exist.
const INPUT_TYPE_CONTROLLER: int = 1
## The Xbox 360 member of the `Devices` enum the vendored settings class declares, which is
## the value `settings.tres` pins `joypad_fallback` to.
const JOYPAD_FALLBACK_XBOX360: int = 9
const DIALOGUE_SCRIPT: String = "~ start\nBot: Hello\n=> END\n"

## A throwaway controller-settings file, so instantiating the game's own model never reads
## or writes the developer's real bindings.
const SCRATCH_SETTINGS: String = "user://vendored_plugins_smoke_controller.json"


func _autoload(path: String) -> Node:
	var node: Node = get_tree().root.get_node_or_null(path)
	return node


# Neither addon declares a `class_name` on its autoload script, so a direct call on the
# singleton would be an unsafe method access under this repo's warnings-as-errors rule.
# Routing through a Callable keeps the smoke test honest instead of silencing the warning;
# passing the arguments as an Array keeps every call site typed.
func _call(target: Object, method: String, arguments: Array = []) -> Variant:
	return Callable(target, method).callv(arguments)


func test_both_autoloads_are_live() -> void:
	assert_object(_autoload(ICONS_AUTOLOAD)).is_not_null()
	assert_object(_autoload(DIALOGUE_AUTOLOAD)).is_not_null()


func test_the_vendored_settings_resource_loads_as_the_renamed_class() -> void:
	var addon_class: GDScript = load(ICONS_SETTINGS_CLASS) as GDScript
	assert_object(addon_class).is_not_null()
	assert_str(addon_class.get_global_name()).is_equal("ControllerIconSettings")
	var settings: Resource = load(ICONS_SETTINGS)
	assert_object(settings).is_not_null()
	assert_bool(settings.get_script() == addon_class).is_true()
	assert_bool(settings.get("joypad_fallback") == JOYPAD_FALLBACK_XBOX360).is_true()


## The collision the local patch resolves: both global class names exist, and each still
## points at its own file. This is what fails first if a future upgrade restores the
## upstream class name.
func test_the_games_own_controller_settings_keeps_its_global_name() -> void:
	var game_settings: ControllerSettings = ControllerSettings.new(SCRATCH_SETTINGS)
	assert_object(game_settings).is_not_null()
	var game_class: GDScript = load(GAME_SETTINGS_CLASS) as GDScript
	var addon_class: GDScript = load(ICONS_SETTINGS_CLASS) as GDScript
	assert_str(game_class.get_global_name()).is_equal("ControllerSettings")
	assert_str(addon_class.get_global_name()).is_equal("ControllerIconSettings")
	assert_bool(ControllerSettings.DEFAULT_BINDINGS.has(ControllerSettings.ACTION_CONFIRM)).is_true()


## The whole path - device mapping, asset path, imported texture - through the real API.
func test_controller_icons_resolves_a_joypad_path_to_an_icon() -> void:
	var icons: Node = _autoload(ICONS_AUTOLOAD)
	assert_object(icons).is_not_null()
	# The autoload settles its input type one frame after `_ready`.
	await get_tree().process_frame
	var icon: Variant = _call(icons, "parse_path", ["joypad/a", INPUT_TYPE_CONTROLLER])
	assert_bool(icon is Texture2D).is_true()


func test_dialogue_manager_compiles_a_script_and_returns_a_line() -> void:
	var manager: Node = _autoload(DIALOGUE_AUTOLOAD)
	assert_object(manager).is_not_null()
	var resource: Resource = _call(manager, "create_resource_from_text", [DIALOGUE_SCRIPT])
	assert_object(resource).is_not_null()
	# The first cue is a cue name or a stringified line number, and the ids are generated per
	# compile, so only its presence is stable here.
	assert_bool(str(_call(resource, "get", ["first_cue"])).is_empty()).is_false()
	var line: Object = await _call(manager, "get_next_dialogue_line", [resource, "start"])
	assert_object(line).is_not_null()
	assert_str(str(_call(line, "get", ["character"]))).is_equal("Bot")
	assert_str(str(_call(line, "get", ["text"]))).is_equal("Hello")
