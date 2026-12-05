class_name RunSaveCheckpointTest
extends GdUnitTestSuite
## Locks the seam between one run and the file it is kept in (`Core/Save/RunCheckpoint.gd`), plus
## the two moments the turn machine owns: the checkpoint it takes for a change the turn loop never
## saw (a bag edit, written straight through `GameState` by the inventory window), and the one it
## drops when the battle ends - a run left behind by a finished fight would be offered as if it
## could still be played.
##
## The store and the serializer have their own suites. What is checked here is that `GameManager`
## writes through the seam at all: an unset `checkpoints` field is what keeps every headless run
## off the filesystem, so the wiring is the part that can silently stop checkpointing.

#region Constants
const TEMP_ROOT: String = "user://run_save_checkpoint_test"
const SAVE_NAME: String = "run_save.json"
## The shipped bag cell and rotation an item is moved to, so the round trip has a turned piece.
const MOVED_ORIGIN: Vector2i = Vector2i(3, 4)
const MOVED_ROTATION: int = 1
#endregion

#region Private Variables
var _dir: String = ""
var _path: String = ""
#endregion


## Records that the battle ended, and nothing else: `_finish_battle` needs a board to report to
## and this suite has no scene to draw one. `on_prompt` is the work a player does while the board
## is waiting for their answer - which is the only window a bag edit may checkpoint in.
class QuietUI extends GameUI:
	var results: Array[bool] = []
	var on_prompt: Callable = Callable()

	func show_message(_msg: String) -> void:
		pass

	func show_enemy_intents(_intents: Array[EnemyIntent]) -> void:
		pass

	func show_game_state(_state: GameState) -> void:
		pass

	func show_hand_and_resources(_state: GameState) -> void:
		pass

	func get_player_action(_state: GameState) -> Dictionary:
		if on_prompt.is_valid():
			on_prompt.call()
		return {"type": "end_turn"}

	func show_battle_result(victory: bool) -> void:
		results.append(victory)


#region Harness
func before_test() -> void:
	_dir = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	_path = _dir.path_join(SAVE_NAME)


func after_test() -> void:
	RunSaveStore.set_storage_override("")
	_remove_tree(TEMP_ROOT)


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(global)


func _db() -> GameDatabase:
	return DataLoader.db()


func _config() -> Dictionary:
	var config: Dictionary = _db().config.duplicate()
	config["flag_definitions"] = _db().flags
	config["flag_overrides"] = {RunRng.FLAG: true}
	return config


# A run with a squad, a bag and a deck - the parts a snapshot and `_finish_battle` both read.
func _state() -> GameState:
	var state: GameState = GameState.new()
	state.set_run_seed(424242)
	state.apply_config(_config())
	state.wave_definitions = _db().waves
	var allies: Array[UnitData] = []
	var configured: Array = _db().config.get("allies", [])
	for unit_id: String in configured:
		var ally: UnitData = _db().get_unit(unit_id)
		if ally != null:
			allies.append(ally)
	state.initialize_allies(allies)
	state.build_deck()
	state.draw_cards_to_limit()
	return state


func _manager() -> GameManager:
	var manager: GameManager = GameManager.new()
	add_child(manager)
	manager.state = _state()
	var board: QuietUI = QuietUI.new()
	add_child(board)
	manager.ui = board
	manager.game_running = true
	manager.checkpoints = RunCheckpoint.new(RunSaveStore.new(_path), _db().balance_hash)
	return manager


func _stored() -> Dictionary:
	return RunSaveStore.new(_path).load_snapshot()
#endregion


#region The seam
func test_a_captured_run_is_what_the_next_launch_loads() -> void:
	var manager: GameManager = _manager()

	assert_bool(manager.checkpoints.capture(manager.state, [], false)).is_true()

	var loaded: Dictionary = manager.checkpoints.load_snapshot()
	assert_bool(loaded.is_empty()).is_false()
	assert_bool(loaded.has(RunSaveSerializer.KEY_RUN)).is_true()
	assert_str(str(loaded.get(RunSaveSerializer.KEY_BALANCE_HASH, ""))).is_equal(_db().balance_hash)


func test_clearing_the_seam_drops_every_copy() -> void:
	var manager: GameManager = _manager()
	manager.checkpoints.capture(manager.state, [], false)
	manager.checkpoints.capture(manager.state, [], false)

	manager.checkpoints.clear()

	assert_bool(manager.checkpoints.has_save()).is_false()
	assert_bool(FileAccess.file_exists(_path)).is_false()


func test_a_manager_with_no_seam_writes_nothing() -> void:
	var manager: GameManager = _manager()
	manager.checkpoints = null
	var board: QuietUI = manager.ui
	board.on_prompt = func() -> void: manager.checkpoint_now()

	await manager._player_action_phase()

	assert_bool(FileAccess.file_exists(_path)).is_false()


#region A bag edit
func test_a_bag_move_reaches_the_checkpoint() -> void:
	var manager: GameManager = _manager()
	var instance: PlacedItem = manager.state.grant_item("banner")
	assert_object(instance).is_not_null()
	assert_bool(instance.origin == MOVED_ORIGIN).is_false()
	# The edit lands *inside* the player's window, after the checkpoint the phase took on entry,
	# so what the file holds afterwards is the edit and not the position play started from.
	var board: QuietUI = manager.ui
	board.on_prompt = func() -> void:
		manager.state.move_inventory_item(instance.instance_id, MOVED_ORIGIN, MOVED_ROTATION)
		manager.checkpoint_now()

	await manager._player_action_phase()

	var inventory: Dictionary = _stored().get(RunSaveSerializer.KEY_INVENTORY, {})
	var placed: Array = inventory.get("placed", [])
	var found: bool = false
	for raw: Variant in placed:
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		if TelemetrySchema.to_int(entry.get("instance_id", -1)) != instance.instance_id:
			continue
		found = true
		var origin: Array = entry.get("origin", [])
		assert_int(TelemetrySchema.to_int(origin[0])).is_equal(MOVED_ORIGIN.x)
		assert_int(TelemetrySchema.to_int(origin[1])).is_equal(MOVED_ORIGIN.y)
		assert_int(TelemetrySchema.to_int(entry.get("rotation", 0))).is_equal(MOVED_ROTATION)
	assert_bool(found).is_true()


func test_a_bag_edit_outside_the_players_turn_writes_nothing() -> void:
	var manager: GameManager = _manager()

	manager.checkpoint_now()

	assert_bool(FileAccess.file_exists(_path)).is_false()
#endregion


#region The end of a battle
func test_finishing_a_battle_drops_the_stored_run() -> void:
	var manager: GameManager = _manager()
	assert_bool(manager.checkpoints.capture(manager.state, [], false)).is_true()
	assert_bool(FileAccess.file_exists(_path)).is_true()

	await manager._finish_battle(true, "test")

	assert_bool(FileAccess.file_exists(_path)).is_false()
	assert_bool(manager.checkpoints.has_save()).is_false()
#endregion

#endregion
