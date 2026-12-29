<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Audio/AudioSettings.gd` — `class_name AudioSettings` extends `RefCounted`

`226` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's mixer settings, plus the maths that turns them into decibels. Pure logic on purpose: nothing here touches AudioServer, so the volume curve, the mut…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L16 `SCHEMA_VERSION: int = 1`
- L17 `DEFAULT_PATH: String = "user://audio_settings.json"`
- L19 `BUS_MASTER: String = "Master"`
- L20 `BUS_MUSIC: String = "Music"`
- L21 `BUS_SFX: String = "SFX"`
- L22 `BUS_VOICE: String = "Voice"`
- L23 `BUS_UI: String = "UI"`
- L26 `ALL_BUSES: Array[String]` — Mixer order, top of the tree first. The settings tab and the AudioServer both walk this list, so a new channel is one entry here plus a bus in the layout.
- L28 `BUS_TITLES: Dictionary = {` — Slider label per bus, as the options window shows it.
- L37 `DEFAULT_VOLUMES: Dictionary = {` — Where each slider starts, normalised. Music sits under the effects and the voices, so a battle's hits stay on top of the soundtrack.
- L46 `SILENT_DB: float = -80.0` — A silent bus is muted rather than turned down: `linear_to_db(0.0)` is -inf, which the AudioServer rejects, so the floor is a finite value.
- L47 `MIN_AUDIBLE: float = 0.0001`
- L48 `PERCENT_MAX: int = 100`

State:
- L54 `storage_path: String = DEFAULT_PATH` — Where this record reads and writes. Every method defaults to it, so a caller can point one instance at a throwaway file without passing the path around.
- L56 `mute_all: bool = false` — Global kill switch: silence every channel without losing the slider positions.
- L58 `mute_when_unfocused: bool = false` — Silence the game while another window has focus.
- L62 `_volumes: Dictionary = {}`
- L63 `_mutes: Dictionary = {}`

Public API:
- L79-83 `static linear_to_bus_db(linear: float) -> float` — Turns a slider position into the decibels the AudioServer wants. `linear_to_db` is the engine's own perceptual curve (20 * log10), so half the travel is -6 dB r…
- L87-88 `get_volume(bus: String) -> float` — Normalised volume of one bus, 0.0 to 1.0.
- L92-95 `set_volume(bus: String, linear: float) -> void` — Sets one bus by normalised volume.
- L99-101 `get_volume_percent(bus: String) -> int` — Slider position of one bus, 0 to 100.
- L105-107 `set_volume_percent(bus: String, percent: int) -> void` — Sets one bus from a slider position.
- L111-112 `is_bus_muted(bus: String) -> bool` — True when this bus is switched off by its own mute button.
- L116-119 `set_bus_muted(bus: String, muted: bool) -> void` — Switches one bus off without moving its slider.
- L125-130 `is_effectively_muted(bus: String, app_focused: bool = true) -> bool` — True when nothing should be heard on this bus right now: the bus is muted, the player switched all sound off, or the window is unfocused and they asked for that…
- L134-137 `effective_db(bus: String, app_focused: bool = true) -> float` — The decibels the AudioServer should hold for this bus right now.
- L141-148 `restore_defaults() -> void` — Puts every slider back where it shipped and clears both global switches.
- L153-164 `to_dict() -> Dictionary` — A plain snapshot of every value, so a caller can hold it while the player experiments and put it back on Cancel.
- L169-185 `apply_dict(data: Dictionary) -> void` — Restores a snapshot taken by `to_dict()`. Missing keys keep the current value, so a file written by an older build still loads.
- L190-195 `load_from_path(path: String = "") -> void` — Re-reads the record from disk. A missing or corrupt file leaves the current values alone, so a bad write can never silence the game.
- L199-201 `save_to_path(path: String = "") -> bool` — Writes the record to disk. Returns true when the file could be written.

Private:
- L67-70 `_init`
- L206-207 `_default_volume`
- L210-220 `_to_float`
- L223-224 `_to_bool`

Uses: JsonCoerce, SettingsStorage
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/TooltipDisciplineTest.gd, Managers/AudioManager.gd, Scenes/HUD/HudValues.gd, Scenes/HUD/SoundTabView.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

