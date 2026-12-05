class_name RunRng
extends RefCounted
## Named, deterministic random streams: one generator per purpose, each derived from the run
## seed and the stream's own name.
##
## One shared generator couples every roll to every other one, so drawing one extra card or
## spawning a tester card moves the die an enemy rolls three turns later. That is what makes
## a seeded bug report stop replaying and an A/B comparison between two flag cohorts stop
## being one variable. A stream per purpose advances only when its own purpose draws from it.
##
## The staged flag `named_rng_streams` gates the split, so the single-generator path stays
## available while it rolls out. Pure and static - no nodes, no state of its own - so the
## derivation can be pinned by a unit test the way Core/FeatureFlags.gd's bucketing is.

#region Constants
## The staged flag that switches the split on. See res://Data/json/features.json.
const FLAG: String = "named_rng_streams"
## Deck building and every reshuffle.
const STREAM_DECK: String = "deck"
## The die an enemy's intent is rolled on.
const STREAM_ENEMY_INTENT: String = "enemy_intent"
## Which ally an enemy skill lands on.
const STREAM_ENEMY_TARGET: String = "enemy_target"
## Tester tools, so spawning a debug card never moves a gameplay roll.
const STREAM_DEBUG: String = "debug"
## An item's single-attack proc roll, so a socketed stone firing never moves the die an enemy rolls.
const STREAM_ITEM_PROC: String = "item_proc"
## Every stream the game defines, so the audit in GDTest/RunRngTest.gd can walk them.
const ALL_STREAMS: Array[String] = [
	STREAM_DECK, STREAM_ENEMY_INTENT, STREAM_ENEMY_TARGET, STREAM_DEBUG, STREAM_ITEM_PROC,
]
## FNV-1a, 32-bit: the same constants Core/FeatureFlags.gd buckets with, and for the same
## reason. The engine's String hash is not promised stable across versions, and a stream
## seed that moved between releases would silently change every replayed run.
const FNV_OFFSET: int = 2166136261
const FNV_PRIME: int = 16777619
const UINT32_MASK: int = 4294967295
## Salt for the seed's high half, so two streams sharing a name prefix do not share bits.
const HIGH_SUFFIX: String = "|high"
#endregion


#region Public Methods
## The seed `stream` draws from for this run: the run seed folded with the stream name in
## two 32-bit halves, which uses the whole 64-bit seed space without relying on a wrapping
## multiply (Godot's `int` is 64-bit, but integer overflow is not something to lean on).
static func seed_for(run_seed: int, stream: String) -> int:
	var low: int = _fnv1a(stream) ^ (run_seed & UINT32_MASK)
	var high: int = _fnv1a(stream + HIGH_SUFFIX) ^ ((run_seed >> 32) & UINT32_MASK)
	return (high << 32) | low


## A fresh generator for `stream`, already seeded. A caller that needs the *same* stream
## again must go through GameState.rng_for(), which caches it - two generators built here
## would start from the top of the same sequence.
static func make_stream(run_seed: int, stream: String) -> RandomNumberGenerator:
	var generator: RandomNumberGenerator = RandomNumberGenerator.new()
	generator.seed = seed_for(run_seed, stream)
	return generator
#endregion


#region Private Methods
static func _fnv1a(text: String) -> int:
	var hash_value: int = FNV_OFFSET
	for byte: int in text.to_utf8_buffer():
		hash_value = (hash_value ^ byte) & UINT32_MASK
		hash_value = (hash_value * FNV_PRIME) & UINT32_MASK
	return hash_value
#endregion
