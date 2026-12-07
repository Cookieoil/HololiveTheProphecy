extends Node
## Replays a run seed headlessly, or sweeps a range of seeds, and prints what happened.
##
## A seed is only worth recording if it can be re-run, so a seed from a telemetry or bug
## report is played back here through Tools/BattleSimulator.gd, the same harness the
## determinism test uses, and its per-turn trace compared with the report.
##
## Usage (`--seeds N` sweeps from `--seed`, default 20260101):
##   res://Tools/simulate_runs.tscn -- --seed 20260101
##   res://Tools/simulate_runs.tscn -- --seeds 50 --max-turns 40
##   res://Tools/simulate_runs.tscn -- --seeds 50 --min-win-rate 0.1 --max-win-rate 0.9
##   res://Tools/simulate_runs.tscn -- --seed 7 --flag my_experiment
##
## `--max-turns` fails a seed that runs longer than N turns (a soft-lock guard); the
## `--min-win-rate`/`--max-win-rate` band fails a sweep whose win rate drifts, but all
## three are enforced only when passed, so the three-seed smoke run stays a crash check.
## `--flag NAME` (repeatable) forces a staged flag on like `BattleScene.flag_overrides`.
##
## Exit code 0 = every run finished with the board's invariants intact, 1 otherwise.
##
## It is a scene on purpose, not a `--script`: a main-loop script compiles its
## dependencies before the autoload singletons exist, and GameManager needs EventBus.


#region Constants
## The seed a run falls back to when the command line gives none.
const DEFAULT_SEED: int = 20260101
## The longest trace printed for a single seed, so one runaway run cannot flood a log.
const TRACE_LIMIT: int = 40
## Frames one run may take before the command gives up, so a battle that cannot end (a
## balance bug) fails instead of hanging the shell.
const WATCHDOG_FRAMES: int = 600
## The flag that forces a staged feature flag on for the run.
const ARG_FLAG: String = "--flag"
#endregion


#region Private Variables
var _failures: PackedStringArray = PackedStringArray()
var _watchdog: int = 0
var _running_seed: int = 0
#endregion


#region Lifecycle Methods
func _ready() -> void:
	var seed_value: int = _arg_int("--seed", DEFAULT_SEED)
	var sweep: int = _arg_int("--seeds", 0)
	if sweep > 0:
		await _sweep(seed_value, sweep)
	else:
		await _replay(seed_value)
	_finish()


func _process(_delta: float) -> void:
	if _watchdog <= 0:
		return
	_watchdog -= 1
	if _watchdog == 0:
		printerr("[simulate] seed %d never ended: giving up" % _running_seed)
		get_tree().quit(1)
#endregion


#region Private Methods
# One seed, printed turn by turn: the shape a bug report needs.
func _replay(seed_value: int) -> void:
	var sim: BattleSimulator = await _run(seed_value)
	if sim == null:
		return
	print("[simulate] seed %d" % seed_value)
	_print_trace(sim)
	_report(seed_value, sim)
	sim.queue_free()


func _sweep(seed_value: int, count: int) -> void:
	var victories: int = 0
	var finished: int = 0
	var total_turns: int = 0
	var longest_turns: int = 0
	var shortest_turns: int = -1
	var total_decisions: int = 0
	var turn_cap: int = _arg_int("--max-turns", 0)
	for offset: int in count:
		var sim: BattleSimulator = await _run(seed_value + offset)
		if sim == null:
			continue
		finished += 1
		if not sim.manager.state.all_allies_dead():
			victories += 1
		var turns: int = sim.manager.state.turn_number
		total_turns += turns
		total_decisions += sim.recorder.decisions.size()
		longest_turns = maxi(longest_turns, turns)
		shortest_turns = turns if shortest_turns < 0 else mini(shortest_turns, turns)
		_report(seed_value + offset, sim)
		_check_turn_cap(seed_value + offset, turns, turn_cap)
		sim.queue_free()
	_print_sweep_summary(seed_value, count, victories, finished, total_turns, shortest_turns, longest_turns, total_decisions)
	_check_win_rate(seed_value, victories, finished)


# A soft-lock guard: a data edit that lets a battle never reach a conclusion blows the
# turn count up long before the watchdog fires, so a sweep can fail on the count itself.
func _check_turn_cap(seed_value: int, turns: int, cap: int) -> void:
	if cap > 0 and turns > cap:
		_fail("seed %d ran %d turn(s), over the soft-lock cap of %d" % [seed_value, turns, cap])


# An optional win-rate band for a data or skill change: a sweep that has stopped being a
# game (nobody ever wins, or everybody does) fails here instead of needing a human eye.
# Both bounds are -1 unless passed, so the three-seed smoke run enforces nothing.
func _check_win_rate(seed_value: int, victories: int, finished: int) -> void:
	if finished <= 0:
		return
	var min_rate: float = _arg_float("--min-win-rate", -1.0)
	var max_rate: float = _arg_float("--max-win-rate", -1.0)
	var rate: float = float(victories) / float(finished)
	if min_rate >= 0.0 and rate < min_rate:
		_fail("%d seed(s) from %d: win rate %.0f%% is below the floor of %.0f%%" % [
			finished, seed_value, rate * 100.0, min_rate * 100.0,
		])
	if max_rate >= 0.0 and rate > max_rate:
		_fail("%d seed(s) from %d: win rate %.0f%% is above the ceiling of %.0f%%" % [
			finished, seed_value, rate * 100.0, max_rate * 100.0,
		])


# The one-line summary a balance sweep is read for: outcomes plus the turn and decision
# averages, so a drifted data edit shows up in the PR log without opening a trace.
func _print_sweep_summary(seed_value: int, count: int, victories: int, finished: int, total_turns: int, shortest_turns: int, longest_turns: int, total_decisions: int) -> void:
	print("[simulate] %d seed(s) from %d: %d victory(ies), %d defeat(s)" % [
		count, seed_value, victories, finished - victories,
	])
	if finished <= 0:
		return
	var avg_turns: float = float(total_turns) / float(finished)
	var avg_decisions: float = float(total_decisions) / float(finished)
	var win_rate: float = float(victories) / float(finished)
	print("[simulate] win rate %.0f%% · turns avg %.1f (min %d, max %d) · decisions avg %.1f" % [
		win_rate * 100.0, avg_turns, shortest_turns, longest_turns, avg_decisions,
	])


func _run(seed_value: int) -> BattleSimulator:
	_running_seed = seed_value
	var sim: BattleSimulator = BattleSimulator.new()
	add_child(sim)
	_watchdog = WATCHDOG_FRAMES
	await sim.run_shipped(seed_value, _flags())
	_watchdog = 0
	return sim


# Records anything wrong with a finished run: a broken invariant, a card that leaked, or
# a battle that never ended.
func _report(seed_value: int, sim: BattleSimulator) -> void:
	if not sim.recorder.violation.is_empty():
		_fail("seed %d: %s" % [seed_value, sim.recorder.violation])
	if not sim.recorder.card_leak.is_empty():
		_fail("seed %d: %s" % [seed_value, sim.recorder.card_leak])
	if sim.manager.game_running:
		_fail("seed %d never finished" % seed_value)


# The per-turn trace, so a reported board can be compared against the replay's.
func _print_trace(sim: BattleSimulator) -> void:
	var trace: PackedStringArray = sim.recorder.trace
	var shown: int = mini(trace.size(), TRACE_LIMIT)
	for index: int in shown:
		print("  %2d. %s" % [index + 1, trace[index]])
	if trace.size() > shown:
		print("  ... %d more decision(s)" % (trace.size() - shown))
	var outcome: String = "defeat" if sim.manager.state.all_allies_dead() else "victory"
	print("  %s after %d decision(s) over %d turn(s)" % [
		outcome, trace.size(), sim.manager.state.turn_number
	])


func _flags() -> Dictionary:
	var forced: Dictionary = {}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for index: int in range(args.size()):
		if args[index] == ARG_FLAG and index + 1 < args.size():
			forced[args[index + 1]] = true
	return forced


# The integer value after `name` on the command line, or `fallback`.
func _arg_int(flag_name: String, fallback: int) -> int:
	var raw: String = _arg_value(flag_name, "")
	if raw.is_empty():
		return fallback
	if not raw.is_valid_int():
		_fail("%s expects a number, got '%s'" % [flag_name, raw])
		return fallback
	return raw.to_int()


# The floating-point value after `name` on the command line, or `fallback`.
func _arg_float(flag_name: String, fallback: float) -> float:
	var raw: String = _arg_value(flag_name, "")
	if raw.is_empty():
		return fallback
	if not raw.is_valid_float():
		_fail("%s expects a number, got '%s'" % [flag_name, raw])
		return fallback
	return raw.to_float()


# The value after `flag_name` on the command line, or `fallback`.
func _arg_value(flag_name: String, fallback: String) -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for index: int in range(args.size()):
		if args[index] == flag_name and index + 1 < args.size():
			return args[index + 1]
	return fallback


func _fail(message: String) -> void:
	_failures.append(message)


func _finish() -> void:
	for failure: String in _failures:
		printerr("[simulate] %s" % failure)
	if _failures.is_empty():
		print("[simulate] every run finished with the board intact")
		get_tree().quit(0)
		return
	print("[simulate] FAILED: %d problem(s)" % _failures.size())
	get_tree().quit(1)
#endregion
