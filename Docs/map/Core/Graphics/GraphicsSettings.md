<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Graphics/GraphicsSettings.gd` — `class_name GraphicsSettings` extends `RefCounted`

`368` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L67 `DISPLAY_INDEX_PRIMARY: int = -1` — The saved index that means "whichever monitor the OS calls primary". A desktop enumerates its monitors in no useful order - the panel at index 0 is often the on…
- L68 `DEFAULT_DISPLAY_INDEX: int = DISPLAY_INDEX_PRIMARY`
- L69 `DEFAULT_RESOLUTION: Vector2i = Vector2i(1280, 720)`
- L70 `DEFAULT_ASPECT: String = ASPECT_WIDE`
- L71 `DEFAULT_WINDOW_RESIZING: bool = true`
- L72 `DEFAULT_VSYNC: String = VSYNC_ON`
- L73 `DEFAULT_FPS_LIMIT: int = FPS_UNLIMITED`
- L74 `DEFAULT_MSAA: String = MSAA_OFF`

State:
- L79 `storage_path: String = DEFAULT_PATH` — Where the record is saved. Injectable so tooling never overwrites a real answer.
- L80 `fullscreen: bool = DEFAULT_FULLSCREEN`
- L81 `display_index: int = DEFAULT_DISPLAY_INDEX`
- L82 `resolution: Vector2i = DEFAULT_RESOLUTION`
- L83 `aspect_ratio: String = DEFAULT_ASPECT`
- L84 `window_resizing: bool = DEFAULT_WINDOW_RESIZING`
- L85 `vsync_mode: String = DEFAULT_VSYNC`
- L86 `fps_limit: int = DEFAULT_FPS_LIMIT`
- L87 `msaa: String = MSAA_OFF`

Public API:
- L100-113 `static resolutions_for(aspect: String) -> Array[Vector2i]` — The windowed resolutions that fit one aspect ratio. The Graphics page renders this list, so a ratio and a resolution can never disagree.
- L121-128 `static is_display_mode_change(before: Dictionary, after: Dictionary, screens: int = 0, primary_screen: int = 0) -> bool` — True when two snapshots differ in window size, fullscreen, aspect or monitor - the four keys that can leave a player unable to reach the window, so a change to…
- L134-135 `static resolve_display_index(saved: int, primary: int) -> int` — The monitor a saved index really means: a negative one names the monitor the OS calls primary. Static because "is this the same monitor?" is asked about two sna…
- L142-143 `static stored_index(row: int, primary: int) -> int` — The index a dropdown row stores. Picking the row of the primary monitor records `DISPLAY_INDEX_PRIMARY` rather than that monitor's number, so the record keeps m…
- L147-148 `resolved_display_index(primary: int) -> int` — The monitor this record really means. See `resolve_display_index()`.
- L153-156 `copy() -> GraphicsSettings` — A detached copy, so a preview can be edited and thrown away without touching the record the scene is holding.
- L160-168 `restore_defaults() -> void` — Puts every option back where it shipped.
- L172-182 `to_dict() -> Dictionary` — A plain snapshot for the Cancel rollback and for the JSON file.
- L187-195 `apply_dict(snapshot: Dictionary) -> void` — Restores a snapshot. A missing or malformed key keeps the current value, so a hand-edited or older file cannot break the window.
- L200-207 `set_aspect(aspect: String) -> void` — Picks an aspect ratio and moves the resolution into its list, so the two can never describe a window that does not exist.
- L211-212 `cycle_vsync(direction: int) -> void` — The VSync stepper's left/right move. Wraps, so a player can never walk off the end.
- L216-217 `cycle_fps(direction: int) -> void` — The frame-cap stepper's left/right move.
- L221-222 `cycle_msaa(direction: int) -> void` — The MSAA stepper's left/right move.
- L226-227 `vsync_title() -> String` — The VSync label the stepper shows.
- L231-234 `fps_title() -> String` — The frame-cap label the stepper shows.
- L238-239 `msaa_title() -> String` — The MSAA label the stepper shows.
- L243-244 `resolution_title() -> String` — The resolution label the dropdown shows.
- L249-254 `load_from_path(path: String = "") -> void` — Loads the record from disk. A missing or corrupt file leaves the defaults in place, so a first launch or a damaged save never blocks the game.
- L258-260 `save_to_path(path: String = "") -> bool` — Saves the record. Returns false when the file cannot be written.

Private:
- L91-93 `_init`
- L265-273 `_nearest_resolution`
- L276-280 `_cycle_string`
- L283-287 `_cycle_int`
- L290-295 `_title_for`
- L298-302 `_read_bool`
- L305-312 `_read_int`
- L315-324 `_mode_value`
- L327-335 `_read_resolution`
- L338-343 `_read_aspect`
- L346-351 `_read_vsync`
- L354-358 `_read_fps`
- L361-366 `_read_msaa`

Uses: SettingsStorage
Used by: Core/Graphics/DisplayModePlan.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayModePlanTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/GraphicsSettingsTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/TooltipDisciplineTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/DisplayWindowBackend.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/SettingsPopup.gd
Loads: —

