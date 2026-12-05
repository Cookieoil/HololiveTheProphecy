<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/InventoryBinding.gd` — `class_name InventoryBinding` extends `RefCounted`

`170` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the shared bag from a top-bar button. The button is built here rather than added to `Scenes/BattleScene/BattleScene.tscn`, so the scene stays the seam eve…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L14 `FLAG_NAME: String = "grid_inventory"` — Staged flag that bounds the window (Data/json/features.json).
- L17 `LAYER: int = 24` — Above the HUD (2) and the tester palette (20), the same band the pile viewer sits in, so a window the player opened on purpose still covers it.
- L18 `POPUP_NAME: String = "InventoryPopup"`
- L20 `BUTTON_PARENT_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup"` — Where the button goes: the bar's right group, before Convert, End Turn and Settings.
- L21 `BUTTON_NAME: String = "InventoryButton"`
- L22 `BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L25 `HOVER_TINT: Color = Color(1.25, 1.25, 1.25, 1.0)` — A slight white tint while the pointer is on the button - the same neutral lift the bar's icon buttons wear.
- L26 `BUTTON_TOOLTIP: String`

State:
- L31 `popup: InventoryPopup` — The window, exposed so tooling can click the button with real input and read the bag back.
- L32 `layer: CanvasLayer`
- L33 `button: Button`
- L35 `game_manager: GameManager` — The run whose bag the window shows. Set by BattleOverlayController.setup().
- L39 `_root: Node`

Public API:
- L45-58 `setup(root: Node) -> void` — Wires the window to the scene root and adds the top-bar button that opens it.
- L64-71 `open() -> bool` — Opens the window for the current run. False when the flag is off, the run is gone or the window is already open.
- L76-80 `close_if_open() -> bool` — Closes the window when it is open. True when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L84-85 `is_open() -> bool` — True while the window is on screen.
- L90-94 `refresh(state: GameState) -> void` — Re-reads the run: pushes the current bag into an open window and turns the button on or off for this run's flag. Called on every state change, so a bag granted…

Private:
- L100-120 `_build_button`
- L123-124 `_active`
- L129-138 `_apply_interaction`
- L141-144 `_state`
- L148-151 `_on_button_pressed`
- L154-157 `_on_button_hovered`
- L160-162 `_on_inventory_changed`
- L165-168 `_on_popup_closed`

Uses: FeatureFlags, GameManager, GameState, InventoryPopup
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

