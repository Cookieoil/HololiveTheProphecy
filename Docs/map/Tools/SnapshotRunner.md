<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/SnapshotRunner.gd` extends `Node`

`619` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L47 `SEED: int = 424242` — A fixed seed makes the dealt hand, the rolls and the enemy intents identical on every machine, so two captures of the same code are comparable.
- L50 `SETTLE_FRAMES: int = 45` — Frames to wait after a state changes so layout and the deal animation have settled before the pixels are read.
- L52 `MAX_WAIT_FRAMES: int = 600` — Hard cap on waiting for a state, so a broken build cannot hang CI forever.
- L54 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The project window size the snapshots are taken at.
- L57 `MIN_DISTINCT_COLORS: int = 8` — A blank frame is dummy-renderer output; this many distinct sampled colours proves the real renderer drew the screen.
- L58 `COLOR_SAMPLE_STEP: int = 24`
- L61 `EFFECT_SETTLE_FRAMES: int = 12` — Short settles for the shots that photograph something mid-animation (a cast ripple, a card in flight). At 60 frames a second these are fractions of a second by…
- L62 `FLIGHT_SETTLE_FRAMES: int = 16`
- L63 `MERGE_FOLD_FRAMES: int = 14`
- L64 `MERGE_REVEAL_FRAMES: int = 10`
- L67 `BAR_SETTLE_FRAMES: int = 6` — Short settle for the bar shot, so the shield gain and the heal lead are still filling rather than finished while a landed hit's chip is up.
- L70 `BAR_HIT_DELAY: float = 0.05` — How long the bar shot waits before a hit lands, in seconds: long enough for the chip and the flash to be on screen, short enough to still be mid-reaction.
- L73 `SHATTER_SHOT_FRAMES: int = 6` — How far into the death shatter the bar shot stops: the split, the beam and the flying shards are all still on screen at this point.
- L76 `FLIGHT_STAGGER: float = 0.08` — Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen so one frame catches several different points of the flight (see `_capture_…
- L77 `ARG_OUTPUT_DIR: String = "--output-dir"`

State:
- L82 `_output_abs: String = ""`
- L83 `_shots: Array[Dictionary] = []`
- L84 `_failures: PackedStringArray = PackedStringArray()`

Private:
- L88-93 `_ready`
- L97-102 `_output_dir`
- L104-171 `_capture`
- L174-182 `_capture_unsaved_settings`
- L185-192 `_capture_hotkeys_tab`
- L195-208 `_capture_general_tab`
- L211-217 `_capture_general_preview`
- L220-231 `_capture_graphics_tab`
- L234-239 `_capture_accessibility_tab`
- L242-247 `_capture_controller_tab`
- L250-268 `_capture_orb_states`
- L271-281 `_capture_cast_effects`
- L287-301 `_capture_card_flight`
- L304-319 `_capture_card_merge`
- L322-329 `_mergeable_pair`
- L332-351 `_capture_unit_bars`
- L354-372 `_capture_pile_viewer`
- L375-378 `_drive_shield_gain`
- L381-388 `_drive_heal_and_badges`
- L393-397 `_drive_damage_chip`
- L405-410 `_drive_death_shatter`
- L413-439 `_open_scene`
- L442-446 `_fresh_scratch_path`
- L449-451 `_wait_frames`
- L454-455 `_settle`
- L458-463 `_wait_for_consent`
- L466-471 `_wait_for_board`
- L474-477 `_board_is_ready`
- L480-485 `_show_ultimate_callout`
- L488-497 `_unit_uis`
- L501-507 `_orbs`
- L510-514 `_orb_for`
- L517-520 `_fill_moxie`
- L525-532 `_callout_data`
- L536-566 `_shot`
- L569-578 `_distinct_colors`
- L581-587 `_file_size`
- L590-602 `_write_manifest`
- L605-607 `_fail`
- L610-617 `_finish`

Uses: AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, ControllerTabView, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, LanguageSettings, MoxieOrbUI, PileViewerBinding, PileViewerPopup, ReportsDir, SoundTabView, UiInteractionDriver, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-snapshots

