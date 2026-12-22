<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`900` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L214-235 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null, p_status_icon_catalog: StatusIconCatalog = null) -> void`
- L238-254 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L303-310 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L314-326 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L329-340 `clear_enemy_intent_previews() -> void`
- L345-359 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. The caller awaits…
- L363-364 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout, so tooling (the snapshot runner) can render a populated one.
- L368-369 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L373-374 `get_inspection() -> TooltipInspectionState` — The callout's own state: what is open, what is pinned, and where the pointer report left the words.
- L379-386 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it, n…
- L395-406 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L892-893 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L897-898 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L50-59 `_ready`
- L62-72 `_process`
- L75-87 `_update_pointer_surfaces`
- L90-101 `_track_pointer`
- L104-111 `_input`
- L114-125 `_handle_click`
- L128-138 `_click_with_panel_open`
- L141-146 `_top_bar_panel_open`
- L149-162 `_handle_escape`
- L165-176 `_handle_touch`
- L179-185 `_pointer_on_panels`
- L188-189 `_pointer_on_anchor`
- L192-193 `_pointer_on_ally`
- L196-204 `_target_prompt_pending`
- L207-211 `_pin_inspection`
- L257-262 `_live_uis`
- L265-270 `_rebind_uis`
- L273-277 `_units_of`
- L280-299 `_sync_rail`
- L411-419 `_is_live_unit_ui`
- L422-429 `_get_valid_orb`
- L432-448 `_get_valid_unit_ui`
- L451-459 `_same_units_and_valid_orbs`
- L462-476 `_auto_bind_scene_rows`
- L479-480 `_on_row_children_changed`
- L483-486 `_on_wave_or_turn_changed`
- L489-493 `_queue_auto_sync`
- L496-509 `_run_auto_sync`
- L512-517 `_clear_container`
- L525-560 `_build_rails`
- L563-582 `_build_tooltip`
- L585-591 `_setup_top_bar_panels`
- L594-601 `_spawn_orb`
- L604-621 `_extract_unit_portrait`
- L624-634 `_find_character_texture_in_node`
- L637-642 `_is_chrome_node`
- L645-652 `_texture_of`
- L655-668 `_animation_frame`
- L671-684 `_sprite_texture`
- L687-690 `_rect_texture`
- L693-706 `_bind_unit_ui`
- L708-714 `_get_state`
- L717-728 `_find_intent_for_enemy`
- L731-739 `_on_unit_card_hover_started`
- L742-746 `_on_unit_card_hover_ended`
- L749-757 `_open_ally_kit`
- L760-768 `_open_ally_kit_at`
- L771-778 `_on_unit_intent_hover_started`
- L781-782 `_on_unit_intent_hover_ended`
- L785-796 `_on_orb_hover_started`
- L799-803 `_on_orb_hover_ended`
- L806-809 `_on_orb_activated`
- L812-815 `_on_ultimate_cast`
- L818-828 `_on_game_over`
- L831-845 `_begin_inspection`
- L848-860 `_open_keyword_card`
- L863-865 `_on_keyword_hover_started`
- L868-869 `_on_keyword_hover_ended`
- L872-875 `_on_keyword_clicked`
- L878-886 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, InventoryBinding, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, StatusIconCatalog, TooltipIconCatalog, TooltipInspectionState, Unit, UnitInspectorBinding, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

