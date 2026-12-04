<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PileViewerBinding.gd` — `class_name PileViewerBinding` extends `RefCounted`

`292` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the Deck / Discard pile viewer from the two top-bar stat widgets. View-only, like every other panel here: it reads `GameState.deck` and `GameState.discard…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L24 `FLAG_NAME: String = "pile_viewer"` — Staged flag that bounds the viewer (Data/json/features.json).
- L28 `LAYER: int = 24` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the telemetry consent gate (35): the viewer is combat…
- L29 `POPUP_NAME: String = "PileViewerPopup"`
- L32 `HOVER_SCALE: float = 1.06` — The lift a stat wears while the pointer is on it or its pile is open. Same 6% hop a Moxie orb gives under the pointer, so the bar has one hover language.
- L38 `HOVER_TINT: Color = Color(1.25, 1.25, 1.25, 1.0)` — A slight white tint while the stat is up - the same neutral lift the top-bar icon buttons wear under the pointer (BattleScene's ICON_BUTTON_HOVER_TINT). Kept as…
- L40 `HOVER_FADE_TIME: float = 0.09` — How long the lift takes to settle in and out.

State:
- L45 `popup: PileViewerPopup` — The viewer, exposed so tooling can click the stats with real input and read the list back.
- L46 `layer: CanvasLayer`
- L49 `game_manager: GameManager` — The run whose piles the viewer reads. Set by BattleOverlayController.setup(), which is the moment the battle scene hands its GameManager down.
- L53 `_root: Node`
- L54 `_deck_stat: Control`
- L55 `_discard_stat: Control`
- L57 `_interactive: bool = false`
- L58 `_deck_hovered: bool = false`
- L59 `_discard_hovered: bool = false`
- L62 `_open_tab: String = ""`
- L63 `_deck_tween: Tween`
- L64 `_discard_tween: Tween`

Public API:
- L73-102 `setup(root: Node, deck_stat: Control, discard_stat: Control) -> void` — Wires the viewer to the scene root and to the two widgets that open it.
- L110-116 `open(tab: String) -> bool` — Opens the viewer on `tab`. Returns false when the flag is off or there is no run to read.
- L121-125 `close_if_open() -> bool` — Closes the viewer when it is open. Returns true when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L129-130 `is_open() -> bool` — True while the viewer is on screen.
- L136-141 `refresh(state: GameState) -> void` — Pushes the current piles down and keeps the stat cursor honest. Called on every state change, so a card drawn behind an open viewer lands in the list.

Private:
- L149-156 `_make_clickable`
- L159-174 `_on_stat_gui_input`
- L177-178 `_active`
- L184-196 `_apply_interaction`
- L199-202 `_apply_cursor`
- L205-210 `_watch_pivot`
- L213-216 `_centre_pivot`
- L220-225 `_refresh_lift`
- L230-257 `_fade_stat`
- L260-263 `_state`
- L268-275 `_on_stat_mouse_entered`
- L278-285 `_on_stat_mouse_exited`
- L288-290 `_on_popup_closed`

Uses: AccessibilityProfile, FeatureFlags, GameManager, GameState, PileViewerPopup
Used by: GDTest/PileViewerPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

