<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/InventoryBinding.gd` — `class_name InventoryBinding` extends `RefCounted`

`214` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the shared bag from a top-bar button. The button is built here rather than added to `Scenes/BattleScene/BattleScene.tscn`, so the scene stays the seam eve…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L15 `FLAG_NAME: String = "grid_inventory"` — Staged flag that bounds the window (Data/json/features.json).
- L18 `LAYER: int = 24` — Above the HUD (2) and the tester palette (20), the same band the pile viewer sits in, so a window the player opened on purpose still covers it.
- L19 `POPUP_NAME: String = "InventoryPopup"`
- L21 `BUTTON_PARENT_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup"` — Where the button goes: the bar's right group, before Convert, End Turn and Settings.
- L22 `BUTTON_NAME: String = "InventoryButton"`
- L23 `BUTTON_SIZE: Vector2 = Vector2(30.0, 28.0)`
- L24 `BUTTON_TEXT: String = "BAG"`
- L25 `BUTTON_FONT_SIZE: int = 10`
- L28 `HOVER_TINT: Color = Color(1.25, 1.25, 1.25, 1.0)` — A slight white tint while the pointer is on the button - the same neutral lift the bar's icon buttons wear.
- L31 `KEY_BUTTON_TOOLTIP: String = "ui.inventory.button.tooltip"` — The tooltip names the bag and the key that opens it. The key half is filled in from the live binding by the scene, so a rebind never leaves the button claiming…
- L32 `SOURCE_BUTTON_TOOLTIP: String`

State:
- L37 `popup: InventoryPopup` — The window, exposed so tooling can click the button with real input and read the bag back.
- L38 `layer: CanvasLayer`
- L39 `button: Button`
- L41 `game_manager: GameManager` — The run whose bag the window shows. Set by BattleOverlayController.setup().
- L45 `_root: Node`
- L46 `_hotkey: String = ""`

Public API:
- L52-65 `setup(root: Node) -> void` — Wires the window to the scene root and adds the top-bar button that opens it.
- L71-78 `open() -> bool` — Opens the window for the current run. False when the flag is off, the run is gone or the window is already open.
- L83-86 `toggle() -> void` — Opens the shared bag when it is closed and closes it when it is open. The Bag button and the bag hotkey both land here, so the two routes can never disagree abo…
- L91-95 `close_if_open() -> bool` — Closes the window when it is open. True when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L99-100 `is_open() -> bool` — True while the window is on screen.
- L105-110 `refresh(state: GameState) -> void` — Re-reads the run: pushes the current bag into an open window and turns the button on or off for this run's flag. Called on every state change, so a bag granted…
- L115-117 `set_hotkey_label(hotkey: String) -> void` — Re-titles the button's tooltip from the live binding, so the icon names the key that opens the same window. The scene calls this whenever the bindings change.

Private:
- L123-144 `_build_button`
- L147-162 `_apply_tooltip`
- L165-166 `_active`
- L171-180 `_apply_interaction`
- L183-186 `_state`
- L190-193 `_on_button_pressed`
- L196-201 `_on_button_hovered`
- L204-206 `_on_inventory_changed`
- L209-212 `_on_popup_closed`

Uses: FeatureFlags, GameManager, GameState, HotkeySettings, InventoryPopup, TranslationLoader
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/HUD/BattleOverlayController.gd, Tools/PlaytestRunner.gd
Loads: —

