class_name HookPipelineParityTest
extends GdUnitTestSuite
## Locks the promise the hook pipeline ships on: with nothing installed it changes no outcome
## at all, so installing it is a refactor rather than a balance change.
##
## A battle is replayed from the same seed twice - once with the flag off (the legacy
## arithmetic) and once with it on (every number and every event through the pipeline) - and
## every decision and every board fingerprint has to match. The harness is the one
## `GDTest/DeterminismTest.gd` and `Tools/simulate_runs.tscn` share, so the seed replayed here
## is the seed the CLI replays. The inventory is off on both arms: the shipped config now grants
## a starting kit, and an item modifier is a real balance change rather than an artefact of the
## refactor, so what the shipped kit installs is asserted on its own below.

#region Constants
## Seeded runs replayed on both arms, the same count the CLI replay uses.
const SEEDS: Array[int] = [20260101, 424242, 9001]
## The control arm: legacy arithmetic, nothing installed.
const LEGACY: Dictionary = {HookPipeline.FLAG: false, InventoryLoadout.FLAG: false}
## The arm under test: every number through the pipeline, still nothing installed.
const PIPELINE: Dictionary = {HookPipeline.FLAG: true, InventoryLoadout.FLAG: false}
#endregion

#region Helpers
func _simulator() -> BattleSimulator:
	var sim: BattleSimulator = BattleSimulator.new()
	add_child(sim)
	auto_free(sim)
	return sim
#endregion

#region Parity
func test_a_battle_is_identical_with_the_pipeline_on_and_off() -> void:
	for run_seed: int in SEEDS:
		var control: BattleSimulator = _simulator()
		await control.run_shipped(run_seed, LEGACY)
		var pipeline: BattleSimulator = _simulator()
		await pipeline.run_shipped(run_seed, PIPELINE)

		assert_int(control.recorder.decisions.size()).is_greater(20)
		assert_str("|".join(control.recorder.trace)).is_equal(
			"|".join(pipeline.recorder.trace)
		)
		assert_array(control.recorder.decisions).is_equal(pipeline.recorder.decisions)
		assert_str(BattleSimulator.Recorder.fingerprint(control.manager.state)).is_equal(
			BattleSimulator.Recorder.fingerprint(pipeline.manager.state)
		)
		assert_bool(pipeline.recorder.violation.is_empty()).is_true()
		assert_bool(pipeline.recorder.card_leak.is_empty()).is_true()


func test_the_shipped_run_resolves_the_pipeline_and_installs_the_starting_kit() -> void:
	var sim: BattleSimulator = _simulator()
	await sim.run_shipped(SEEDS[0])

	assert_bool(sim.manager.state.hook_active()).is_true()
	# One modifier per *placed* starting item, so the shipped kit is what the shipped numbers
	# carry and an item left in the stash is not.
	assert_int(sim.manager.state.inventory.placed.size()).is_greater(0)
	assert_int(sim.manager.state.modifiers.size()).is_equal(
		sim.manager.state.inventory.placed.size()
	)
	assert_bool(sim.recorder.violation.is_empty()).is_true()
#endregion
