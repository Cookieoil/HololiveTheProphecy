<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/simulate_runs.gd` extends `Node`

`236` lines · [back to the map](../../CODEBASE_MAP.md)

> Replays a run seed headlessly, or sweeps a range of seeds, and prints what happened. A seed is only worth recording if it can be re-run, so a seed from a teleme…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L27 `DEFAULT_SEED: int = 20260101` — The seed a run falls back to when the command line gives none.
- L29 `TRACE_LIMIT: int = 40` — The longest trace printed for a single seed, so one runaway run cannot flood a log.
- L32 `WATCHDOG_FRAMES: int = 600` — Frames one run may take before the command gives up, so a battle that cannot end (a balance bug) fails instead of hanging the shell.
- L34 `ARG_FLAG: String = "--flag"` — The flag that forces a staged feature flag on for the run.

State:
- L39 `_failures: PackedStringArray = PackedStringArray()`
- L40 `_watchdog: int = 0`
- L41 `_running_seed: int = 0`

Private:
- L46-53 `_ready`
- L56-62 `_process`
- L68-75 `_replay`
- L78-102 `_sweep`
- L107-109 `_check_turn_cap`
- L115-128 `_check_win_rate`
- L133-144 `_print_sweep_summary`
- L147-154 `_run`
- L159-165 `_report`
- L169-179 `_print_trace`
- L182-188 `_flags`
- L192-199 `_arg_int`
- L203-210 `_arg_float`
- L214-219 `_arg_value`
- L222-223 `_fail`
- L226-234 `_finish`

Uses: BattleSimulator
Used by: —
Loads: —

