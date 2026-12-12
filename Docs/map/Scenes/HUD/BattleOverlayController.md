<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`877` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L200-218 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L221-236 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L285-292 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L296-308 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L311-322 `clear_enemy_intent_previews() -> void`
- L327-340 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. The caller awaits…
- L344-345 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout, so tooling (the snapshot runner) can render a populated one.
- L349-350 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L354-355 `get_inspection() -> TooltipInspectionState` — The callout's own state: what is open, what is pinned, and where the pointer report left the words.
- L360-366 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it, n…
- L375-386 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L869-870 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L874-875 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L49-58 `_ready`
- L61-71 `_process`
- L74-86 `_update_pointer_surfaces`
- L89-100 `_track_pointer`
- L103-110 `_input`
- L113-121 `_handle_click`
- L124-134 `_click_with_panel_open`
- L137-148 `_handle_escape`
- L151-162 `_handle_touch`
- L165-171 `_pointer_on_panels`
- L174-175 `_pointer_on_anchor`
- L178-179 `_pointer_on_ally`
- L182-190 `_target_prompt_pending`
- L193-197 `_pin_inspection`
- L239-244 `_live_uis`
- L247-252 `_rebind_uis`
- L255-259 `_units_of`
- L262-281 `_sync_rail`
- L391-399 `_is_live_unit_ui`
- L402-409 `_get_valid_orb`
- L412-428 `_get_valid_unit_ui`
- L431-439 `_same_units_and_valid_orbs`
- L442-456 `_auto_bind_scene_rows`
- L459-460 `_on_row_children_changed`
- L463-465 `_on_wave_or_turn_changed`
- L468-472 `_queue_auto_sync`
- L475-488 `_run_auto_sync`
- L491-496 `_clear_container`
- L504-539 `_build_rails`
- L542-561 `_build_tooltip`
- L564-569 `_setup_top_bar_panels`
- L572-579 `_spawn_orb`
- L582-599 `_extract_unit_portrait`
- L602-612 `_find_character_texture_in_node`
- L615-620 `_is_chrome_node`
- L623-630 `_texture_of`
- L633-646 `_animation_frame`
- L649-662 `_sprite_texture`
- L665-668 `_rect_texture`
- L671-684 `_bind_unit_ui`
- L686-692 `_get_state`
- L695-706 `_find_intent_for_enemy`
- L709-717 `_on_unit_card_hover_started`
- L720-724 `_on_unit_card_hover_ended`
- L727-735 `_open_ally_kit`
- L738-746 `_open_ally_kit_at`
- L749-756 `_on_unit_intent_hover_started`
- L759-760 `_on_unit_intent_hover_ended`
- L763-774 `_on_orb_hover_started`
- L777-781 `_on_orb_hover_ended`
- L784-787 `_on_orb_activated`
- L790-793 `_on_ultimate_cast`
- L796-805 `_on_game_over`
- L808-822 `_begin_inspection`
- L825-837 `_open_keyword_card`
- L840-842 `_on_keyword_hover_started`
- L845-846 `_on_keyword_hover_ended`
- L849-852 `_on_keyword_clicked`
- L855-863 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, InventoryBinding, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, TooltipInspectionState, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

