class_name RunSaveBinding
extends RefCounted
## Offers a stored run at launch, and keeps the run checkpoint up to date while it is played.
##
## Split out of `Scenes/BattleScene/BattleScene.gd` for the same reason the inventory and pile
## viewer bindings are: the scene stays the seam every subsystem hangs from, and this half needs
## the scene only for its canvas. What it owns is the *decision* - is there a run to offer, does
## the player want it - while `Core/Save/RunCheckpoint.gd` owns the file and the turn machine owns
## when a checkpoint is taken.
##
## `begin_run()` is the launch seam: it either resumes the stored run or starts a fresh one, and
## the battle never begins until the player has answered, so "New Run" discards the stored run
## rather than writing over it half a turn later.
##
## The flag is resolved once, at launch, from the registry plus any tester override: the offer
## happens before the run seed exists, so it cannot be bucketed per run. A canary on this flag is
## therefore all-or-nothing for a build, which is why it ships at 100%.

#region Constants
## Staged flag this whole path is bounded by (Data/json/features.json).
const FLAG_NAME: String = "run_save_resume"
## The bucket the launch-time gate resolves on. Constant on purpose - see the class doc.
const LAUNCH_BUCKET: String = "launch"
## Above the HUD, the tester palette and the options window; below the result cutscene (30) and
## the consent gate (35), neither of which can be open while this offer is.
const LAYER: int = UiLayers.RESUME_OFFER
const PROMPT_NAME: String = "ResumeRunPrompt"
## Where the offer lives under the scene root, so an input route can ask whether it is up
## without holding a reference to a binding that may already be gone.
const OFFER_PATH: String = "RunSaveLayer/ResumeRunPrompt"
## The balance note's locale key and its English source (`Data/Localization/ui_strings.json`).
const BALANCE_WARNING_KEY: String = "ui.resume_run.balance_moved"
const BALANCE_WARNING: String = \
	"These numbers have changed since this run was saved, so it carries on against the current balance."
#endregion

#region Public Variables
## The offer, exposed so tooling can click it with real input.
var prompt: ResumeRunPrompt
var layer: CanvasLayer
## The checkpoint the run writes through. Null until the flag has been resolved as on.
var checkpoint: RunCheckpoint = null
#endregion

#region Private Variables
var _root: Node
var _db: GameDatabase = null
var _config: Dictionary = {}
#endregion

#region Public Methods
## The launch seam: resume the stored run when there is one and the player wants it, otherwise
## start a fresh one. Awaited by the scene, so the battle always begins after the player answered.
## @param root      the scene the offer is mounted on, which is also the GameUI to play through
## @param manager   the turn machine that will own the run
## @param db        the data this build loaded
## @param ally_data the squad a fresh run starts with
## @param config    the dictionary setup_game() applies, including any tester overrides
## @return true when the stored run was resumed rather than a fresh one started
func begin_run(
	root: Node,
	manager: GameManager,
	db: GameDatabase,
	ally_data: Array[UnitData],
	config: Dictionary
) -> bool:
	_root = root
	_db = db
	_config = config
	var board: GameUI = null
	if root is GameUI:
		var found: GameUI = root
		board = found
	if manager == null or board == null:
		return false
	if not _enabled():
		await manager.setup_game(ally_data, db.waves, board, config)
		return false
	checkpoint = RunCheckpoint.new(RunSaveStore.new(), db.balance_hash)
	manager.checkpoints = checkpoint
	var stored: Dictionary = checkpoint.load_snapshot() if checkpoint.has_save() else {}
	if stored.is_empty() or not await _offer(stored):
		await manager.setup_game(ally_data, db.waves, board, config)
		return false
	if not await manager.resume_game(stored, db, board, config):
		await manager.setup_game(ally_data, db.waves, board, config)
		return false
	return true


## True while the launch-time offer is on screen. Static and resolved off the scene root, so
## every input route can hold the board still while the player has not answered yet.
static func offer_is_open(root: Node) -> bool:
	if root == null or not is_instance_valid(root):
		return false
	return root.get_node_or_null(OFFER_PATH) != null
#endregion

#region Private Methods
func _enabled() -> bool:
	if RunSaveStore.default_path().is_empty():
		return false
	var resolved: Dictionary = FeatureFlags.resolve(FLAG_NAME, _definitions(), _overrides(), LAUNCH_BUCKET)
	var enabled: Variant = resolved.get("enabled", false)
	if not (enabled is bool):
		return false
	var answer: bool = enabled
	return answer


func _definitions() -> Dictionary:
	var declared: Dictionary = _config_value("flag_definitions")
	if not declared.is_empty():
		return declared
	if _db != null:
		return _db.flags
	return {}


func _overrides() -> Dictionary:
	return _config_value("flag_overrides")


func _config_value(key: String) -> Dictionary:
	var raw: Variant = _config.get(key, {})
	if raw is Dictionary:
		var found: Dictionary = raw
		return found
	return {}


func _offer(stored: Dictionary) -> bool:
	layer = CanvasLayer.new()
	layer.name = "RunSaveLayer"
	layer.layer = LAYER
	_root.add_child(layer)
	prompt = ResumeRunPrompt.new()
	prompt.name = PROMPT_NAME
	layer.add_child(prompt)
	var warning: String = ""
	if _balance_moved(stored):
		warning = TranslationLoader.translate_key(BALANCE_WARNING_KEY, BALANCE_WARNING)
	prompt.open(RunSaveSerializer.describe(stored), warning)
	await prompt.decided
	var resume: bool = prompt.chose_resume
	layer.queue_free()
	layer = null
	prompt = null
	if resume:
		return true
	checkpoint.clear()
	return false


func _balance_moved(stored: Dictionary) -> bool:
	if _db == null:
		return false
	return RunSaveSerializer.is_stale(stored, _db.balance_hash)
#endregion
