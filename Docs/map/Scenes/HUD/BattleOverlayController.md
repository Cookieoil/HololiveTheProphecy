<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`901` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L33 `_chain: Array[Dictionary] = []`
- L35 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {}`
- L36 `_units_to_ui: Dictionary[Unit, UnitUI] = {}`
- L37 `_current_ally_units: Array[Unit] = []`
- L38 `_current_enemy_units: Array[Unit] = []`
- L40 `_allies_row: Control`
- L41 `_enemies_row: Control`
- L42 `_player_input_enabled: bool = false`
- L43 `_auto_sync_queued: bool = false`
- L44 `_finger_down: bool = false`
- L45 `_pointer: Vector2 = Vector2.ZERO`
- L46 `_pointer_seen: bool = false`
- L47 `_escape_swallowed: bool = false`
- L48 `_anchor_rect: Rect2 = Rect2()`

Public API:
- L211-229 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L232-248 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L298-305 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L309-321 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L324-335 `clear_enemy_intent_previews() -> void`
- L340-353 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. The caller awaits…
- L357-358 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout, so tooling (the snapshot runner) can render a populated one.
- L362-363 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L367-368 `get_inspection() -> TooltipInspectionState` — The callout's own state: what is open, what is pinned, and where the pointer report left the words.
- L373-379 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it, n…
- L388-399 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L893-894 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L898-899 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L51-60 `_ready`
- L64-74 `_process`
- L79-91 `_update_pointer_surfaces`
- L94-105 `_track_pointer`
- L110-117 `_input`
- L121-129 `_handle_click`
- L132-142 `_click_with_panel_open`
- L145-156 `_handle_escape`
- L159-170 `_handle_touch`
- L173-179 `_pointer_on_panels`
- L182-183 `_pointer_on_anchor`
- L188-189 `_pointer_on_ally`
- L193-201 `_target_prompt_pending`
- L204-208 `_pin_inspection`
- L252-257 `_live_uis`
- L260-265 `_rebind_uis`
- L268-272 `_units_of`
- L275-294 `_sync_rail`
- L404-412 `_is_live_unit_ui`
- L415-422 `_get_valid_orb`
- L425-441 `_get_valid_unit_ui`
- L444-452 `_same_units_and_valid_orbs`
- L455-470 `_auto_bind_scene_rows`
- L473-474 `_on_row_children_changed`
- L477-479 `_on_wave_or_turn_changed`
- L482-486 `_queue_auto_sync`
- L489-502 `_run_auto_sync`
- L505-510 `_clear_container`
- L518-553 `_build_rails`
- L556-575 `_build_tooltip`
- L578-583 `_setup_top_bar_panels`
- L586-593 `_spawn_orb`
- L596-613 `_extract_unit_portrait`
- L616-626 `_find_character_texture_in_node`
- L630-635 `_is_chrome_node`
- L638-645 `_texture_of`
- L648-661 `_animation_frame`
- L665-678 `_sprite_texture`
- L681-684 `_rect_texture`
- L687-701 `_bind_unit_ui`
- L703-709 `_get_state`
- L712-723 `_find_intent_for_enemy`
- L726-735 `_on_unit_card_hover_started`
- L738-742 `_on_unit_card_hover_ended`
- L747-755 `_open_ally_kit`
- L759-767 `_open_ally_kit_at`
- L770-777 `_on_unit_intent_hover_started`
- L780-781 `_on_unit_intent_hover_ended`
- L784-795 `_on_orb_hover_started`
- L798-802 `_on_orb_hover_ended`
- L805-808 `_on_orb_activated`
- L811-814 `_on_ultimate_cast`
- L818-827 `_on_game_over`
- L830-844 `_begin_inspection`
- L848-860 `_open_keyword_card`
- L863-865 `_on_keyword_hover_started`
- L868-869 `_on_keyword_hover_ended`
- L873-876 `_on_keyword_clicked`
- L879-887 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, InventoryBinding, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, TooltipInspectionState, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

