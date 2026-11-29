<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`488` lines · [back to the map](../../CODEBASE_MAP.md)

> Renders the canonical battle screens to PNGs for the "align visually" loop. Every normal gate is headless, and Godot's headless display driver is the dummy rend…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L31 `SCENE_PATH: String`
- L32 `OUTPUT_DIR: String = "res://reports/ui-snapshots"`
- L33 `MANIFEST_NAME: String = "manifest.json"`
- L35 `CONSENT_FILE_NAME: String = "_snapshot_consent.json"` — Throwaway consent file: a capture must never touch the real `user://` answer.
- L37 `AUDIO_FILE_NAME: String = "_snapshot_audio.json"` — Throwaway audio mix: a capture must never overwrite the real `user://` mix.
- L40 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L43 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L45 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L47 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L50 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L51 `COLOR_SAMPLE_STEP: int = 24`
- L54 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L55 `FLIGHT_SETTLE_FRAMES: int = 16`
- L56 `MERGE_FOLD_FRAMES: int = 14`
- L57 `MERGE_REVEAL_FRAMES: int = 10`
- L60 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L63 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L66 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L69 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L70 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L75 `_output_abs: String = ""`
- L76 `_shots: Array[Dictionary] = []`
- L77 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L81-88 `_ready`
- L92-97 `_output_dir`
- L99-155 `_capture`
- L158-176 `_capture_orb_states`
- L179-189 `_capture_cast_effects`
- L195-209 `_capture_card_flight`
- L212-227 `_capture_card_merge`
- L230-237 `_mergeable_pair`
- L240-260 `_capture_unit_bars`
- L263-266 `_drive_shield_gain`
- L269-276 `_drive_heal_and_badges`
- L281-285 `_drive_damage_chip`
- L293-298 `_drive_death_shatter`
- L301-314 `_open_scene`
- L317-319 `_wait_frames`
- L322-323 `_settle`
- L326-331 `_wait_for_consent`
- L334-339 `_wait_for_board`
- L342-345 `_board_is_ready`
- L348-353 `_show_ultimate_callout`
- L356-365 `_unit_uis`
- L370-376 `_orbs`
- L379-383 `_orb_for`
- L386-389 `_fill_moxie`
- L394-401 `_callout_data`
- L405-435 `_shot`
- L438-447 `_distinct_colors`
- L450-456 `_file_size`
- L459-471 `_write_manifest`
- L474-476 `_fail`
- L479-486 `_finish`

Uses: BattleScene, Card, CardUI, GameState, MoxieOrbUI, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

