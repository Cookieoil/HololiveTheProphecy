<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`427` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L61 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L62 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L67 `_output_abs: String = ""`
- L68 `_shots: Array[Dictionary] = []`
- L69 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L73-80 `_ready`
- L86-91 `_output_dir`
- L93-143 `_capture`
- L150-168 `_capture_orb_states`
- L174-184 `_capture_cast_effects`
- L190-204 `_capture_card_flight`
- L209-224 `_capture_card_merge`
- L227-234 `_mergeable_pair`
- L237-249 `_open_scene`
- L252-254 `_wait_frames`
- L257-258 `_settle`
- L261-266 `_wait_for_consent`
- L269-274 `_wait_for_board`
- L277-280 `_board_is_ready`
- L283-288 `_show_ultimate_callout`
- L292-301 `_unit_uis`
- L306-312 `_orbs`
- L315-319 `_orb_for`
- L323-326 `_fill_moxie`
- L331-338 `_callout_data`
- L342-372 `_shot`
- L377-386 `_distinct_colors`
- L389-395 `_file_size`
- L398-410 `_write_manifest`
- L413-415 `_fail`
- L418-425 `_finish`

Uses: BattleScene, Card, CardUI, GameState, MoxieOrbUI, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

