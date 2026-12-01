<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`560` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L42 `DISPLAY_DIR_NAME: String = "display"`
- L45 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L48 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L50 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L52 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L55 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L56 `COLOR_SAMPLE_STEP: int = 24`
- L59 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L60 `FLIGHT_SETTLE_FRAMES: int = 16`
- L61 `MERGE_FOLD_FRAMES: int = 14`
- L62 `MERGE_REVEAL_FRAMES: int = 10`
- L65 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L68 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L71 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L74 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L75 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L80 `_output_abs: String = ""`
- L81 `_shots: Array[Dictionary] = []`
- L82 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L86-93 `_ready`
- L97-102 `_output_dir`
- L104-165 `_capture`
- L168-176 `_capture_unsaved_settings`
- L179-186 `_capture_hotkeys_tab`
- L189-200 `_capture_graphics_tab`
- L203-208 `_capture_accessibility_tab`
- L211-216 `_capture_controller_tab`
- L219-237 `_capture_orb_states`
- L240-250 `_capture_cast_effects`
- L256-270 `_capture_card_flight`
- L273-288 `_capture_card_merge`
- L291-298 `_mergeable_pair`
- L301-320 `_capture_unit_bars`
- L323-326 `_drive_shield_gain`
- L329-336 `_drive_heal_and_badges`
- L341-345 `_drive_damage_chip`
- L353-358 `_drive_death_shatter`
- L361-379 `_open_scene`
- L382-386 `_fresh_scratch_path`
- L389-391 `_wait_frames`
- L394-395 `_settle`
- L398-403 `_wait_for_consent`
- L406-411 `_wait_for_board`
- L414-417 `_board_is_ready`
- L420-425 `_show_ultimate_callout`
- L428-437 `_unit_uis`
- L442-448 `_orbs`
- L451-455 `_orb_for`
- L458-461 `_fill_moxie`
- L466-473 `_callout_data`
- L477-507 `_shot`
- L510-519 `_distinct_colors`
- L522-528 `_file_size`
- L531-543 `_write_manifest`
- L546-548 `_fail`
- L551-558 `_finish`

Uses: AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, ControllerTabView, GameState, GraphicsTabView, HotkeySettings, HotkeysTabView, MoxieOrbUI, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

