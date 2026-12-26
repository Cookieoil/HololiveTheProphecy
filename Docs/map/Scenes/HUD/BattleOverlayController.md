<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`808` lines · [back to the map](../../../CODEBASE_MAP.md)

> Builds E1–E3 on the left, A1–A3 on the right, manages the tooltip layer, and safely bridges UnitUI hover & wave transitions without freed-instance errors. The r…

Sections: Onready Variables · Safe Instance Lookup & Auto Row Sync · Internal Builders & Signal Handlers

Signals:
- L9 `ally_ultimate_requested(ally: Unit)`

Constants:
- L12 `RAIL_RETREAT_TIME: float = 0.22` — How long the rails take to step off stage when the battle ends.
- L16 `INSPECTION_MAX_DELAY_SEC: float = 0.15` — The longest a passive gameplay callout (an orb, a rolled intent) waits before it opens. Card math is read mid-decision, so the Relaxed interface stop must not s…

Onready:
- L53 `_enemy_rail: VBoxContainer`
- L54 `_ally_rail: VBoxContainer`
- L55 `_tooltip: SkillTooltipPopup`
- L56 `_keyword_stack: KeywordTooltipStack`

State:
- L18 `icon_catalog: CardIconCatalog`
- L19 `tooltip_icon_catalog: TooltipIconCatalog`
- L20 `game_manager: Node`
- L23 `pile_viewer: PileViewerBinding = PileViewerBinding.new()` — The Deck / Discard pile viewer: two top-bar stats that open a read-only card list. The squad's shared grid inventory, opened from the Bag button on the same bar…
- L24 `inventory_panel: InventoryBinding = InventoryBinding.new()`
- L25 `unit_inspector: UnitInspectorBinding = UnitInspectorBinding.new()`
- L29 `scene_root: Node` — The scene whose `EntityOverlay/AlliesRow` and `EnemiesRow` this controller binds to. Left unset it defaults to the scene root that owns this node; a test can in…
- L31 `_inspection: TooltipInspectionState = TooltipInspectionState.new()`
- L32 `_chain: Array[Dictionary] = []`
- L33 `_pending_data: Dictionary = {}`
- L34 `_pending_anchor: Rect2 = Rect2()`
- L35 `_pending_elapsed: float = 0.0`
- L37 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {}`
- L38 `_units_to_ui: Dictionary[Unit, UnitUI] = {}`
- L39 `_current_ally_units: Array[Unit] = []`
- L40 `_current_enemy_units: Array[Unit] = []`
- L42 `_allies_row: Control`
- L43 `_enemies_row: Control`
- L44 `_player_input_enabled: bool = false`
- L45 `_auto_sync_queued: bool = false`
- L46 `_finger_down: bool = false`
- L47 `_pointer: Vector2 = Vector2.ZERO`
- L48 `_pointer_seen: bool = false`
- L49 `_escape_swallowed: bool = false`
- L50 `_anchor_rect: Rect2 = Rect2()`

Public API:
- L222-243 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null, p_status_icon_catalog: StatusIconCatalog = null) -> void`
- L246-262 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L311-318 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L322-334 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L337-348 `clear_enemy_intent_previews() -> void`
- L353-367 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. The caller awaits…
- L371-372 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout, so tooling (the snapshot runner) can render a populated one.
- L376-377 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L381-382 `get_inspection() -> TooltipInspectionState` — The callout's own state: what is open, what is pinned, and where the pointer report left the words.
- L387-394 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it, n…
- L403-417 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L800-801 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L805-806 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L60-68 `_ready`
- L71-82 `_process`
- L85-97 `_update_pointer_surfaces`
- L100-111 `_track_pointer`
- L114-121 `_input`
- L124-135 `_handle_click`
- L138-148 `_click_with_panel_open`
- L151-154 `_top_bar_panel_open`
- L157-170 `_handle_escape`
- L173-184 `_handle_touch`
- L187-193 `_pointer_on_panels`
- L196-197 `_pointer_on_anchor`
- L200-201 `_pointer_on_ally`
- L204-212 `_target_prompt_pending`
- L215-219 `_pin_inspection`
- L265-270 `_live_uis`
- L273-278 `_rebind_uis`
- L281-285 `_units_of`
- L288-307 `_sync_rail`
- L422-430 `_is_live_unit_ui`
- L433-440 `_get_valid_orb`
- L443-459 `_get_valid_unit_ui`
- L462-470 `_same_units_and_valid_orbs`
- L473-487 `_auto_bind_scene_rows`
- L490-491 `_on_row_children_changed`
- L494-497 `_on_wave_or_turn_changed`
- L500-504 `_queue_auto_sync`
- L507-520 `_run_auto_sync`
- L523-528 `_clear_container`
- L536-544 `_wire_tooltip`
- L547-553 `_setup_top_bar_panels`
- L556-563 `_spawn_orb`
- L566-567 `_extract_unit_portrait`
- L570-581 `_bind_unit_ui`
- L583-589 `_get_state`
- L592-603 `_find_intent_for_enemy`
- L606-614 `_on_unit_card_hover_started`
- L617-621 `_on_unit_card_hover_ended`
- L624-632 `_open_ally_kit`
- L635-643 `_open_ally_kit_at`
- L646-653 `_on_unit_intent_hover_started`
- L656-658 `_on_unit_intent_hover_ended`
- L661-672 `_on_orb_hover_started`
- L675-680 `_on_orb_hover_ended`
- L683-686 `_on_orb_activated`
- L689-692 `_on_ultimate_cast`
- L695-705 `_on_game_over`
- L708-715 `_queue_inspection`
- L718-721 `_clear_pending`
- L724-734 `_advance_pending`
- L737-752 `_begin_inspection`
- L755-767 `_open_keyword_card`
- L770-772 `_on_keyword_hover_started`
- L775-776 `_on_keyword_hover_ended`
- L779-782 `_on_keyword_clicked`
- L785-794 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, InventoryBinding, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, StatusIconCatalog, TooltipIconCatalog, TooltipInspectionState, TooltipProfile, Unit, UnitInspectorBinding, UnitPortraitResolver, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

