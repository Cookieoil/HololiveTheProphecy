<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/ControllerOptionBinding.gd` — `class_name ControllerOptionBinding` extends `RefCounted`

`144` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the controller half of the options window: the ControllerSettings record, the Steam Input status, the Controller page's requests, and the pad controller's…

Sections: Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

State:
- L18 `settings: ControllerSettings` — The player's gamepad bindings and the on/off switch.
- L20 `steam_status: Dictionary = {}` — What Steam is doing to the pad, as Core/Input/SteamInputDetector.gd reports it.
- L22 `input: BattleControllerInput` — The pad's route into the turn loop.
- L26 `_scene: BattleScene`
- L27 `_snapshot: Dictionary = {}`
- L28 `_steam_override: int = -1`

Public API:
- L34-48 `setup(scene: BattleScene, path_override: String, steam_override: int) -> void` — Wires the binding to its scene, loads the record from `path_override` (or the real `user://` path) and connects the Controller page's three requests.
- L54-60 `active() -> bool` — True when a pad press should reach the board: the staged flag is on for this run and the player has not switched the controller off.
- L65-67 `open() -> void` — The options window just opened: remember the bindings so Cancel can put them back and push them into the page.
- L72-78 `refresh() -> void` — Re-reads the Steam status and repaints the page. Called on open, after every edit and after Restore Defaults, so the two halves of the page never disagree.
- L82-83 `save() -> void` — Apply: keep every binding the player just made.
- L87-92 `restore() -> void` — Cancel: put every binding back the way it was when the window opened.
- L96-98 `restore_defaults() -> void` — Restore Defaults: the shipped bindings, the shipping deadzone and the switch on.
- L102-105 `handle_event(event: InputEvent) -> bool` — Routes one pad event into the board. Returns true when the pad consumed it.
- L110-111 `clear_selection() -> void` — Drops the pad's cursor and any carried card, the same way a finished action drops the keyboard's.

Private:
- L115-120 `_state`
- L124-128 `_on_enabled_toggled`
- L131-133 `_on_bound`
- L136-142 `_on_steam_configurator`

Uses: BattleControllerInput, BattleScene, ControllerSettings, FeatureFlags, GameState, SettingsPopup, SteamInputDetector
Used by: Scenes/BattleScene/BattleScene.gd
Loads: —

