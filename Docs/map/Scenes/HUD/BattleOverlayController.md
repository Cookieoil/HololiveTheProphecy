<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`883` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L21 `scene_root: Node` — The scene whose `EntityOverlay/AlliesRow` and `EnemiesRow` this controller binds to. Left unset it defaults to the scene root that owns this node; a test can in…
- L23 `_rail_layer: CanvasLayer`
- L24 `_enemy_rail: VBoxContainer`
- L25 `_ally_rail: VBoxContainer`
- L27 `_tooltip_layer: CanvasLayer`
- L28 `_tooltip: SkillTooltipPopup`
- L29 `_keyword_stack: KeywordTooltipStack`
- L30 `_inspection: TooltipInspectionState = TooltipInspectionState.new()`
- L31 `_chain: Array[Dictionary] = []`
- L33 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {}`
- L34 `_units_to_ui: Dictionary[Unit, UnitUI] = {}`
- L35 `_current_ally_units: Array[Unit] = []`
- L36 `_current_enemy_units: Array[Unit] = []`
- L38 `_allies_row: Control`
- L39 `_enemies_row: Control`
- L40 `_player_input_enabled: bool = false`
- L41 `_auto_sync_queued: bool = false`
- L42 `_finger_down: bool = false`
- L43 `_pointer: Vector2 = Vector2.ZERO`
- L44 `_pointer_seen: bool = false`
- L45 `_escape_swallowed: bool = false`
- L46 `_anchor_rect: Rect2 = Rect2()`

Public API:
- L206-224 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L227-242 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L291-298 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L302-314 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L317-328 `clear_enemy_intent_previews() -> void`
- L333-346 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. The caller awaits…
- L350-351 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout, so tooling (the snapshot runner) can render a populated one.
- L355-356 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L360-361 `get_inspection() -> TooltipInspectionState` — The callout's own state: what is open, what is pinned, and where the pointer report left the words.
- L366-372 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it, n…
- L381-392 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L875-876 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L880-881 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L49-58 `_ready`
- L61-71 `_process`
- L74-86 `_update_pointer_surfaces`
- L89-100 `_track_pointer`
- L103-110 `_input`
- L113-121 `_handle_click`
- L124-134 `_click_with_panel_open`
- L137-140 `_top_bar_panel_open`
- L143-154 `_handle_escape`
- L157-168 `_handle_touch`
- L171-177 `_pointer_on_panels`
- L180-181 `_pointer_on_anchor`
- L184-185 `_pointer_on_ally`
- L188-196 `_target_prompt_pending`
- L199-203 `_pin_inspection`
- L245-250 `_live_uis`
- L253-258 `_rebind_uis`
- L261-265 `_units_of`
- L268-287 `_sync_rail`
- L397-405 `_is_live_unit_ui`
- L408-415 `_get_valid_orb`
- L418-434 `_get_valid_unit_ui`
- L437-445 `_same_units_and_valid_orbs`
- L448-462 `_auto_bind_scene_rows`
- L465-466 `_on_row_children_changed`
- L469-471 `_on_wave_or_turn_changed`
- L474-478 `_queue_auto_sync`
- L481-494 `_run_auto_sync`
- L497-502 `_clear_container`
- L510-545 `_build_rails`
- L548-567 `_build_tooltip`
- L570-575 `_setup_top_bar_panels`
- L578-585 `_spawn_orb`
- L588-605 `_extract_unit_portrait`
- L608-618 `_find_character_texture_in_node`
- L621-626 `_is_chrome_node`
- L629-636 `_texture_of`
- L639-652 `_animation_frame`
- L655-668 `_sprite_texture`
- L671-674 `_rect_texture`
- L677-690 `_bind_unit_ui`
- L692-698 `_get_state`
- L701-712 `_find_intent_for_enemy`
- L715-723 `_on_unit_card_hover_started`
- L726-730 `_on_unit_card_hover_ended`
- L733-741 `_open_ally_kit`
- L744-752 `_open_ally_kit_at`
- L755-762 `_on_unit_intent_hover_started`
- L765-766 `_on_unit_intent_hover_ended`
- L769-780 `_on_orb_hover_started`
- L783-787 `_on_orb_hover_ended`
- L790-793 `_on_orb_activated`
- L796-799 `_on_ultimate_cast`
- L802-811 `_on_game_over`
- L814-828 `_begin_inspection`
- L831-843 `_open_keyword_card`
- L846-848 `_on_keyword_hover_started`
- L851-852 `_on_keyword_hover_ended`
- L855-858 `_on_keyword_clicked`
- L861-869 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, InventoryBinding, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, TooltipInspectionState, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

