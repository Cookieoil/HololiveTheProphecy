class_name BattleSceneSoakTest
extends GdUnitTestSuite
## Mounts and frees the shipped battle scene repeatedly and proves teardown leaks no nodes
## or static memory. The pull request gate runs the default cycles; the nightly workflow
## raises `HOLO_SOAK_CYCLES` for a longer soak.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const DEFAULT_CYCLES: int = 3
const MAX_CYCLES: int = 40
const CYCLES_ENV: String = "HOLO_SOAK_CYCLES"
const MAX_WAIT_FRAMES: int = 900
const CONSENT_WAIT_FRAMES: int = 24
const SETTLE_FRAMES: int = 4
const TEARDOWN_FRAMES: int = 2
const MAX_ORPHAN_GROWTH: float = 0.0
const MAX_NODE_GROWTH: float = 0.0
const MAX_MEMORY_GROWTH_MB: float = 32.0
const METRIC_KEYS: PackedStringArray = ["orphan_nodes", "node_count", "static_memory_mb"]
const TIME_SCALE: float = 8.0
const CONSENT_PATH: String = "user://_soak_consent.json"
const AUDIO_PATH: String = "user://_soak_audio.json"
const HOTKEY_PATH: String = "user://_soak_hotkeys.json"
const DISPLAY_DIR: String = "user://_soak_display"
const SAVE_PATH: String = "user://_soak_run_save.json"

#region Lifecycle Methods
func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))
	RunSaveStore.set_storage_override(SAVE_PATH)


func after_test() -> void:
	Engine.time_scale = 1.0
	RunSaveStore.set_storage_override("")
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	for path: String in [CONSENT_PATH, AUDIO_PATH, HOTKEY_PATH, SAVE_PATH, SAVE_PATH + ".tmp", SAVE_PATH + ".bak"]:
		_remove_file(path)
	_remove_tree(DISPLAY_DIR)
#endregion


#region Tests
func test_repeated_mount_and_free_leaves_no_orphan_nodes_or_memory_growth() -> void:
	var problems: Array[String] = []
	var cycles: int = _soak_cycles(problems)
	var baseline: Dictionary[String, float] = {}
	for index: int in range(cycles):
		var reached: bool = await _mount_play_and_free()
		if not reached:
			problems.append("cycle %d: the board never reached the player action" % index)
		var metrics: Dictionary[String, float] = PlaytestMetrics.sample()
		if index == 0:
			baseline = metrics
			continue
		_collect_problems(index, baseline, metrics, problems)
	assert_array(problems).is_empty()
#endregion


#region Private Methods
func _soak_cycles(problems: Array[String]) -> int:
	var raw: String = OS.get_environment(CYCLES_ENV).strip_edges()
	if raw.is_empty():
		return DEFAULT_CYCLES
	if not raw.is_valid_int():
		problems.append("%s=%s is not an integer" % [CYCLES_ENV, raw])
		return DEFAULT_CYCLES
	var value: int = raw.to_int()
	if value < 2 or value > MAX_CYCLES:
		problems.append("%s=%d is outside 2..%d" % [CYCLES_ENV, value, MAX_CYCLES])
		return DEFAULT_CYCLES
	return value


func _collect_problems(
	index: int,
	baseline: Dictionary[String, float],
	metrics: Dictionary[String, float],
	problems: Array[String]
) -> void:
	var missing: bool = false
	for key: String in METRIC_KEYS:
		if not baseline.has(key) or not metrics.has(key):
			problems.append("cycle %d: metric `%s` missing from PlaytestMetrics.sample()" % [index, key])
			missing = true
	if missing:
		return
	var orphan_growth: float = metrics.get("orphan_nodes", 0.0) - baseline.get("orphan_nodes", 0.0)
	var node_growth: float = metrics.get("node_count", 0.0) - baseline.get("node_count", 0.0)
	var memory_growth: float = metrics.get("static_memory_mb", 0.0) - baseline.get("static_memory_mb", 0.0)
	if orphan_growth > MAX_ORPHAN_GROWTH:
		problems.append("cycle %d: orphan_nodes +%d" % [index, int(orphan_growth)])
	if node_growth > MAX_NODE_GROWTH:
		problems.append("cycle %d: node_count +%d" % [index, int(node_growth)])
	if memory_growth > MAX_MEMORY_GROWTH_MB:
		problems.append("cycle %d: static_memory_mb +%.1f" % [index, memory_growth])
	for key: String in PlaytestMetrics.breaches(metrics):
		problems.append("cycle %d: %s over budget" % [index, key])


func _mount_play_and_free() -> bool:
	TelemetryConsent.reset_launch_flag()
	RunSaveStore.clear_path(SAVE_PATH)
	_remove_file(SAVE_PATH + ".tmp")
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	scene.language_settings_path_override = DISPLAY_DIR.path_join("language.json")
	add_child(scene)
	await _dismiss_consent(scene)
	var reached: bool = await _wait_for_player_action(scene)
	await _frames(SETTLE_FRAMES)
	scene.queue_free()
	await _frames(TEARDOWN_FRAMES)
	return reached


func _dismiss_consent(scene: BattleScene) -> void:
	if scene.consent_popup == null:
		return
	for _i: int in range(CONSENT_WAIT_FRAMES):
		if scene.consent_popup.is_open():
			break
		await get_tree().process_frame
	if not scene.consent_popup.is_open():
		return
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(scene)
	var report: Dictionary = driver.click_control(scene.consent_popup.decline_button)
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()
	await _frames(2)


func _wait_for_player_action(scene: BattleScene) -> bool:
	for _i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return true
		await get_tree().process_frame
	return false


func _frames(count: int) -> void:
	for _i: int in range(count):
		await get_tree().process_frame


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _remove_tree(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child: String = path.path_join(entry)
			if dir.current_is_dir():
				_remove_tree(child)
			else:
				dir.remove(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
#endregion
