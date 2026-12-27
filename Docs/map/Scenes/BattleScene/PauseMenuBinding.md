<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PauseMenuBinding.gd` — `class_name PauseMenuBinding` extends `RefCounted`

`144` lines · [back to the map](../../../CODEBASE_MAP.md)

> The pause menu behind the top bar's Settings icon and the Escape key. Split out of `Scenes/BattleScene/BattleScene.gd` for the same reason the run-save and inve…

Sections: Constants · Public Variables · Private Variables · Public Methods · Signal Handlers

Constants:
- L20 `FLAG_NAME: String = "pause_menu"` — Staged flag this whole path is bounded by (Data/json/features.json). Off, the Settings icon and the settings key go straight to the options window exactly as th…
- L23 `LAYER: int = UiLayers.COMBAT_WINDOW` — Above the HUD and the tester palette, below the options window it opens (25), the result cutscene (30) and the consent gate (35).
- L24 `LAYER_NAME: String = "PauseMenuLayer"`
- L27 `OVERLAY_SCENE: PackedScene` — The surface this binding mounts: the card layout and row chrome live in the scene and the shared `Scenes/HUD/HudPanelTheme.tres`, so `PauseMenuOverlay.gd` only…

State:
- L32 `overlay: PauseMenuOverlay` — The menu itself, exposed so tooling can click the rows a player clicks.
- L33 `layer: CanvasLayer`
- L36 `quit_handler: Callable = Callable()` — Test seam: what "quit" means. Empty quits the running game; a test installs its own so exercising Save and Quit never kills the test runner.
- L40 `_scene: BattleScene`

Public API:
- L45-60 `setup(scene: BattleScene) -> void` — Mounts the menu on its own canvas above the board.
- L64-65 `is_open() -> bool` — True while the menu is on screen.
- L71-77 `is_enabled() -> bool` — True while the staged flag is on for this run. The menu is a player-action surface, so it also stays shut when no battle is running: an overlay over the result…
- L82-86 `open() -> bool` — Opens the menu. Returns false when the flag is off or no battle is running, so a caller can fall back to the route that shipped.
- L90-92 `close() -> void` — Hides the menu.
- L96-100 `toggle() -> void` — Opens the menu when it is closed and closes it when it is open.
- L104-106 `back() -> void` — One Escape press: the Give Up card steps back to the stack and the stack closes the menu.
- L110-118 `quit_game() -> void` — Closes the game. `quit_handler` is the test seam; empty means the real thing.

Private:
- L122-123 `_on_resume_requested`
- L126-130 `_on_settings_requested`
- L133-136 `_on_give_up_confirmed`
- L139-142 `_on_save_and_quit_requested`

Uses: BattleScene, FeatureFlags, GameManager, PauseMenuOverlay, UiLayers
Used by: GDTest/PauseMenuPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: res://Scenes/HUD/PauseMenuOverlay.tscn

