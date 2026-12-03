<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/PileViewerBinding.gd` — `class_name PileViewerBinding` extends `RefCounted`

`290` lines · [back to the map](../../../CODEBASE_MAP.md)

> Opens the Deck / Discard pile viewer from the two top-bar stat widgets. View-only, like every other panel here: it reads `GameState.deck` and `GameState.discard…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L18 `FLAG_NAME: String = "pile_viewer"` — Staged flag that bounds the viewer (Data/json/features.json).
- L22 `LAYER: int = 24` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the telemetry consent gate (35): the viewer is combat…
- L23 `POPUP_NAME: String = "PileViewerPopup"`
- L25 `ICON_NAME: String = "Icon"` — The node inside a stat widget that carries the icon.
- L28 `HIGHLIGHT_TINT: Color = Color(1.45, 1.34, 1.05, 1.0)` — The light a stat wears while the pointer is on it or its pile is open: a warm lift past white, so the tell reads on the bar without repainting its chrome.
- L31 `HIGHLIGHT_ICON_SCALE: float = 1.14` — How much the icon grows under the pointer. Small on purpose: a stat is chrome, and a jump big enough to nudge the bar would be a worse tell than the one it adds…
- L33 `HIGHLIGHT_FADE_TIME: float = 0.09` — Cross-fade into and out of the highlight.

State:
- L38 `popup: PileViewerPopup` — The viewer, exposed so tooling can click the stats with real input and read the list back.
- L39 `layer: CanvasLayer`
- L42 `game_manager: GameManager` — The run whose piles the viewer reads. Set by BattleOverlayController.setup(), which is the moment the battle scene hands its GameManager down.
- L46 `_root: Node`
- L47 `_deck_stat: Control`
- L48 `_discard_stat: Control`
- L49 `_deck_icon: TextureRect`
- L50 `_discard_icon: TextureRect`
- L52 `_interactive: bool = false`
- L53 `_deck_hovered: bool = false`
- L54 `_discard_hovered: bool = false`
- L57 `_open_tab: String = ""`
- L58 `_deck_tween: Tween`
- L59 `_discard_tween: Tween`

Public API:
- L68-97 `setup(root: Node, deck_stat: Control, discard_stat: Control) -> void` — Wires the viewer to the scene root and to the two widgets that open it.
- L105-111 `open(tab: String) -> bool` — Opens the viewer on `tab`. Returns false when the flag is off or there is no run to read.
- L116-120 `close_if_open() -> bool` — Closes the viewer when it is open. Returns true when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L124-125 `is_open() -> bool` — True while the viewer is on screen.
- L131-136 `refresh(state: GameState) -> void` — Pushes the current piles down and keeps the stat cursor honest. Called on every state change, so a card drawn behind an open viewer lands in the list.

Private:
- L144-151 `_make_clickable`
- L154-169 `_on_stat_gui_input`
- L172-173 `_active`
- L179-191 `_apply_interaction`
- L194-197 `_apply_cursor`
- L200-210 `_icon_of`
- L213-216 `_centre_pivot`
- L220-225 `_refresh_highlights`
- L228-255 `_fade_stat`
- L258-261 `_state`
- L266-273 `_on_stat_mouse_entered`
- L276-283 `_on_stat_mouse_exited`
- L286-288 `_on_popup_closed`

Uses: AccessibilityProfile, FeatureFlags, GameManager, GameState, PileViewerPopup
Used by: GDTest/PileViewerPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: —

