<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Graphics/GraphicsSettings.gd` — `class_name GraphicsSettings` extends `RefCounted`

`356` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L59 `DISPLAY_MODE_KEYS: Array[String] = [` — The fields that describe the window and the monitor rather than the way they are drawn. Only these four can leave a player looking at a black screen, an off-scr…
- L63 `DEFAULT_FULLSCREEN: bool = false`
- L64 `DEFAULT_DISPLAY_INDEX: int = 0`
- L65 `DEFAULT_RESOLUTION: Vector2i = Vector2i(1280, 720)`
- L66 `DEFAULT_ASPECT: String = ASPECT_WIDE`
- L67 `DEFAULT_WINDOW_RESIZING: bool = true`
- L68 `DEFAULT_VSYNC: String = VSYNC_ON`
- L69 `DEFAULT_FPS_LIMIT: int = FPS_UNLIMITED`
- L70 `DEFAULT_MSAA: String = MSAA_OFF`

State:
- L75 `storage_path: String = DEFAULT_PATH` — Where the record is saved. Injectable so tooling never overwrites a real answer.
- L76 `fullscreen: bool = DEFAULT_FULLSCREEN`
- L77 `display_index: int = DEFAULT_DISPLAY_INDEX`
- L78 `resolution: Vector2i = DEFAULT_RESOLUTION`
- L79 `aspect_ratio: String = DEFAULT_ASPECT`
- L80 `window_resizing: bool = DEFAULT_WINDOW_RESIZING`
- L81 `vsync_mode: String = DEFAULT_VSYNC`
- L82 `fps_limit: int = DEFAULT_FPS_LIMIT`
- L83 `msaa: String = MSAA_OFF`

Public API:
- L96-109 `static resolutions_for(aspect: String) -> Array[Vector2i]` — The windowed resolutions that fit one aspect ratio. The Graphics page renders this list, so a ratio and a resolution can never disagree.
- L122-128 `static is_display_mode_change(before: Dictionary, after: Dictionary, screens: int = 0) -> bool` — True when the two snapshots describe a different window or monitor rather than a different way of drawing the one that is already there. The four keys are exact…
- L133-136 `copy() -> GraphicsSettings` — A detached copy, so a preview can be edited and thrown away without touching the record the scene is holding.
- L140-148 `restore_defaults() -> void` — Puts every option back where it shipped.
- L152-162 `to_dict() -> Dictionary` — A plain snapshot for the Cancel rollback and for the JSON file.
- L167-175 `apply_dict(snapshot: Dictionary) -> void` — Restores a snapshot. A missing or malformed key keeps the current value, so a hand-edited or older file cannot break the window.
- L180-187 `set_aspect(aspect: String) -> void` — Picks an aspect ratio and moves the resolution into its list, so the two can never describe a window that does not exist.
- L191-192 `cycle_vsync(direction: int) -> void` — The VSync stepper's left/right move. Wraps, so a player can never walk off the end.
- L196-197 `cycle_fps(direction: int) -> void` — The frame-cap stepper's left/right move.
- L201-202 `cycle_msaa(direction: int) -> void` — The MSAA stepper's left/right move.
- L206-207 `vsync_title() -> String` — The VSync label the stepper shows.
- L211-214 `fps_title() -> String` — The frame-cap label the stepper shows.
- L218-219 `msaa_title() -> String` — The MSAA label the stepper shows.
- L223-224 `resolution_title() -> String` — The resolution label the dropdown shows.
- L229-236 `load_from_path(path: String = "") -> void` — Loads the record from disk. A missing or corrupt file leaves the defaults in place, so a first launch or a damaged save never blocks the game.
- L240-249 `save_to_path(path: String = "") -> bool` — Saves the record. Returns false when the file cannot be written.

Private:
- L87-89 `_init`
- L254-262 `_nearest_resolution`
- L265-269 `_cycle_string`
- L272-276 `_cycle_int`
- L279-284 `_title_for`
- L287-291 `_read_bool`
- L296-303 `_read_int`
- L308-312 `_mode_value`
- L315-323 `_read_resolution`
- L326-331 `_read_aspect`
- L334-339 `_read_vsync`
- L342-346 `_read_fps`
- L349-354 `_read_msaa`

Uses: —
Used by: Core/Graphics/DisplayModePlan.gd, GDTest/DisplayModePlanTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/GraphicsSettingsTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/DisplayWindowBackend.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/SettingsPopup.gd
Loads: —

