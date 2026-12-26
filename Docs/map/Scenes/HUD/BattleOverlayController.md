<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`896` lines · [back to the map](../../../CODEBASE_MAP.md)

> Builds E1–E3 on the left, A1–A3 on the right, manages the tooltip layer, and safely bridges UnitUI hover & wave transitions without freed-instance errors.

Sections: Safe Instance Lookup & Auto Row Sync · Internal Builders & Signal Handlers

Signals:
- L6 `ally_ultimate_requested(ally: Unit)`

Constants:
- L9 `RAIL_RETREAT_TIME: float = 0.22` — How long the rails take to step off stage when the battle ends.

State:
- L11 `icon_catalog: CardIconCatalog`
- L12 `tooltip_icon_catalog: TooltipIconCatalog`
- L13 `game_manager: Node`
- L16 `pile_viewer: PileViewerBinding = PileViewerBinding.new()` — The Deck / Discard pile viewer: two top-bar stats that open a read-only card list. The squad's shared grid inventory, opened from the Bag button on the same bar…
- L17 `inventory_panel: InventoryBinding = InventoryBinding.new()`
- L18 `unit_inspector: UnitInspectorBinding = UnitInspectorBinding.new()`
- L22 `scene_root: Node` — The scene whose `EntityOverlay/AlliesRow` and `EnemiesRow` this controller binds to. Left unset it defaults to the scene root that owns this node; a test can in…
- L24 `_rail_layer: CanvasLayer`
- L25 `_enemy_rail: VBoxContainer`
- L26 `_ally_rail: VBoxContainer`
- L28 `_tooltip_layer: CanvasLayer`
- L29 `_tooltip: SkillTooltipPopup`
- L30 `_keyword_stack: KeywordTooltipStack`
- L31 `_inspection: TooltipInspectionState = TooltipInspectionState.new()`
- L32 `_chain: Array[Dictionary] = []`
- L34 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {}`
- L35 `_units_to_ui: Dictionary[Unit, UnitUI] = {}`
- L36 `_current_ally_units: Array[Unit] = []`
- L37 `_current_enemy_units: Array[Unit] = []`
- L39 `_allies_row: Control`
- L40 `_enemies_row: Control`
- L41 `_player_input_enabled: bool = false`
- L42 `_auto_sync_queued: bool = false`
- L43 `_finger_down: bool = false`
- L44 `_pointer: Vector2 = Vector2.ZERO`
- L45 `_pointer_seen: bool = false`
- L46 `_escape_swallowed: bool = false`
- L47 `_anchor_rect: Rect2 = Rect2()`

Public API:
- L212-233 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null, p_status_icon_catalog: StatusIconCatalog = null) -> void`
- L236-252 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L301-308 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L312-324 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L327-338 `clear_enemy_intent_previews() -> void`
- L343-357 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. The caller awaits…
- L361-362 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout, so tooling (the snapshot runner) can render a populated one.
- L366-367 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L371-372 `get_inspection() -> TooltipInspectionState` — The callout's own state: what is open, what is pinned, and where the pointer report left the words.
- L377-384 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it, n…
- L393-404 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L888-889 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L893-894 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L50-59 `_ready`
- L62-72 `_process`
- L75-87 `_update_pointer_surfaces`
- L90-101 `_track_pointer`
- L104-111 `_input`
- L114-125 `_handle_click`
- L128-138 `_click_with_panel_open`
- L141-144 `_top_bar_panel_open`
- L147-160 `_handle_escape`
- L163-174 `_handle_touch`
- L177-183 `_pointer_on_panels`
- L186-187 `_pointer_on_anchor`
- L190-191 `_pointer_on_ally`
- L194-202 `_target_prompt_pending`
- L205-209 `_pin_inspection`
- L255-260 `_live_uis`
- L263-268 `_rebind_uis`
- L271-275 `_units_of`
- L278-297 `_sync_rail`
- L409-417 `_is_live_unit_ui`
- L420-427 `_get_valid_orb`
- L430-446 `_get_valid_unit_ui`
- L449-457 `_same_units_and_valid_orbs`
- L460-474 `_auto_bind_scene_rows`
- L477-478 `_on_row_children_changed`
- L481-484 `_on_wave_or_turn_changed`
- L487-491 `_queue_auto_sync`
- L494-507 `_run_auto_sync`
- L510-515 `_clear_container`
- L523-558 `_build_rails`
- L561-580 `_build_tooltip`
- L583-589 `_setup_top_bar_panels`
- L592-599 `_spawn_orb`
- L602-619 `_extract_unit_portrait`
- L622-632 `_find_character_texture_in_node`
- L635-640 `_is_chrome_node`
- L643-650 `_texture_of`
- L653-666 `_animation_frame`
- L669-682 `_sprite_texture`
- L685-688 `_rect_texture`
- L691-702 `_bind_unit_ui`
- L704-710 `_get_state`
- L713-724 `_find_intent_for_enemy`
- L727-735 `_on_unit_card_hover_started`
- L738-742 `_on_unit_card_hover_ended`
- L745-753 `_open_ally_kit`
- L756-764 `_open_ally_kit_at`
- L767-774 `_on_unit_intent_hover_started`
- L777-778 `_on_unit_intent_hover_ended`
- L781-792 `_on_orb_hover_started`
- L795-799 `_on_orb_hover_ended`
- L802-805 `_on_orb_activated`
- L808-811 `_on_ultimate_cast`
- L814-824 `_on_game_over`
- L827-841 `_begin_inspection`
- L844-856 `_open_keyword_card`
- L859-861 `_on_keyword_hover_started`
- L864-865 `_on_keyword_hover_ended`
- L868-871 `_on_keyword_clicked`
- L874-882 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, InventoryBinding, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, StatusIconCatalog, TooltipIconCatalog, TooltipInspectionState, UiLayers, Unit, UnitInspectorBinding, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

