<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/UnitInspectorBinding.gd` — `class_name UnitInspectorBinding` extends `RefCounted`

`390` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the unit inspector: its layer, the panel, the sibling glue cards and the flag. Split out of `Scenes/HUD/BattleOverlayController.gd` for the reason the pile…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods · Signal Handlers

Constants:
- L17 `FLAG_NAME: String = "unit_inspector"` — Staged flag that bounds the panel (Data/json/features.json).
- L20 `LAYER: int = UiLayers.COMBAT_WINDOW` — Above the HUD (2) and the tester palette (20), below the options window (25), the result cutscene (30) and the consent gate (35): the inspector is combat chrome…
- L21 `POPUP_NAME: String = "UnitInspectorPopup"`
- L22 `STACK_NAME: String = "UnitInspectorKeywordStack"`
- L25 `INSPECTOR_SCENE: PackedScene` — The surface this binding mounts: the frame's fixed node tree and its chrome live in the scene and the shared `Scenes/HUD/HudPanelTheme.tres`, so `UnitInspectorP…

State:
- L30 `popup: UnitInspectorPanel` — The panel, exposed so tooling can click its real chips and read the open skill back.
- L32 `keyword_stack: KeywordTooltipStack` — Sibling of the panel on the same layer, so its rects need no coordinate conversion.
- L33 `layer: CanvasLayer`
- L35 `game_manager: GameManager` — The run whose board and intents the panel reads. Set by the controller's `setup()`.
- L38 `portrait_source: Callable` — Resolves a unit widget's portrait; the controller hands its own extractor down, so this half never walks a scene tree it does not own.
- L42 `_root: Node`
- L43 `_tooltip_catalog: TooltipIconCatalog`
- L44 `_chain: Array[Dictionary] = []`
- L45 `_inspected: UnitUI`
- L47 `_chain_pinned: bool = false`

Public API:
- L53-87 `setup(root: Node, card_catalog: CardIconCatalog, tooltip_catalog: TooltipIconCatalog, status_catalog: StatusIconCatalog = null) -> void` — Builds the layer, the panel and the card stack once, under the scene root.
- L94-106 `handle_click(click: InputEventMouseButton, units: Dictionary[Unit, UnitUI]) -> bool` — Routes one board click: true when the frame took it, either by switching to the unit under the pointer or by closing on a click that landed outside it. A click…
- L110-111 `is_active(state: GameState) -> bool` — True while the inspector is the surface a board click should reach.
- L116-128 `open_for(unit: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], anchor: Rect2 = Rect2()) -> bool` — Opens the panel on `unit`, beside the board rect its widget occupies and never over it. False when the flag is off, there is no run, or no unit.
- L132-141 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], anchor: Rect2 = Rect2()) -> void` — Pushes the latest rows and readouts down, keeping the side and the open skill.
- L146-151 `close_if_open() -> bool` — Closes the panel and its cards. True when there was one to close, so the scene can spend an Escape on it instead of passing it on to the board.
- L158-178 `open_at(point: Vector2, units: Dictionary[Unit, UnitUI]) -> bool` — A board click at `point`: which live unit on either row it landed on, and only when the engine's own hit test says that unit is what the pointer is on - the sam…
- L182-188 `sync_rows(allies: Array[Unit], enemies: Array[Unit], units: Dictionary[Unit, UnitUI]) -> void` — Pushes the latest rows down while the panel is open, so its readouts follow a hit.
- L200-201 `is_open() -> bool` — True while the panel is on screen.
- L205-207 `refresh_accessibility() -> void` — Repaints the panel from the accessibility profile.
- L211-212 `keyword_stack_for() -> KeywordTooltipStack` — Test seam: read back what a real click on a linked term opened.
- L216-218 `inspected_unit() -> Unit` — Test seam: the unit whose widget the board is marking as inspected, or null.
- L222-225 `inspected_widget() -> UnitUI` — Test seam: the widget wearing the inspected ring, or null.

Private:
- L191-196 `_sync_inspected`
- L230-233 `_state`
- L236-243 `_open_deferred`
- L247-250 `_inspected_rect`
- L253-258 `_mark_inspected`
- L261-264 `_consume`
- L267-279 `_portraits_of`
- L282-285 `_viewport`
- L288-290 `_dragging`
- L293-295 `_hovered`
- L298-304 `_on_frame`
- L307-314 `_prompt_pending`
- L317-328 `_intents`
- L331-342 `_open_keyword_card`
- L345-350 `_clear_chain`
- L355-357 `_on_popup_closed`
- L360-361 `_on_popup_selection_changed`
- L364-366 `_on_keyword_clicked`
- L370-373 `_on_keyword_hover_started`
- L376-381 `_on_keyword_hover_ended`
- L384-388 `_on_stack_keyword_clicked`

Uses: AllyKitHitTest, CardIconCatalog, EnemyIntent, FeatureFlags, GameManager, GameState, KeywordGlossary, KeywordTooltipStack, StatusIconCatalog, TooltipIconCatalog, UiLayers, Unit, UnitInspectorPanel, UnitUI
Used by: GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/HUD/UnitInspectorPanel.tscn

