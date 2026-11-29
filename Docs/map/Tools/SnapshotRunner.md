<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`480` lines · [back to the map](../../CODEBASE_MAP.md)

> Renders the canonical battle screens to PNGs for the "align visually" loop. Every normal gate is headless, and Godot's headless display driver is the dummy rend…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L31 `SCENE_PATH: String`
- L32 `OUTPUT_DIR: String = "res://reports/ui-snapshots"`
- L33 `MANIFEST_NAME: String = "manifest.json"`
- L35 `CONSENT_FILE_NAME: String = "_snapshot_consent.json"` — Throwaway consent file: a capture must never touch the real `user://` answer.
- L38 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L41 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L43 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L45 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L48 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L49 `COLOR_SAMPLE_STEP: int = 24`
- L52 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L53 `FLIGHT_SETTLE_FRAMES: int = 16`
- L54 `MERGE_FOLD_FRAMES: int = 14`
- L55 `MERGE_REVEAL_FRAMES: int = 10`
- L58 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L61 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L64 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L67 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L68 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L73 `_output_abs: String = ""`
- L74 `_shots: Array[Dictionary] = []`
- L75 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L79-86 `_ready`
- L90-95 `_output_dir`
- L97-148 `_capture`
- L151-169 `_capture_orb_states`
- L172-182 `_capture_cast_effects`
- L188-202 `_capture_card_flight`
- L205-220 `_capture_card_merge`
- L223-230 `_mergeable_pair`
- L233-253 `_capture_unit_bars`
- L256-259 `_drive_shield_gain`
- L262-269 `_drive_heal_and_badges`
- L274-278 `_drive_damage_chip`
- L286-291 `_drive_death_shatter`
- L294-306 `_open_scene`
- L309-311 `_wait_frames`
- L314-315 `_settle`
- L318-323 `_wait_for_consent`
- L326-331 `_wait_for_board`
- L334-337 `_board_is_ready`
- L340-345 `_show_ultimate_callout`
- L348-357 `_unit_uis`
- L362-368 `_orbs`
- L371-375 `_orb_for`
- L378-381 `_fill_moxie`
- L386-393 `_callout_data`
- L397-427 `_shot`
- L430-439 `_distinct_colors`
- L442-448 `_file_size`
- L451-463 `_write_manifest`
- L466-468 `_fail`
- L471-478 `_finish`

Uses: BattleScene, Card, CardUI, GameState, MoxieOrbUI, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

