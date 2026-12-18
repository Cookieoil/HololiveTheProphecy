@tool
extends RefCounted

## A filter configuration for searching tasks.


var text: String
## Whether to search in descriptions.
var advanced: bool
## Whether only the sprint's commitments are shown.
var sprint_only: bool


func _init(p_text: String = "", p_advanced: bool = false, p_sprint_only: bool = false) -> void:
	text = p_text
	advanced = p_advanced
	sprint_only = p_sprint_only
