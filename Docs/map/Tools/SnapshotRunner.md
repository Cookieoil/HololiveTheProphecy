<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`508` lines · [back to the map](../../CODEBASE_MAP.md)

> Renders the canonical battle screens to PNGs for the "align visually" loop. Every normal gate is headless, and Godot's headless display driver is the dummy rend…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L34 `SCENE_PATH: String`
- L35 `OUTPUT_DIR: String = "res://reports/ui-snapshots"`
- L36 `MANIFEST_NAME: String = "manifest.json"`
- L38 `CONSENT_FILE_NAME: String = "_snapshot_consent.json"` — Throwaway consent file: a capture must never touch the real `user://` answer.
- L41 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L44 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L46 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L48 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L51 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L52 `COLOR_SAMPLE_STEP: int = 24`
- L55 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L56 `FLIGHT_SETTLE_FRAMES: int = 16`
- L57 `MERGE_FOLD_FRAMES: int = 14`
- L58 `MERGE_REVEAL_FRAMES: int = 10`
- L61 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L64 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L67 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L70 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L71 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L76 `_output_abs: String = ""`
- L77 `_shots: Array[Dictionary] = []`
- L78 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L82-89 `_ready`
- L95-100 `_output_dir`
- L102-153 `_capture`
- L160-178 `_capture_orb_states`
- L184-194 `_capture_cast_effects`
- L200-214 `_capture_card_flight`
- L219-234 `_capture_card_merge`
- L237-244 `_mergeable_pair`
- L253-273 `_capture_unit_bars`
- L278-281 `_drive_shield_gain`
- L286-293 `_drive_heal_and_badges`
- L298-302 `_drive_damage_chip`
- L310-315 `_drive_death_shatter`
- L318-330 `_open_scene`
- L333-335 `_wait_frames`
- L338-339 `_settle`
- L342-347 `_wait_for_consent`
- L350-355 `_wait_for_board`
- L358-361 `_board_is_ready`
- L364-369 `_show_ultimate_callout`
- L373-382 `_unit_uis`
- L387-393 `_orbs`
- L396-400 `_orb_for`
- L404-407 `_fill_moxie`
- L412-419 `_callout_data`
- L423-453 `_shot`
- L458-467 `_distinct_colors`
- L470-476 `_file_size`
- L479-491 `_write_manifest`
- L494-496 `_fail`
- L499-506 `_finish`

Uses: BattleScene, Card, CardUI, GameState, MoxieOrbUI, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

