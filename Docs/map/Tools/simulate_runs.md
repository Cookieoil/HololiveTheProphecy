<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/simulate_runs.gd` extends `Node`

`226` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L105-107 `_check_turn_cap`
- L113-126 `_check_win_rate`
- L129-140 `_print_sweep_summary`
- L143-150 `_run`
- L153-159 `_report`
- L162-172 `_print_trace`
- L175-181 `_flags`
- L184-191 `_arg_int`
- L194-201 `_arg_float`
- L204-209 `_arg_value`
- L212-213 `_fail`
- L216-224 `_finish`

Uses: BattleSimulator
Used by: —
Loads: —

