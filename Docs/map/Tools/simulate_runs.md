<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/simulate_runs.gd` extends `Node`

`239` lines · [back to the map](../../CODEBASE_MAP.md)

> Replays a run seed headlessly, or sweeps a range of seeds, and prints what happened. A seed is only worth recording if it can be re-run, so a seed from a teleme…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L27 `DEFAULT_SEED: int = 20260101` — The seed a run falls back to when the command line gives none.
- L29 `TRACE_LIMIT: int = 40` — The longest trace printed for a single seed, so one runaway run cannot flood a log.
- L32 `WATCHDOG_FRAMES: int = 600` — Frames one run may take before the command gives up, so a battle that cannot end (a balance bug) fails instead of hanging the shell.
- L34 `ARG_FLAG: String = "--flag"` — The flag that forces a staged feature flag on for the run.
- L35 `ARG_POLICY: String = "--policy"`
- L36 `POLICY_RANDOM: String = "random"`

State:
- L41 `_failures: PackedStringArray = PackedStringArray()`
- L42 `_watchdog: int = 0`
- L43 `_running_seed: int = 0`
- L44 `_random_policy: bool = false`

Private:
- L49-57 `_ready`
- L60-66 `_process`
- L72-79 `_replay`
- L82-106 `_sweep`
- L109-111 `_check_turn_cap`
- L115-128 `_check_win_rate`
- L131-142 `_print_sweep_summary`
- L145-153 `_run`
- L156-163 `_resolve_policy`
- L166-172 `_report`
- L175-185 `_print_trace`
- L188-194 `_flags`
- L197-204 `_arg_int`
- L207-214 `_arg_float`
- L217-222 `_arg_value`
- L225-226 `_fail`
- L229-237 `_finish`

Uses: BattleSimulator
Used by: —
Loads: —

