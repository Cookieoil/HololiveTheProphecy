<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PauseMenuBinding.gd` — `class_name PauseMenuBinding` extends `RefCounted`

`140` lines · [back to the map](../../../CODEBASE_MAP.md)

> The pause menu behind the top bar's Settings icon and the Escape key. Split out of `Scenes/BattleScene/BattleScene.gd` for the same reason the run-save and inve…

Sections: Constants · Public Variables · Private Variables · Public Methods · Signal Handlers

Constants:
- L20 `FLAG_NAME: String = "pause_menu"` — Staged flag this whole path is bounded by (Data/json/features.json). Off, the Settings icon and the settings key go straight to the options window exactly as th…
- L23 `LAYER: int = UiLayers.COMBAT_WINDOW` — Above the HUD and the tester palette, below the options window it opens (25), the result cutscene (30) and the consent gate (35).
- L24 `LAYER_NAME: String = "PauseMenuLayer"`

State:
- L29 `overlay: PauseMenuOverlay` — The menu itself, exposed so tooling can click the rows a player clicks.
- L30 `layer: CanvasLayer`
- L33 `quit_handler: Callable = Callable()` — Test seam: what "quit" means. Empty quits the running game; a test installs its own so exercising Save and Quit never kills the test runner.
- L37 `_scene: BattleScene`

Public API:
- L42-56 `setup(scene: BattleScene) -> void` — Mounts the menu on its own canvas above the board.
- L60-61 `is_open() -> bool` — True while the menu is on screen.
- L67-73 `is_enabled() -> bool` — True while the staged flag is on for this run. The menu is a player-action surface, so it also stays shut when no battle is running: an overlay over the result…
- L78-82 `open() -> bool` — Opens the menu. Returns false when the flag is off or no battle is running, so a caller can fall back to the route that shipped.
- L86-88 `close() -> void` — Hides the menu.
- L92-96 `toggle() -> void` — Opens the menu when it is closed and closes it when it is open.
- L100-102 `back() -> void` — One Escape press: the Give Up card steps back to the stack and the stack closes the menu.
- L106-114 `quit_game() -> void` — Closes the game. `quit_handler` is the test seam; empty means the real thing.

Private:
- L118-119 `_on_resume_requested`
- L122-126 `_on_settings_requested`
- L129-132 `_on_give_up_confirmed`
- L135-138 `_on_save_and_quit_requested`

Uses: BattleScene, FeatureFlags, GameManager, PauseMenuOverlay, UiLayers
Used by: GDTest/PauseMenuPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

