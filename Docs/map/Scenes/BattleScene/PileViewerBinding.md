<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PileViewerBinding.gd` — `class_name PileViewerBinding` extends `RefCounted`

`159` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the Deck / Discard pile viewer from the two top-bar stat widgets. View-only, like every other panel here: it reads `GameState.deck` and `GameState.discard…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L18 `FLAG_NAME: String = "pile_viewer"` — Staged flag that bounds the viewer (Data/json/features.json).
- L22 `LAYER: int = 24` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the telemetry consent gate (35): the viewer is combat…
- L23 `POPUP_NAME: String = "PileViewerPopup"`

State:
- L28 `popup: PileViewerPopup` — The viewer, exposed so tooling can click the stats with real input and read the list back.
- L29 `layer: CanvasLayer`
- L32 `game_manager: GameManager` — The run whose piles the viewer reads. Set by BattleOverlayController.setup(), which is the moment the battle scene hands its GameManager down.
- L36 `_root: Node`
- L37 `_deck_stat: Control`
- L38 `_discard_stat: Control`

Public API:
- L47-65 `setup(root: Node, deck_stat: Control, discard_stat: Control) -> void` — Wires the viewer to the scene root and to the two widgets that open it.
- L73-79 `open(tab: String) -> bool` — Opens the viewer on `tab`. Returns false when the flag is off or there is no run to read.
- L84-88 `close_if_open() -> bool` — Closes the viewer when it is open. Returns true when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L92-93 `is_open() -> bool` — True while the viewer is on screen.
- L99-104 `refresh(state: GameState) -> void` — Pushes the current piles down and keeps the stat cursor honest. Called on every state change, so a card drawn behind an open viewer lands in the list.

Private:
- L112-119 `_make_clickable`
- L122-134 `_on_stat_gui_input`
- L137-138 `_active`
- L141-145 `_apply_interaction`
- L148-151 `_apply_cursor`
- L154-157 `_state`

Uses: FeatureFlags, GameManager, GameState, PileViewerPopup
Used by: GDTest/PileViewerPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

