<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PileViewerBinding.gd` — `class_name PileViewerBinding` extends `RefCounted`

`281` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the Deck / Discard pile viewer from the two top-bar stat widgets. View-only, like every other panel here: it reads `GameState.deck` and `GameState.discard…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L23 `FLAG_NAME: String = "pile_viewer"` — Staged flag that bounds the viewer (Data/json/features.json).
- L27 `LAYER: int = 24` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the telemetry consent gate (35): the viewer is combat…
- L28 `POPUP_NAME: String = "PileViewerPopup"`
- L32 `HOVER_SCALE: float = 1.06` — The lift a stat wears while the pointer is on it or its pile is open. Same 6% hop a Moxie orb gives under the pointer - the bar has one hover language, and it i…
- L34 `HOVER_FADE_TIME: float = 0.09` — How long the lift takes to settle in and out.

State:
- L39 `popup: PileViewerPopup` — The viewer, exposed so tooling can click the stats with real input and read the list back.
- L40 `layer: CanvasLayer`
- L43 `game_manager: GameManager` — The run whose piles the viewer reads. Set by BattleOverlayController.setup(), which is the moment the battle scene hands its GameManager down.
- L47 `_root: Node`
- L48 `_deck_stat: Control`
- L49 `_discard_stat: Control`
- L51 `_interactive: bool = false`
- L52 `_deck_hovered: bool = false`
- L53 `_discard_hovered: bool = false`
- L56 `_open_tab: String = ""`
- L57 `_deck_tween: Tween`
- L58 `_discard_tween: Tween`

Public API:
- L67-96 `setup(root: Node, deck_stat: Control, discard_stat: Control) -> void` — Wires the viewer to the scene root and to the two widgets that open it.
- L104-110 `open(tab: String) -> bool` — Opens the viewer on `tab`. Returns false when the flag is off or there is no run to read.
- L115-119 `close_if_open() -> bool` — Closes the viewer when it is open. Returns true when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L123-124 `is_open() -> bool` — True while the viewer is on screen.
- L130-135 `refresh(state: GameState) -> void` — Pushes the current piles down and keeps the stat cursor honest. Called on every state change, so a card drawn behind an open viewer lands in the list.

Private:
- L143-150 `_make_clickable`
- L153-168 `_on_stat_gui_input`
- L171-172 `_active`
- L178-190 `_apply_interaction`
- L193-196 `_apply_cursor`
- L199-204 `_watch_pivot`
- L207-210 `_centre_pivot`
- L214-219 `_refresh_lift`
- L224-246 `_fade_stat`
- L249-252 `_state`
- L257-264 `_on_stat_mouse_entered`
- L267-274 `_on_stat_mouse_exited`
- L277-279 `_on_popup_closed`

Uses: AccessibilityProfile, FeatureFlags, GameManager, GameState, PileViewerPopup
Used by: GDTest/PileViewerPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: —

