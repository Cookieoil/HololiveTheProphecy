<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`623` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L50 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L53 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L55 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L57 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L60 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L61 `COLOR_SAMPLE_STEP: int = 24`
- L64 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L65 `FLIGHT_SETTLE_FRAMES: int = 16`
- L66 `MERGE_FOLD_FRAMES: int = 14`
- L67 `MERGE_REVEAL_FRAMES: int = 10`
- L70 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L73 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L76 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L79 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L80 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L85 `_output_abs: String = ""`
- L86 `_shots: Array[Dictionary] = []`
- L87 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L91-96 `_ready`
- L100-105 `_output_dir`
- L107-174 `_capture`
- L177-185 `_capture_unsaved_settings`
- L188-195 `_capture_hotkeys_tab`
- L198-211 `_capture_general_tab`
- L214-220 `_capture_general_preview`
- L223-234 `_capture_graphics_tab`
- L237-242 `_capture_accessibility_tab`
- L245-250 `_capture_controller_tab`
- L253-271 `_capture_orb_states`
- L274-284 `_capture_cast_effects`
- L290-304 `_capture_card_flight`
- L307-322 `_capture_card_merge`
- L325-332 `_mergeable_pair`
- L335-354 `_capture_unit_bars`
- L357-375 `_capture_pile_viewer`
- L378-381 `_drive_shield_gain`
- L384-391 `_drive_heal_and_badges`
- L396-400 `_drive_damage_chip`
- L408-413 `_drive_death_shatter`
- L416-443 `_open_scene`
- L446-450 `_fresh_scratch_path`
- L453-455 `_wait_frames`
- L458-459 `_settle`
- L462-467 `_wait_for_consent`
- L470-475 `_wait_for_board`
- L478-481 `_board_is_ready`
- L484-489 `_show_ultimate_callout`
- L492-501 `_unit_uis`
- L505-511 `_orbs`
- L514-518 `_orb_for`
- L521-524 `_fill_moxie`
- L529-536 `_callout_data`
- L540-570 `_shot`
- L573-582 `_distinct_colors`
- L585-591 `_file_size`
- L594-606 `_write_manifest`
- L609-611 `_fail`
- L614-621 `_finish`

Uses: AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, ControllerTabView, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, LanguageSettings, MoxieOrbUI, PileViewerBinding, PileViewerPopup, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

