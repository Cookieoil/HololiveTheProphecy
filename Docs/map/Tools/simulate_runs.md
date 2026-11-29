<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/simulate_runs.gd` extends `Node`

`172` lines · [back to the map](../../CODEBASE_MAP.md)

> Replays a run seed headlessly, or sweeps a range of seeds, and prints what happened. A seed is only worth recording if it can be re-run, and this is the command…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L28 `DEFAULT_SEED: int = 20260101` — The seed a run falls back to when the command line gives none.
- L30 `TRACE_LIMIT: int = 40` — The longest trace printed for a single seed, so one runaway run cannot flood a log.
- L33 `WATCHDOG_FRAMES: int = 600` — Frames one run may take before the command gives up, so a battle that cannot end (a balance bug) fails instead of hanging the shell.
- L35 `ARG_FLAG: String = "--flag"` — The flag that forces a staged feature flag on for the run.

State:
- L40 `_failures: PackedStringArray = PackedStringArray()`
- L41 `_watchdog: int = 0`
- L42 `_running_seed: int = 0`

Private:
- L47-54 `_ready`
- L57-63 `_process`
- L69-76 `_replay`
- L79-91 `_sweep`
- L94-101 `_run`
- L106-112 `_report`
- L116-126 `_print_trace`
- L129-135 `_flags`
- L139-146 `_arg_int`
- L150-155 `_arg_value`
- L158-159 `_fail`
- L162-170 `_finish`

Uses: BattleSimulator
Used by: —
Loads: —

