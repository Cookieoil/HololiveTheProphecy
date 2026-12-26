<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`855` lines · [back to the map](../../../CODEBASE_MAP.md)

> Builds E1–E3 on the left, A1–A3 on the right, manages the tooltip layer, and safely bridges UnitUI hover & wave transitions without freed-instance errors.

Sections: Safe Instance Lookup & Auto Row Sync · Internal Builders & Signal Handlers

Signals:
- L6 `ally_ultimate_requested(ally: Unit)`

Constants:
- L9 `RAIL_RETREAT_TIME: float = 0.22` — How long the rails take to step off stage when the battle ends.
- L13 `INSPECTION_MAX_DELAY_SEC: float = 0.15` — The longest a passive gameplay callout (an orb, a rolled intent) waits before it opens. Card math is read mid-decision, so the Relaxed interface stop must not s…

State:
- L15 `icon_catalog: CardIconCatalog`
- L16 `tooltip_icon_catalog: TooltipIconCatalog`
- L17 `game_manager: Node`
- L20 `pile_viewer: PileViewerBinding = PileViewerBinding.new()` — The Deck / Discard pile viewer: two top-bar stats that open a read-only card list. The squad's shared grid inventory, opened from the Bag button on the same bar…
- L21 `inventory_panel: InventoryBinding = InventoryBinding.new()`
- L22 `unit_inspector: UnitInspectorBinding = UnitInspectorBinding.new()`
- L26 `scene_root: Node` — The scene whose `EntityOverlay/AlliesRow` and `EnemiesRow` this controller binds to. Left unset it defaults to the scene root that owns this node; a test can in…
- L28 `_rail_layer: CanvasLayer`
- L29 `_enemy_rail: VBoxContainer`
- L30 `_ally_rail: VBoxContainer`
- L32 `_tooltip_layer: CanvasLayer`
- L33 `_tooltip: SkillTooltipPopup`
- L34 `_keyword_stack: KeywordTooltipStack`
- L35 `_inspection: TooltipInspectionState = TooltipInspectionState.new()`
- L36 `_chain: Array[Dictionary] = []`
- L37 `_pending_data: Dictionary = {}`
- L38 `_pending_anchor: Rect2 = Rect2()`
- L39 `_pending_elapsed: float = 0.0`
- L41 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {}`
- L42 `_units_to_ui: Dictionary[Unit, UnitUI] = {}`
- L43 `_current_ally_units: Array[Unit] = []`
- L44 `_current_enemy_units: Array[Unit] = []`
- L46 `_allies_row: Control`
- L47 `_enemies_row: Control`
- L48 `_player_input_enabled: bool = false`
- L49 `_auto_sync_queued: bool = false`
- L50 `_finger_down: bool = false`
- L51 `_pointer: Vector2 = Vector2.ZERO`
- L52 `_pointer_seen: bool = false`
- L53 `_escape_swallowed: bool = false`
- L54 `_anchor_rect: Rect2 = Rect2()`

Public API:
- L220-241 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null, p_status_icon_catalog: StatusIconCatalog = null) -> void`
- L244-260 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L309-316 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L320-332 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L335-346 `clear_enemy_intent_previews() -> void`
- L351-365 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. The caller awaits…
- L369-370 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout, so tooling (the snapshot runner) can render a populated one.
- L374-375 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L379-380 `get_inspection() -> TooltipInspectionState` — The callout's own state: what is open, what is pinned, and where the pointer report left the words.
- L385-392 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it, n…
- L401-415 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L847-848 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L852-853 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L57-66 `_ready`
- L69-80 `_process`
- L83-95 `_update_pointer_surfaces`
- L98-109 `_track_pointer`
- L112-119 `_input`
- L122-133 `_handle_click`
- L136-146 `_click_with_panel_open`
- L149-152 `_top_bar_panel_open`
- L155-168 `_handle_escape`
- L171-182 `_handle_touch`
- L185-191 `_pointer_on_panels`
- L194-195 `_pointer_on_anchor`
- L198-199 `_pointer_on_ally`
- L202-210 `_target_prompt_pending`
- L213-217 `_pin_inspection`
- L263-268 `_live_uis`
- L271-276 `_rebind_uis`
- L279-283 `_units_of`
- L286-305 `_sync_rail`
- L420-428 `_is_live_unit_ui`
- L431-438 `_get_valid_orb`
- L441-457 `_get_valid_unit_ui`
- L460-468 `_same_units_and_valid_orbs`
- L471-485 `_auto_bind_scene_rows`
- L488-489 `_on_row_children_changed`
- L492-495 `_on_wave_or_turn_changed`
- L498-502 `_queue_auto_sync`
- L505-518 `_run_auto_sync`
- L521-526 `_clear_container`
- L534-569 `_build_rails`
- L572-591 `_build_tooltip`
- L594-600 `_setup_top_bar_panels`
- L603-610 `_spawn_orb`
- L613-614 `_extract_unit_portrait`
- L617-628 `_bind_unit_ui`
- L630-636 `_get_state`
- L639-650 `_find_intent_for_enemy`
- L653-661 `_on_unit_card_hover_started`
- L664-668 `_on_unit_card_hover_ended`
- L671-679 `_open_ally_kit`
- L682-690 `_open_ally_kit_at`
- L693-700 `_on_unit_intent_hover_started`
- L703-705 `_on_unit_intent_hover_ended`
- L708-719 `_on_orb_hover_started`
- L722-727 `_on_orb_hover_ended`
- L730-733 `_on_orb_activated`
- L736-739 `_on_ultimate_cast`
- L742-752 `_on_game_over`
- L755-762 `_queue_inspection`
- L765-768 `_clear_pending`
- L771-781 `_advance_pending`
- L784-799 `_begin_inspection`
- L802-814 `_open_keyword_card`
- L817-819 `_on_keyword_hover_started`
- L822-823 `_on_keyword_hover_ended`
- L826-829 `_on_keyword_clicked`
- L832-841 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, InventoryBinding, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, StatusIconCatalog, TooltipIconCatalog, TooltipInspectionState, TooltipProfile, Unit, UnitInspectorBinding, UnitPortraitResolver, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

