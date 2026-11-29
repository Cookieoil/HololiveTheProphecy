<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`500` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L99-156 `_capture`
- L159-167 `_capture_unsaved_settings`
- L170-188 `_capture_orb_states`
- L191-201 `_capture_cast_effects`
- L207-221 `_capture_card_flight`
- L224-239 `_capture_card_merge`
- L242-249 `_mergeable_pair`
- L252-272 `_capture_unit_bars`
- L275-278 `_drive_shield_gain`
- L281-288 `_drive_heal_and_badges`
- L293-297 `_drive_damage_chip`
- L305-310 `_drive_death_shatter`
- L313-326 `_open_scene`
- L329-331 `_wait_frames`
- L334-335 `_settle`
- L338-343 `_wait_for_consent`
- L346-351 `_wait_for_board`
- L354-357 `_board_is_ready`
- L360-365 `_show_ultimate_callout`
- L368-377 `_unit_uis`
- L382-388 `_orbs`
- L391-395 `_orb_for`
- L398-401 `_fill_moxie`
- L406-413 `_callout_data`
- L417-447 `_shot`
- L450-459 `_distinct_colors`
- L462-468 `_file_size`
- L471-483 `_write_manifest`
- L486-488 `_fail`
- L491-498 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, GameState, MoxieOrbUI, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

