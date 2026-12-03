<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PileViewerBinding.gd` — `class_name PileViewerBinding` extends `RefCounted`

`291` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the Deck / Discard pile viewer from the two top-bar stat widgets. View-only, like every other panel here: it reads `GameState.deck` and `GameState.discard…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L24 `FLAG_NAME: String = "pile_viewer"` — Staged flag that bounds the viewer (Data/json/features.json).
- L28 `LAYER: int = 24` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the telemetry consent gate (35): the viewer is combat…
- L29 `POPUP_NAME: String = "PileViewerPopup"`
- L33 `HOVER_SCALE: float = 1.06` — The lift a stat wears while the pointer is on it or its pile is open. Same 6% hop a Moxie orb gives under the pointer - the bar has one hover language, and it i…
- L37 `HOVER_TINT: Color = Color(1.12, 1.12, 1.12, 1.0)` — A slight white lift while the stat is up, the way a Moxie orb's rim brightens under the pointer. Neutral on purpose: all three channels rise together, so the ar…
- L39 `HOVER_FADE_TIME: float = 0.09` — How long the lift takes to settle in and out.

State:
- L44 `popup: PileViewerPopup` — The viewer, exposed so tooling can click the stats with real input and read the list back.
- L45 `layer: CanvasLayer`
- L48 `game_manager: GameManager` — The run whose piles the viewer reads. Set by BattleOverlayController.setup(), which is the moment the battle scene hands its GameManager down.
- L52 `_root: Node`
- L53 `_deck_stat: Control`
- L54 `_discard_stat: Control`
- L56 `_interactive: bool = false`
- L57 `_deck_hovered: bool = false`
- L58 `_discard_hovered: bool = false`
- L61 `_open_tab: String = ""`
- L62 `_deck_tween: Tween`
- L63 `_discard_tween: Tween`

Public API:
- L72-101 `setup(root: Node, deck_stat: Control, discard_stat: Control) -> void` — Wires the viewer to the scene root and to the two widgets that open it.
- L109-115 `open(tab: String) -> bool` — Opens the viewer on `tab`. Returns false when the flag is off or there is no run to read.
- L120-124 `close_if_open() -> bool` — Closes the viewer when it is open. Returns true when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L128-129 `is_open() -> bool` — True while the viewer is on screen.
- L135-140 `refresh(state: GameState) -> void` — Pushes the current piles down and keeps the stat cursor honest. Called on every state change, so a card drawn behind an open viewer lands in the list.

Private:
- L148-155 `_make_clickable`
- L158-173 `_on_stat_gui_input`
- L176-177 `_active`
- L183-195 `_apply_interaction`
- L198-201 `_apply_cursor`
- L204-209 `_watch_pivot`
- L212-215 `_centre_pivot`
- L219-224 `_refresh_lift`
- L229-256 `_fade_stat`
- L259-262 `_state`
- L267-274 `_on_stat_mouse_entered`
- L277-284 `_on_stat_mouse_exited`
- L287-289 `_on_popup_closed`

Uses: AccessibilityProfile, FeatureFlags, GameManager, GameState, PileViewerPopup
Used by: GDTest/PileViewerPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: —

