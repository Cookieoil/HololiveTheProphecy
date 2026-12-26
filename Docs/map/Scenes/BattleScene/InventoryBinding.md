<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/InventoryBinding.gd` — `class_name InventoryBinding` extends `RefCounted`

`229` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the shared inventory from a top-bar icon button. The button is built here rather than added to `Scenes/BattleScene/BattleScene.tscn`, so the scene stays t…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L18 `FLAG_NAME: String = "grid_inventory"` — Staged flag that bounds the window (Data/json/features.json).
- L21 `LAYER: int = UiLayers.COMBAT_WINDOW` — Above the HUD (2) and the tester palette (20), the same band the pile viewer sits in, so a window the player opened on purpose still covers it.
- L22 `POPUP_NAME: String = "InventoryPopup"`
- L24 `BUTTON_PARENT_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup"` — Where the button goes: the bar's right group, before the Settings icon.
- L25 `BUTTON_NAME: String = "InventoryButton"`
- L27 `TOOLTIP_OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"` — The board's one hover slab, handed to the window so a piece in the hand can hold it shut.
- L29 `BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)` — The square the bar's three action icons wear, so the inventory is a fourth of the same kind.
- L31 `BUTTON_ICON: Texture2D` — The placeholder logo every top-bar icon draws until the art pass gives each one its own.
- L34 `HOVER_TINT: Color = Color(1.25, 1.25, 1.25, 1.0)` — A slight white tint while the pointer is on the button - the same neutral lift the bar's icon buttons wear.
- L37 `KEY_BUTTON_TOOLTIP: String = "ui.inventory.button.tooltip"` — The tooltip names the inventory and the key that opens it. The key half is filled in from the live binding by the scene, so a rebind never leaves the button cla…
- L38 `SOURCE_BUTTON_TOOLTIP: String`
- L41 `KEY_BUTTON_TOOLTIP_UNBOUND: String = "ui.inventory.button.tooltip.unbound"` — The same slab for a run whose inventory key is unbound: the title line has to survive without a key, because a two-line payload is what the hover overlay is bui…
- L42 `SOURCE_BUTTON_TOOLTIP_UNBOUND: String`

State:
- L47 `popup: InventoryPopup` — The window, exposed so tooling can click the button with real input and read the bag back.
- L48 `layer: CanvasLayer`
- L49 `button: Button`
- L51 `game_manager: GameManager` — The run whose bag the window shows. Set by BattleOverlayController.setup().
- L55 `_root: Node`
- L56 `_hotkey: String = ""`

Public API:
- L62-76 `setup(root: Node) -> void` — Wires the window to the scene root and adds the top-bar button that opens it.
- L82-89 `open() -> bool` — Opens the window for the current run. False when the flag is off, the run is gone or the window is already open.
- L95-98 `toggle() -> void` — Opens the shared inventory when it is closed and closes it when it is open. The Inventory button and the inventory hotkey both land here, so the two routes can…
- L103-107 `close_if_open() -> bool` — Closes the window when it is open. True when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L111-112 `is_open() -> bool` — True while the window is on screen.
- L117-122 `refresh(state: GameState) -> void` — Re-reads the run: pushes the current bag into an open window and turns the button on or off for this run's flag. Called on every state change, so a bag granted…
- L127-129 `set_hotkey_label(hotkey: String) -> void` — Re-titles the button's tooltip from the live binding, so the icon names the key that opens the same window. The scene calls this whenever the bindings change.

Private:
- L133-157 `_build_button`
- L160-176 `_apply_tooltip`
- L179-180 `_active`
- L184-193 `_apply_interaction`
- L196-199 `_state`
- L203-206 `_on_button_pressed`
- L209-214 `_on_button_hovered`
- L217-221 `_on_inventory_changed`
- L224-227 `_on_popup_closed`

Uses: FeatureFlags, GameManager, GameState, HotkeySettings, HudTooltipOverlay, InventoryPopup, TranslationLoader, UiLayers
Used by: GDTest/HudTooltipTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/HUD/BattleOverlayController.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg

