class_name RunCheckpoint
extends RefCounted
## Binds one run to the checkpoint file it is kept in: it captures the run the player is in the
## middle of and hands back the snapshot the next launch offers.
##
## It is the one place the store (Core/Save/RunSaveStore.gd, which owns the file) and the
## serializer (Core/Save/RunSaveSerializer.gd, which owns the shape) meet, so the turn machine
## only ever has to say "capture" or "clear" and knows nothing about either.
##
## Null in a headless test and in any scene that never attached one, which is what keeps the
## unit suites off the filesystem: a `GameManager` with no checkpoint writes nothing.

#region Constants
## Staged flag this whole path is bounded by (Data/json/features.json).
const FLAG: String = "run_save_resume"
#endregion

#region Public Variables
var store: RunSaveStore
## The data fingerprint the snapshot was written under, so a launch can say the numbers moved.
var balance_hash: String = ""
## The last thing that went wrong, for the offer surface to log.
var last_error: String = ""
#endregion

#region Lifecycle Methods
func _init(p_store: RunSaveStore = null, p_balance_hash: String = "") -> void:
	store = p_store if p_store != null else RunSaveStore.new()
	balance_hash = p_balance_hash
#endregion

#region Public Methods
## True when a snapshot is waiting on disk.
func has_save() -> bool:
	return store != null and store.has_save()


## Writes the run as it stands. Every caller is a point the player could quit or crash from, so
## the snapshot never sits more than one decision behind them.
func capture(state: GameState, intents: Array[EnemyIntent], debug_tainted: bool = false) -> bool:
	if state == null or store == null:
		return false
	var payload: Dictionary = RunSaveSerializer.serialize(state, intents, balance_hash, debug_tainted)
	if not store.save_snapshot(payload):
		last_error = store.last_error
		return false
	last_error = ""
	return true


## The stored snapshot, or an empty dictionary when there is none or the file is unreadable.
func load_snapshot() -> Dictionary:
	if store == null:
		return {}
	var payload: Dictionary = store.load_snapshot()
	if payload.is_empty():
		last_error = store.last_error
	return payload


## Drops the stored run: the battle ended, or the player asked for a fresh one.
func clear() -> void:
	if store != null:
		store.clear_save()
#endregion
