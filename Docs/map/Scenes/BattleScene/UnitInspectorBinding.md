<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/UnitInspectorBinding.gd` — `class_name UnitInspectorBinding` extends `RefCounted`

`312` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the unit inspector: its layer, the panel, the sibling glue cards and the flag. Split out of `Scenes/HUD/BattleOverlayController.gd` for the reason the pile…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods · Signal Handlers

Constants:
- L17 `FLAG_NAME: String = "unit_inspector"` — Staged flag that bounds the panel (Data/json/features.json).
- L20 `LAYER: int = 24` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the consent gate (35): the inspector is combat chrome…
- L21 `POPUP_NAME: String = "UnitInspectorPopup"`
- L22 `STACK_NAME: String = "UnitInspectorKeywordStack"`

State:
- L27 `popup: UnitInspectorPanel` — The panel, exposed so tooling can click its real chips and read the open skill back.
- L29 `keyword_stack: KeywordTooltipStack` — Sibling of the panel on the same layer, so its rects need no coordinate conversion.
- L30 `layer: CanvasLayer`
- L32 `game_manager: GameManager` — The run whose board and intents the panel reads. Set by the controller's `setup()`.
- L35 `portrait_source: Callable` — Resolves a unit widget's portrait; the controller hands its own extractor down, so this half never walks a scene tree it does not own.
- L39 `_root: Node`
- L40 `_tooltip_catalog: TooltipIconCatalog`
- L41 `_chain: Array[Dictionary] = []`

Public API:
- L47-79 `setup(root: Node, card_catalog: CardIconCatalog, tooltip_catalog: TooltipIconCatalog, status_catalog: StatusIconCatalog = null) -> void` — Builds the layer, the panel and the card stack once, under the scene root.
- L86-96 `handle_click(click: InputEventMouseButton, units: Dictionary[Unit, UnitUI]) -> bool` — Routes one board click: true when the frame took it, either by switching to the unit under the pointer or by closing on a click that landed outside it. A click…
- L100-101 `is_active(state: GameState) -> bool` — True while the inspector is the surface a board click should reach.
- L105-116 `open_for(unit: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D]) -> bool` — Opens the panel on `unit`. False when the flag is off, there is no run, or no unit.
- L120-128 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D]) -> void` — Pushes the latest rows and readouts down, keeping the side and the open skill.
- L133-138 `close_if_open() -> bool` — Closes the panel and its cards. True when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L145-166 `open_at(point: Vector2, units: Dictionary[Unit, UnitUI]) -> bool` — A board click at `point`: which live unit on either row it landed on, and only when the engine's own hit test says that unit is what the pointer is on - the sam…
- L170-175 `sync_rows(allies: Array[Unit], enemies: Array[Unit], units: Dictionary[Unit, UnitUI]) -> void` — Pushes the latest rows down while the panel is open, so its readouts follow a hit.
- L179-180 `is_open() -> bool` — True while the panel is on screen.
- L184-186 `refresh_accessibility() -> void` — Repaints the panel from the accessibility profile.
- L190-191 `keyword_stack_for() -> KeywordTooltipStack` — Test seam: read back what a real click on a linked term opened.

Private:
- L196-199 `_state`
- L202-206 `_open_deferred`
- L209-221 `_portraits_of`
- L224-227 `_viewport`
- L230-232 `_dragging`
- L235-237 `_hovered`
- L240-246 `_on_frame`
- L249-256 `_prompt_pending`
- L259-270 `_intents`
- L273-283 `_open_keyword_card`
- L286-290 `_clear_chain`
- L295-296 `_on_popup_closed`
- L299-300 `_on_popup_selection_changed`
- L303-304 `_on_keyword_clicked`
- L307-310 `_on_stack_keyword_clicked`

Uses: AllyKitHitTest, CardIconCatalog, EnemyIntent, FeatureFlags, GameManager, GameState, KeywordGlossary, KeywordTooltipStack, StatusIconCatalog, TooltipIconCatalog, Unit, UnitInspectorPanel, UnitUI
Used by: GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

