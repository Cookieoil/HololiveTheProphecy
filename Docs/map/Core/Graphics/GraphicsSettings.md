<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Graphics/GraphicsSettings.gd` — `class_name GraphicsSettings` extends `RefCounted`

`319` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's display preferences: fullscreen, monitor, resolution, aspect ratio, window resizing, VSync, frame cap and MSAA. Pure on purpose, like AudioSettings…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L16 `SCHEMA_VERSION: int = 1`
- L17 `DEFAULT_PATH: String = "user://graphics_settings.json"`
- L19 `ASPECT_WIDE: String = "16:9"`
- L20 `ASPECT_WIDE_10: String = "16:10"`
- L21 `ASPECT_CINEMA: String = "21:9"`
- L22 `ASPECT_CLASSIC: String = "4:3"`
- L23 `ASPECT_FREE: String = "Unconstrained"`
- L24 `ALL_ASPECTS: Array[String] = [`
- L28 `VSYNC_OFF: String = "off"`
- L29 `VSYNC_ON: String = "enabled"`
- L30 `VSYNC_ADAPTIVE: String = "adaptive"`
- L31 `VSYNC_MAILBOX: String = "mailbox"`
- L32 `ALL_VSYNC: Array[String]`
- L33 `VSYNC_TITLES: Dictionary = {`
- L40 `MSAA_OFF: String = "off"`
- L41 `MSAA_2X: String = "2x"`
- L42 `MSAA_4X: String = "4x"`
- L43 `MSAA_8X: String = "8x"`
- L44 `ALL_MSAA: Array[String] = [MSAA_OFF, MSAA_2X, MSAA_4X, MSAA_8X]`
- L45 `MSAA_TITLES: Dictionary = {`
- L53 `FPS_CHOICES: Array[int] = [30, 60, 120, 144, 240, 0]` — Frame caps the stepper offers. 0 means "let the driver decide".
- L54 `FPS_UNLIMITED: int = 0`
- L56 `DEFAULT_FULLSCREEN: bool = false`
- L57 `DEFAULT_DISPLAY_INDEX: int = 0`
- L58 `DEFAULT_RESOLUTION: Vector2i = Vector2i(1280, 720)`
- L59 `DEFAULT_ASPECT: String = ASPECT_WIDE`
- L60 `DEFAULT_WINDOW_RESIZING: bool = true`
- L61 `DEFAULT_VSYNC: String = VSYNC_ON`
- L62 `DEFAULT_FPS_LIMIT: int = FPS_UNLIMITED`
- L63 `DEFAULT_MSAA: String = MSAA_OFF`

State:
- L68 `storage_path: String = DEFAULT_PATH` — Where the record is saved. Injectable so tooling never overwrites a real answer.
- L69 `fullscreen: bool = DEFAULT_FULLSCREEN`
- L70 `display_index: int = DEFAULT_DISPLAY_INDEX`
- L71 `resolution: Vector2i = DEFAULT_RESOLUTION`
- L72 `aspect_ratio: String = DEFAULT_ASPECT`
- L73 `window_resizing: bool = DEFAULT_WINDOW_RESIZING`
- L74 `vsync_mode: String = DEFAULT_VSYNC`
- L75 `fps_limit: int = DEFAULT_FPS_LIMIT`
- L76 `msaa: String = MSAA_OFF`

Public API:
- L89-102 `static resolutions_for(aspect: String) -> Array[Vector2i]` — The windowed resolutions that fit one aspect ratio. The Graphics page renders this list, so a ratio and a resolution can never disagree.
- L107-110 `copy() -> GraphicsSettings` — A detached copy, so a preview can be edited and thrown away without touching the record the scene is holding.
- L114-122 `restore_defaults() -> void` — Puts every option back where it shipped.
- L126-136 `to_dict() -> Dictionary` — A plain snapshot for the Cancel rollback and for the JSON file.
- L141-149 `apply_dict(snapshot: Dictionary) -> void` — Restores a snapshot. A missing or malformed key keeps the current value, so a hand-edited or older file cannot break the window.
- L154-161 `set_aspect(aspect: String) -> void` — Picks an aspect ratio and moves the resolution into its list, so the two can never describe a window that does not exist.
- L165-166 `cycle_vsync(direction: int) -> void` — The VSync stepper's left/right move. Wraps, so a player can never walk off the end.
- L170-171 `cycle_fps(direction: int) -> void` — The frame-cap stepper's left/right move.
- L175-176 `cycle_msaa(direction: int) -> void` — The MSAA stepper's left/right move.
- L180-181 `vsync_title() -> String` — The VSync label the stepper shows.
- L185-188 `fps_title() -> String` — The frame-cap label the stepper shows.
- L192-193 `msaa_title() -> String` — The MSAA label the stepper shows.
- L197-198 `resolution_title() -> String` — The resolution label the dropdown shows.
- L203-210 `load_from_path(path: String = "") -> void` — Loads the record from disk. A missing or corrupt file leaves the defaults in place, so a first launch or a damaged save never blocks the game.
- L214-223 `save_to_path(path: String = "") -> bool` — Saves the record. Returns false when the file cannot be written.

Private:
- L80-82 `_init`
- L228-236 `_nearest_resolution`
- L239-243 `_cycle_string`
- L246-250 `_cycle_int`
- L253-258 `_title_for`
- L261-265 `_read_bool`
- L268-275 `_read_int`
- L278-286 `_read_resolution`
- L289-294 `_read_aspect`
- L297-302 `_read_vsync`
- L305-309 `_read_fps`
- L312-317 `_read_msaa`

Uses: —
Used by: GDTest/DisplayOptionBindingTest.gd, GDTest/GraphicsSettingsTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/SettingsPopup.gd
Loads: —

