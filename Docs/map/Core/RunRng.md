<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/RunRng.gd` — `class_name RunRng` extends `RefCounted`

`71` lines · [back to the map](../../CODEBASE_MAP.md)

> Named, deterministic random streams: one generator per purpose, each derived from the run seed and the stream's own name. One shared generator couples every rol…

Sections: Constants · Public Methods · Private Methods

Constants:
- L17 `FLAG: String = "named_rng_streams"` — The staged flag that switches the split on. See res://Data/json/features.json.
- L19 `STREAM_DECK: String = "deck"` — Deck building and every reshuffle.
- L21 `STREAM_ENEMY_INTENT: String = "enemy_intent"` — The die an enemy's intent is rolled on.
- L23 `STREAM_ENEMY_TARGET: String = "enemy_target"` — Which ally an enemy skill lands on.
- L25 `STREAM_DEBUG: String = "debug"` — Tester tools, so spawning a debug card never moves a gameplay roll.
- L27 `STREAM_ITEM_PROC: String = "item_proc"` — A socketed stone's on-hit proc roll, so a stone firing never moves the die an enemy rolls.
- L29 `ALL_STREAMS: Array[String] = [` — Every stream the game defines, so the audit in GDTest/RunRngTest.gd can walk them.
- L35 `FNV_OFFSET: int = 2166136261` — FNV-1a, 32-bit: the same constants Core/FeatureFlags.gd buckets with, and for the same reason. The engine's String hash is not promised stable across versions,…
- L36 `FNV_PRIME: int = 16777619`
- L37 `UINT32_MASK: int = 4294967295`
- L39 `HIGH_SUFFIX: String = "|high"` — Salt for the seed's high half, so two streams sharing a name prefix do not share bits.

Public API:
- L47-50 `static seed_for(run_seed: int, stream: String) -> int` — The seed `stream` draws from for this run: the run seed folded with the stream name in two 32-bit halves, which uses the whole 64-bit seed space without relying…
- L56-59 `static make_stream(run_seed: int, stream: String) -> RandomNumberGenerator` — A fresh generator for `stream`, already seeded. A caller that needs the *same* stream again must go through GameState.rng_for(), which caches it - two generator…

Private:
- L64-69 `_fnv1a`

Uses: —
Used by: Core/GameState.gd, Core/Inventory/StoneEffect.gd, GDTest/DeterminismTest.gd, GDTest/RunRngTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveSerializerTest.gd, Managers/DebugCommandRunner.gd, Managers/GameManager.gd
Loads: —

