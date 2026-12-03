class_name EventBusContractTest
extends GdUnitTestSuite
## Locks the global bus to signals something actually reads: every `EventBus` signal needs a
## shipped listener and a shipped emitter, and the bus may not re-declare a signal a model
## already raises on itself.
##
## This is the audit that catches the failure the compiler cannot: `unused_signal` is off at
## project level (an `EventBus` signal is emitted from other files by design), so a pair like
## the old `moxie_changed` / `unit_statuses_changed` duplicates sat on the bus with zero
## listeners while `Unit` raised its own - nothing in the gate set noticed.

## The bus itself, read as a script so its declared signals can be enumerated.
const EVENT_BUS_PATH: String = "res://Managers/EventBus.gd"
## The model whose own signals the bus must never shadow.
const UNIT_PATH: String = "res://Core/Unit.gd"
## Directories whose scripts never ship, so a `connect(` there cannot serve a player.
const NON_SHIPPED_DIRS: PackedStringArray = [
	"res://GDTest", "res://Tools", "res://addons", "res://reports", "res://Trash",
	"res://bin", "res://.godot",
]


#region Helpers
func _shipped_sources() -> Dictionary:
	var texts: Dictionary = {}
	_collect_scripts("res://", texts)
	return texts


func _collect_scripts(dir_path: String, texts: Dictionary) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		if file_name.ends_with(".gd"):
			var path: String = dir_path.path_join(file_name)
			texts[path] = FileAccess.get_file_as_string(path)
	for sub_name: String in dir.get_directories():
		var child: String = dir_path.path_join(sub_name)
		if NON_SHIPPED_DIRS.has(child):
			continue
		_collect_scripts(child, texts)


func _signal_names(path: String) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	var script: Script = load(path) as Script
	if script == null:
		return names
	var listed: Array = script.get_script_signal_list()
	for entry: Variant in listed:
		if not (entry is Dictionary):
			continue
		var info: Dictionary = entry
		var raw: Variant = info.get("name", "")
		if raw is String:
			var signal_name: String = raw
			names.append(signal_name)
	return names


# A reference is the autoload spelled out (`EventBus.<signal>.connect(`), which is the shape
# every caller in the repository uses - a bus signal nobody reaches for is the defect.
func _has_reference(needle: String, texts: Dictionary) -> bool:
	for path: String in texts:
		var text: Variant = texts[path]
		if text is String:
			var source: String = text
			if source.contains(needle):
				return true
	return false
#endregion


#region The contract
func test_every_bus_signal_has_a_shipped_listener() -> void:
	var names: PackedStringArray = _signal_names(EVENT_BUS_PATH)
	var texts: Dictionary = _shipped_sources()

	# A walk that found nothing would make the audit vacuous, so it is asserted first.
	assert_int(names.size()).is_greater(5)
	assert_int(texts.size()).is_greater(20)

	var orphans: PackedStringArray = PackedStringArray()
	for signal_name: String in names:
		if not _has_reference("EventBus.%s.connect(" % signal_name, texts):
			orphans.append("%s: no shipped listener" % signal_name)
	assert_str("\n".join(orphans)).is_equal("")


func test_every_bus_signal_has_a_shipped_emitter() -> void:
	var names: PackedStringArray = _signal_names(EVENT_BUS_PATH)
	var texts: Dictionary = _shipped_sources()

	var silent: PackedStringArray = PackedStringArray()
	for signal_name: String in names:
		if not _has_reference("EventBus.%s.emit(" % signal_name, texts):
			silent.append("%s: never emitted by a shipped script" % signal_name)
	assert_str("\n".join(silent)).is_equal("")


func test_the_bus_does_not_duplicate_a_model_signal() -> void:
	var bus_names: PackedStringArray = _signal_names(EVENT_BUS_PATH)
	var duplicated: PackedStringArray = PackedStringArray()
	for signal_name: String in _signal_names(UNIT_PATH):
		if bus_names.has(signal_name):
			duplicated.append("%s: raised by Unit, so a bus copy is a second source" % signal_name)
	assert_str("\n".join(duplicated)).is_equal("")
#endregion
