<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/UnitInspectorBinding.gd` — `class_name UnitInspectorBinding` extends `RefCounted`

`278` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L47-78 `setup(root: Node, card_catalog: CardIconCatalog, tooltip_catalog: TooltipIconCatalog, status_catalog: StatusIconCatalog = null) -> void` — Builds the layer, the panel and the card stack once, under the scene root.
- L82-83 `is_active(state: GameState) -> bool` — True while the inspector is the surface a board click should reach.
- L87-98 `open_for(unit: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D]) -> bool` — Opens the panel on `unit`. False when the flag is off, there is no run, or no unit.
- L102-110 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D]) -> void` — Pushes the latest rows and readouts down, keeping the side and the open skill.
- L115-120 `close_if_open() -> bool` — Closes the panel and its cards. True when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L127-145 `open_at(point: Vector2, units: Dictionary[Unit, UnitUI]) -> bool` — A board click at `point`: which live unit on either row it landed on, and only when the engine's own hit test says that unit is what the pointer is on - the sam…
- L149-154 `sync_rows(allies: Array[Unit], enemies: Array[Unit], units: Dictionary[Unit, UnitUI]) -> void` — Pushes the latest rows down while the panel is open, so its readouts follow a hit.
- L158-159 `is_open() -> bool` — True while the panel is on screen.
- L163-165 `refresh_accessibility() -> void` — Repaints the panel from the accessibility profile.
- L169-170 `keyword_stack_for() -> KeywordTooltipStack` — Test seam: read back what a real click on a linked term opened.

Private:
- L175-178 `_state`
- L181-185 `_open_deferred`
- L188-200 `_portraits_of`
- L203-206 `_viewport`
- L209-211 `_dragging`
- L214-216 `_hovered`
- L219-226 `_prompt_pending`
- L229-240 `_intents`
- L243-253 `_open_keyword_card`
- L256-260 `_clear_chain`
- L265-266 `_on_popup_closed`
- L269-270 `_on_keyword_clicked`
- L273-276 `_on_stack_keyword_clicked`

Uses: AllyKitHitTest, CardIconCatalog, EnemyIntent, FeatureFlags, GameManager, GameState, KeywordGlossary, KeywordTooltipStack, StatusIconCatalog, TooltipIconCatalog, Unit, UnitInspectorPanel, UnitUI
Used by: GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

