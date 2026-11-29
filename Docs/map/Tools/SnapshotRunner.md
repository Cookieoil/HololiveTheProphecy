<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`534` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L44 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L47 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L49 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L51 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L54 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L55 `COLOR_SAMPLE_STEP: int = 24`
- L58 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L59 `FLIGHT_SETTLE_FRAMES: int = 16`
- L60 `MERGE_FOLD_FRAMES: int = 14`
- L61 `MERGE_REVEAL_FRAMES: int = 10`
- L64 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L67 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L70 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L73 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L74 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L79 `_output_abs: String = ""`
- L80 `_shots: Array[Dictionary] = []`
- L81 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L85-92 `_ready`
- L96-101 `_output_dir`
- L103-162 `_capture`
- L165-173 `_capture_unsaved_settings`
- L176-183 `_capture_hotkeys_tab`
- L186-191 `_capture_controller_tab`
- L194-212 `_capture_orb_states`
- L215-225 `_capture_cast_effects`
- L231-245 `_capture_card_flight`
- L248-263 `_capture_card_merge`
- L266-273 `_mergeable_pair`
- L276-296 `_capture_unit_bars`
- L299-302 `_drive_shield_gain`
- L305-312 `_drive_heal_and_badges`
- L317-321 `_drive_damage_chip`
- L329-334 `_drive_death_shatter`
- L337-353 `_open_scene`
- L356-360 `_fresh_scratch_path`
- L363-365 `_wait_frames`
- L368-369 `_settle`
- L372-377 `_wait_for_consent`
- L380-385 `_wait_for_board`
- L388-391 `_board_is_ready`
- L394-399 `_show_ultimate_callout`
- L402-411 `_unit_uis`
- L416-422 `_orbs`
- L425-429 `_orb_for`
- L432-435 `_fill_moxie`
- L440-447 `_callout_data`
- L451-481 `_shot`
- L484-493 `_distinct_colors`
- L496-502 `_file_size`
- L505-517 `_write_manifest`
- L520-522 `_fail`
- L525-532 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, ControllerTabView, GameState, HotkeySettings, HotkeysTabView, MoxieOrbUI, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

