<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/UnitInspectorBinding.gd` — `class_name UnitInspectorBinding` extends `RefCounted`

`387` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the unit inspector: its layer, the panel, the sibling glue cards and the flag. Split out of `Scenes/HUD/BattleOverlayController.gd` for the reason the pile…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods · Signal Handlers

Constants:
- L17 `FLAG_NAME: String = "unit_inspector"` — Staged flag that bounds the panel (Data/json/features.json).
- L20 `LAYER: int = UiLayers.COMBAT_WINDOW` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the consent gate (35): the inspector is combat chrome…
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
- L42 `_inspected: UnitUI`
- L44 `_chain_pinned: bool = false`

Public API:
- L50-84 `setup(root: Node, card_catalog: CardIconCatalog, tooltip_catalog: TooltipIconCatalog, status_catalog: StatusIconCatalog = null) -> void` — Builds the layer, the panel and the card stack once, under the scene root.
- L91-103 `handle_click(click: InputEventMouseButton, units: Dictionary[Unit, UnitUI]) -> bool` — Routes one board click: true when the frame took it, either by switching to the unit under the pointer or by closing on a click that landed outside it. A click…
- L107-108 `is_active(state: GameState) -> bool` — True while the inspector is the surface a board click should reach.
- L113-125 `open_for(unit: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], anchor: Rect2 = Rect2()) -> bool` — Opens the panel on `unit`, beside the board rect its widget occupies and never over it. False when the flag is off, there is no run, or no unit.
- L129-138 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], anchor: Rect2 = Rect2()) -> void` — Pushes the latest rows and readouts down, keeping the side and the open skill.
- L143-148 `close_if_open() -> bool` — Closes the panel and its cards. True when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L155-175 `open_at(point: Vector2, units: Dictionary[Unit, UnitUI]) -> bool` — A board click at `point`: which live unit on either row it landed on, and only when the engine's own hit test says that unit is what the pointer is on - the sam…
- L179-185 `sync_rows(allies: Array[Unit], enemies: Array[Unit], units: Dictionary[Unit, UnitUI]) -> void` — Pushes the latest rows down while the panel is open, so its readouts follow a hit.
- L197-198 `is_open() -> bool` — True while the panel is on screen.
- L202-204 `refresh_accessibility() -> void` — Repaints the panel from the accessibility profile.
- L208-209 `keyword_stack_for() -> KeywordTooltipStack` — Test seam: read back what a real click on a linked term opened.
- L213-215 `inspected_unit() -> Unit` — Test seam: the unit whose widget the board is marking as inspected, or null.
- L219-222 `inspected_widget() -> UnitUI` — Test seam: the widget wearing the inspected ring, or null.

Private:
- L188-193 `_sync_inspected`
- L227-230 `_state`
- L233-240 `_open_deferred`
- L244-247 `_inspected_rect`
- L250-255 `_mark_inspected`
- L258-261 `_consume`
- L264-276 `_portraits_of`
- L279-282 `_viewport`
- L285-287 `_dragging`
- L290-292 `_hovered`
- L295-301 `_on_frame`
- L304-311 `_prompt_pending`
- L314-325 `_intents`
- L328-339 `_open_keyword_card`
- L342-347 `_clear_chain`
- L352-354 `_on_popup_closed`
- L357-358 `_on_popup_selection_changed`
- L361-363 `_on_keyword_clicked`
- L367-370 `_on_keyword_hover_started`
- L373-378 `_on_keyword_hover_ended`
- L381-385 `_on_stack_keyword_clicked`

Uses: AllyKitHitTest, CardIconCatalog, EnemyIntent, FeatureFlags, GameManager, GameState, KeywordGlossary, KeywordTooltipStack, StatusIconCatalog, TooltipIconCatalog, UiLayers, Unit, UnitInspectorPanel, UnitUI
Used by: GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: —

