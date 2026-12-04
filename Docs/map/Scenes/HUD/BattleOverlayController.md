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
- L17 `pile_viewer: PileViewerBinding = PileViewerBinding.new()` — The Deck / Discard pile viewer: two top-bar stats that open a read-only card list. Built here rather than in BattleScene, which is already at its size ceiling;…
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
- L208-225 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L229-244 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L294-301 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L305-317 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L320-331 `clear_enemy_intent_previews() -> void`
- L337-348 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. Awaited by the ca…
- L353-354 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout so tooling (the UI snapshot runner) can render a populated tooltip without synthesising mouse hover.
- L358-359 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L365-371 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it in…
- L380-391 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L892-893 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L897-898 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L51-60 `_ready`
- L64-74 `_process`
- L79-91 `_update_pointer_surfaces`
- L94-105 `_track_pointer`
- L110-117 `_input`
- L121-127 `_handle_click`
- L130-140 `_click_with_panel_open`
- L144-155 `_handle_escape`
- L158-167 `_handle_touch`
- L170-176 `_pointer_on_panels`
- L179-180 `_pointer_on_anchor`
- L185-186 `_pointer_on_ally`
- L190-198 `_target_prompt_pending`
- L201-205 `_pin_inspection`
- L248-253 `_live_uis`
- L256-261 `_rebind_uis`
- L264-268 `_units_of`
- L271-290 `_sync_rail`
- L396-404 `_is_live_unit_ui`
- L407-414 `_get_valid_orb`
- L417-433 `_get_valid_unit_ui`
- L436-444 `_same_units_and_valid_orbs`
- L447-462 `_auto_bind_scene_rows`
- L465-466 `_on_row_children_changed`
- L469-471 `_on_wave_or_turn_changed`
- L474-478 `_queue_auto_sync`
- L481-494 `_run_auto_sync`
- L497-502 `_clear_container`
- L510-545 `_build_rails`
- L548-567 `_build_tooltip`
- L570-582 `_setup_pile_viewer`
- L585-592 `_spawn_orb`
- L595-612 `_extract_unit_portrait`
- L615-625 `_find_character_texture_in_node`
- L629-634 `_is_chrome_node`
- L637-644 `_texture_of`
- L647-660 `_animation_frame`
- L664-677 `_sprite_texture`
- L680-683 `_rect_texture`
- L686-700 `_bind_unit_ui`
- L702-708 `_get_state`
- L711-722 `_find_intent_for_enemy`
- L725-734 `_on_unit_card_hover_started`
- L737-741 `_on_unit_card_hover_ended`
- L746-754 `_open_ally_kit`
- L758-766 `_open_ally_kit_at`
- L769-776 `_on_unit_intent_hover_started`
- L779-780 `_on_unit_intent_hover_ended`
- L783-794 `_on_orb_hover_started`
- L797-801 `_on_orb_hover_ended`
- L804-807 `_on_orb_activated`
- L810-813 `_on_ultimate_cast`
- L817-826 `_on_game_over`
- L829-843 `_begin_inspection`
- L847-859 `_open_keyword_card`
- L862-864 `_on_keyword_hover_started`
- L867-868 `_on_keyword_hover_ended`
- L872-875 `_on_keyword_clicked`
- L878-886 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, TooltipInspectionState, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

