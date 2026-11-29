<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`521` lines · [back to the map](../../CODEBASE_MAP.md)

> Renders the canonical battle screens to PNGs for the "align visually" loop. Every normal gate is headless, and Godot's headless display driver is the dummy rend…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L31 `SCENE_PATH: String`
- L32 `OUTPUT_DIR: String = "res://reports/ui-snapshots"`
- L33 `MANIFEST_NAME: String = "manifest.json"`
- L35 `CONSENT_FILE_NAME: String = "_snapshot_consent.json"` — Throwaway consent file: a capture must never touch the real `user://` answer.
- L37 `AUDIO_FILE_NAME: String = "_snapshot_audio.json"` — Throwaway audio mix: a capture must never overwrite the real `user://` mix.
- L39 `HOTKEY_FILE_NAME: String = "_snapshot_hotkeys.json"` — Throwaway keybinds: a capture must never overwrite the real `user://` binds.
- L42 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L45 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L47 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L49 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L52 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L53 `COLOR_SAMPLE_STEP: int = 24`
- L56 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L57 `FLIGHT_SETTLE_FRAMES: int = 16`
- L58 `MERGE_FOLD_FRAMES: int = 14`
- L59 `MERGE_REVEAL_FRAMES: int = 10`
- L62 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L65 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L68 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L71 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L72 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L77 `_output_abs: String = ""`
- L78 `_shots: Array[Dictionary] = []`
- L79 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L83-90 `_ready`
- L94-99 `_output_dir`
- L101-159 `_capture`
- L162-170 `_capture_unsaved_settings`
- L173-180 `_capture_hotkeys_tab`
- L183-201 `_capture_orb_states`
- L204-214 `_capture_cast_effects`
- L220-234 `_capture_card_flight`
- L237-252 `_capture_card_merge`
- L255-262 `_mergeable_pair`
- L265-285 `_capture_unit_bars`
- L288-291 `_drive_shield_gain`
- L294-301 `_drive_heal_and_badges`
- L306-310 `_drive_damage_chip`
- L318-323 `_drive_death_shatter`
- L326-340 `_open_scene`
- L343-347 `_fresh_scratch_path`
- L350-352 `_wait_frames`
- L355-356 `_settle`
- L359-364 `_wait_for_consent`
- L367-372 `_wait_for_board`
- L375-378 `_board_is_ready`
- L381-386 `_show_ultimate_callout`
- L389-398 `_unit_uis`
- L403-409 `_orbs`
- L412-416 `_orb_for`
- L419-422 `_fill_moxie`
- L427-434 `_callout_data`
- L438-468 `_shot`
- L471-480 `_distinct_colors`
- L483-489 `_file_size`
- L492-504 `_write_manifest`
- L507-509 `_fail`
- L512-519 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, GameState, HotkeySettings, HotkeysTabView, MoxieOrbUI, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

