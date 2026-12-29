<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`802` lines · [back to the map](../../CODEBASE_MAP.md)

> Renders the canonical battle screens to PNGs for the "align visually" loop. Every normal gate is headless, and Godot's headless display driver is the dummy rend…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L31 `SCENE_PATH: String`
- L32 `OUTPUT_DIR: String = "res://reports/ui-snapshots"`
- L33 `MANIFEST_NAME: String = "manifest.json"`
- L35 `CONSENT_FILE_NAME: String = "_snapshot_consent.json"` — Throwaway consent file: a capture must never touch the real `user://` answer.
- L37 `AUDIO_FILE_NAME: String = "_snapshot_audio.json"` — Throwaway audio mix: a capture must never overwrite the real `user://` mix.
- L39 `HOTKEY_FILE_NAME: String = "_snapshot_hotkeys.json"` — Throwaway keybinds: a capture must never overwrite the real `user://` binds.
- L41 `CONTROLLER_FILE_NAME: String = "_snapshot_controller.json"` — Throwaway pad bindings, for the same reason as the keybinds above.
- L43 `LANGUAGE_FILE_NAME: String = "_snapshot_language.json"` — Throwaway language choice: a capture must never overwrite the real `user://` answer.
- L44 `DISPLAY_DIR_NAME: String = "display"`
- L47 `SAVE_FILE_NAME: String = "_snapshot_run_save.json"` — Throwaway run checkpoint, for the same reason as the answer files above: a capture must neither resume nor overwrite the developer's real run.
- L51 `FORCED_FLAGS: Dictionary = {}` — Flags a shot needs whatever canary bucket the run's seed lands in. Empty because every flag these shots reach has graduated to a full rollout, so the registry a…
- L54 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L57 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L59 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L61 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L64 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L65 `COLOR_SAMPLE_STEP: int = 24`
- L68 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L69 `FLIGHT_SETTLE_FRAMES: int = 16`
- L70 `MERGE_FOLD_FRAMES: int = 14`
- L71 `MERGE_REVEAL_FRAMES: int = 10`
- L74 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L77 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L80 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L83 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L84 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L89 `MAX_ORPHAN_NODES: int = 0` — Runtime budgets sampled from Performance monitors on every shot. Hardware frame time is deliberately not gated: software GL on a CI runner is noisy, while these…
- L90 `MAX_NODE_COUNT: int = 1600`
- L91 `MAX_DRAW_CALLS: int = 500`
- L92 `MAX_STATIC_MEMORY_MB: float = 512.0`
- L93 `MAX_VIDEO_MEMORY_MB: float = 384.0`
- L94 `BYTES_PER_MB: float = 1048576.0`

State:
- L99 `_output_abs: String = ""`
- L100 `_shots: Array[Dictionary] = []`
- L101 `_failures: PackedStringArray = PackedStringArray()`
- L102 `_peak: Dictionary[String, float] = {`
- L110 `_breached_budgets: Array[String] = []`

Private:
- L114-119 `_ready`
- L123-128 `_output_dir`
- L130-194 `_capture`
- L197-205 `_capture_unsaved_settings`
- L208-215 `_capture_hotkeys_tab`
- L218-231 `_capture_general_tab`
- L234-240 `_capture_general_preview`
- L243-253 `_capture_graphics_tab`
- L256-261 `_capture_accessibility_tab`
- L264-269 `_capture_controller_tab`
- L272-288 `_capture_orb_states`
- L291-299 `_capture_cast_effects`
- L302-317 `_capture_card_flight`
- L320-335 `_capture_card_merge`
- L338-345 `_mergeable_pair`
- L348-368 `_capture_unit_bars`
- L371-389 `_capture_pile_viewer`
- L393-422 `_capture_unit_inspector`
- L425-431 `_scaling_kit_ally`
- L435-457 `_capture_inspector_keyword`
- L460-486 `_open_inspector`
- L489-500 `_portraits_of`
- L503-511 `_units_of`
- L514-517 `_drive_shield_gain`
- L520-527 `_drive_heal_and_badges`
- L530-534 `_drive_damage_chip`
- L537-541 `_drive_shield_absorbed_hit`
- L544-549 `_drive_death_shatter`
- L552-574 `_open_scene`
- L577-581 `_fresh_scratch_path`
- L584-586 `_wait_frames`
- L589-590 `_settle`
- L593-598 `_wait_for_consent`
- L601-606 `_wait_for_board`
- L609-612 `_board_is_ready`
- L615-620 `_show_ultimate_callout`
- L623-632 `_unit_uis`
- L635-641 `_orbs`
- L644-648 `_orb_for`
- L651-654 `_fill_moxie`
- L657-664 `_callout_data`
- L668-699 `_shot`
- L702-711 `_distinct_colors`
- L714-720 `_file_size`
- L723-736 `_write_manifest`
- L739-756 `_sample_metrics`
- L759-765 `_check_budget`
- L768-785 `_metrics_payload`
- L788-790 `_fail`
- L793-800 `_finish`

Uses: AccessibilityTabView, AllyKitHitTest, AudioSettings, BattleScene, Card, CardUI, ControllerTabView, DataLoader, GameState, GameplaySettings, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, LanguageSettings, MoxieOrbUI, PileViewerBinding, PileViewerPopup, PlaytestFlags, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit, UnitInspectorBinding, UnitInspectorPanel, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

