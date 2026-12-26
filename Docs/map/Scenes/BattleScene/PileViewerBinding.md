<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PileViewerBinding.gd` — `class_name PileViewerBinding` extends `RefCounted`

`281` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the Deck / Discard pile viewer from the two top-bar stat widgets. View-only, like every other panel here: it reads `GameState.deck` and `GameState.discard…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L24 `FLAG_NAME: String = "pile_viewer"` — Staged flag that bounds the viewer (Data/json/features.json).
- L28 `LAYER: int = UiLayers.COMBAT_WINDOW` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the telemetry consent gate (35): the viewer is combat…
- L29 `POPUP_NAME: String = "PileViewerPopup"`
- L31 `DECK_STAT_PATH: String` — The two top-bar widgets that open a pile, resolved from the scene root by `setup`.
- L32 `DISCARD_STAT_PATH: String`
- L35 `HOVER_SCALE: float = 1.06` — The lift a stat wears while the pointer is on it or its pile is open. Same 6% hop a Moxie orb gives under the pointer, so the bar has one hover language.
- L41 `HOVER_TINT: Color = Color(1.25, 1.25, 1.25, 1.0)` — A slight white tint while the stat is up - the same neutral lift the top-bar icon buttons wear under the pointer (BattleScene's ICON_BUTTON_HOVER_TINT). Kept as…
- L43 `HOVER_FADE_TIME: float = 0.09` — How long the lift takes to settle in and out.

State:
- L48 `popup: PileViewerPopup` — The viewer, exposed so tooling can click the stats with real input and read the list back.
- L49 `layer: CanvasLayer`
- L52 `game_manager: GameManager` — The run whose piles the viewer reads. Set by BattleOverlayController.setup(), which is the moment the battle scene hands its GameManager down.
- L56 `_root: Node`
- L57 `_deck_stat: Control`
- L58 `_discard_stat: Control`
- L59 `_interactive: bool = false`
- L60 `_deck_hovered: bool = false`
- L61 `_discard_hovered: bool = false`
- L62 `_open_tab: String = ""`
- L63 `_deck_tween: Tween`
- L64 `_discard_tween: Tween`

Public API:
- L71-102 `setup(root: Node) -> void` — Wires the viewer to the scene root and to the two widgets that open it.
- L110-116 `open(tab: String) -> bool` — Opens the viewer on `tab`. Returns false when the flag is off or there is no run to read.
- L121-125 `close_if_open() -> bool` — Closes the viewer when it is open. Returns true when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L129-130 `is_open() -> bool` — True while the viewer is on screen.
- L136-141 `refresh(state: GameState) -> void` — Pushes the current piles down and keeps the stat cursor honest. Called on every state change, so a card drawn behind an open viewer lands in the list.

Private:
- L146-153 `_make_clickable`
- L156-170 `_on_stat_gui_input`
- L173-174 `_active`
- L177-189 `_apply_interaction`
- L192-195 `_apply_cursor`
- L198-203 `_watch_pivot`
- L206-209 `_centre_pivot`
- L212-217 `_refresh_lift`
- L220-246 `_fade_stat`
- L249-252 `_state`
- L257-264 `_on_stat_mouse_entered`
- L267-274 `_on_stat_mouse_exited`
- L277-279 `_on_popup_closed`

Uses: AccessibilityProfile, FeatureFlags, GameManager, GameState, PileViewerPopup, UiLayers
Used by: GDTest/InventoryModalPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: —

