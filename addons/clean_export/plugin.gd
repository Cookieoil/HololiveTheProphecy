@tool
extends EditorPlugin
## Registers the export sanitizer plugin for every export preset.

#region Constants
const EXPORT_PLUGIN_PATH: String = "res://addons/clean_export/export_plugin.gd"
#endregion

#region Private Variables
var _export_plugin: EditorExportPlugin = null
#endregion

#region Lifecycle Methods
func _enter_tree() -> void:
	var script: GDScript = load(EXPORT_PLUGIN_PATH) as GDScript
	if script == null:
		push_error("[clean_export] cannot load " + EXPORT_PLUGIN_PATH)
		return
	_export_plugin = script.new() as EditorExportPlugin
	if _export_plugin != null:
		add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null
#endregion
