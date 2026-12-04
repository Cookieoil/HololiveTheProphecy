<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`898` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L206-223 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L227-242 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L292-299 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L303-315 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L318-329 `clear_enemy_intent_previews() -> void`
- L335-346 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. Awaited by the ca…
- L351-352 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout so tooling (the UI snapshot runner) can render a populated tooltip without synthesising mouse hover.
- L356-357 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L363-369 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it in…
- L378-389 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L890-891 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L895-896 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L51-60 `_ready`
- L64-74 `_process`
- L79-88 `_update_pointer_surfaces`
- L91-102 `_track_pointer`
- L107-114 `_input`
- L119-125 `_handle_click`
- L128-138 `_click_with_panel_open`
- L142-153 `_handle_escape`
- L156-165 `_handle_touch`
- L168-174 `_pointer_on_panels`
- L177-178 `_pointer_on_anchor`
- L183-184 `_pointer_on_ally`
- L188-196 `_target_prompt_pending`
- L199-203 `_pin_inspection`
- L246-251 `_live_uis`
- L254-259 `_rebind_uis`
- L262-266 `_units_of`
- L269-288 `_sync_rail`
- L394-402 `_is_live_unit_ui`
- L405-412 `_get_valid_orb`
- L415-431 `_get_valid_unit_ui`
- L434-442 `_same_units_and_valid_orbs`
- L445-460 `_auto_bind_scene_rows`
- L463-464 `_on_row_children_changed`
- L467-469 `_on_wave_or_turn_changed`
- L472-476 `_queue_auto_sync`
- L479-492 `_run_auto_sync`
- L495-500 `_clear_container`
- L508-543 `_build_rails`
- L546-565 `_build_tooltip`
- L568-580 `_setup_pile_viewer`
- L583-590 `_spawn_orb`
- L593-610 `_extract_unit_portrait`
- L613-623 `_find_character_texture_in_node`
- L627-632 `_is_chrome_node`
- L635-642 `_texture_of`
- L645-658 `_animation_frame`
- L662-675 `_sprite_texture`
- L678-681 `_rect_texture`
- L684-698 `_bind_unit_ui`
- L700-706 `_get_state`
- L709-720 `_find_intent_for_enemy`
- L723-732 `_on_unit_card_hover_started`
- L735-739 `_on_unit_card_hover_ended`
- L744-752 `_open_ally_kit`
- L756-764 `_open_ally_kit_at`
- L767-774 `_on_unit_intent_hover_started`
- L777-778 `_on_unit_intent_hover_ended`
- L781-792 `_on_orb_hover_started`
- L795-799 `_on_orb_hover_ended`
- L802-805 `_on_orb_activated`
- L808-811 `_on_ultimate_cast`
- L815-824 `_on_game_over`
- L827-841 `_begin_inspection`
- L845-857 `_open_keyword_card`
- L860-862 `_on_keyword_hover_started`
- L865-866 `_on_keyword_hover_ended`
- L870-873 `_on_keyword_clicked`
- L876-884 `_dismiss_inspection`

Uses: AccessibilityProfile, AllyKitHitTest, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, TooltipInspectionState, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

