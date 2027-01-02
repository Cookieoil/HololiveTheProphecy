<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PileViewerBinding.gd` — `class_name PileViewerBinding` extends `RefCounted`

`267` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the Deck / Discard pile viewer from the two top-bar stat widgets. View-only, like every other panel here: it reads `GameState.deck` and `GameState.discard…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L24 `FLAG_NAME: String = "pile_viewer"` — Staged flag that bounds the viewer (Data/json/features.json).
- L28 `LAYER: int = UiLayers.COMBAT_WINDOW` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the telemetry consent gate (35): the viewer is combat…
- L29 `POPUP_NAME: String = "PileViewerPopup"`
- L32 `POPUP_SCENE: PackedScene` — The surface this binding mounts: the viewer's fixed furniture lives in the scene on the shared `Scenes/HUD/HudPanelTheme.tres`, so `PileViewerPopup.gd` keeps th…
- L34 `DECK_STAT_PATH: String` — The two top-bar widgets that open a pile, resolved from the scene root by `setup`.
- L35 `DISCARD_STAT_PATH: String`
- L38 `HOVER_SCALE: float = HoverPopCurve.ICON_HOVER_SCALE` — The scale a stat wears while the pointer is on it or its pile is open, so the top bar answers the pointer with one hover language (HoverPopCurve's two-phase pop…
- L44 `HOVER_TINT: Color = Color(1.25, 1.25, 1.25, 1.0)` — A slight white tint while the stat is up - the same neutral lift the top-bar icon buttons wear under the pointer (BattleScene's ICON_BUTTON_HOVER_TINT). Kept as…

State:
- L49 `popup: PileViewerPopup` — The viewer, exposed so tooling can click the stats with real input and read the list back.
- L50 `layer: CanvasLayer`
- L53 `game_manager: GameManager` — The run whose piles the viewer reads. Set by BattleOverlayController.setup(), which is the moment the battle scene hands its GameManager down.
- L57 `_root: Node`
- L58 `_deck_stat: Control`
- L59 `_discard_stat: Control`
- L60 `_interactive: bool = false`
- L61 `_deck_hovered: bool = false`
- L62 `_discard_hovered: bool = false`
- L63 `_open_tab: String = ""`
- L64 `_deck_tween: Tween`
- L65 `_discard_tween: Tween`

Public API:
- L72-103 `setup(root: Node) -> void` — Wires the viewer to the scene root and to the two widgets that open it.
- L111-117 `open(tab: String) -> bool` — Opens the viewer on `tab`. Returns false when the flag is off or there is no run to read.
- L122-126 `close_if_open() -> bool` — Closes the viewer when it is open. Returns true when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L130-131 `is_open() -> bool` — True while the viewer is on screen.
- L137-142 `refresh(state: GameState) -> void` — Pushes the current piles down and keeps the stat cursor honest. Called on every state change, so a card drawn behind an open viewer lands in the list.

Private:
- L147-154 `_make_clickable`
- L157-171 `_on_stat_gui_input`
- L174-175 `_active`
- L178-190 `_apply_interaction`
- L193-196 `_apply_cursor`
- L199-204 `_watch_pivot`
- L207-210 `_centre_pivot`
- L213-218 `_refresh_lift`
- L221-232 `_fade_stat`
- L235-238 `_state`
- L243-250 `_on_stat_mouse_entered`
- L253-260 `_on_stat_mouse_exited`
- L263-265 `_on_popup_closed`

Uses: FeatureFlags, GameManager, GameState, HoverPopCurve, PileViewerPopup, UiLayers
Used by: GDTest/InventoryModalPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/TopBarHoverPopTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/HUD/PileViewerPopup.tscn

