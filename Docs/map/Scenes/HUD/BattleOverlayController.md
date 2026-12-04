<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`826` lines · [back to the map](../../../CODEBASE_MAP.md)

> Builds E1–E3 on the left, A1–A3 on the right, manages the tooltip layer, and safely bridges UnitUI hover & wave transitions without freed-instance errors.

Sections: Safe Instance Lookup & Auto Row Sync · Internal Builders & Signal Handlers

Signals:
- L6 `ally_ultimate_requested(ally: Unit)`

Constants:
- L9 `RAIL_RETREAT_TIME: float = 0.22` — How long the rails take to step off stage when the battle ends.

State:
- L11 `icon_catalog: CardIconCatalog`
- L12 `tooltip_icon_catalog: TooltipIconCatalog`
- L13 `game_manager: Node # GameManager`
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
- L35 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {} # Unit -> MoxieOrbUI`
- L36 `_units_to_ui: Dictionary[Unit, UnitUI] = {}      # Unit -> UnitUI`
- L37 `_current_ally_units: Array[Unit] = []`
- L38 `_current_enemy_units: Array[Unit] = []`
- L40 `_allies_row: Control`
- L41 `_enemies_row: Control`
- L42 `_player_input_enabled: bool = false`
- L43 `_auto_sync_queued: bool = false`
- L44 `_finger_down: bool = false`
- L46 `_pointer: Vector2 = Vector2.ZERO`
- L47 `_pointer_seen: bool = false`
- L48 `_escape_swallowed: bool = false`

Public API:
- L159-176 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L180-195 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L246-253 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L257-269 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L272-283 `clear_enemy_intent_previews() -> void`
- L289-300 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. Awaited by the ca…
- L305-306 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout so tooling (the UI snapshot runner) can render a populated tooltip without synthesising mouse hover.
- L310-311 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L317-323 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it in…
- L332-344 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L818-819 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L823-824 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L51-61 `_ready`
- L65-75 `_process`
- L80-89 `_update_pointer_surfaces`
- L92-103 `_track_pointer`
- L108-120 `_input`
- L123-134 `_handle_escape`
- L138-147 `_handle_touch`
- L150-156 `_pointer_on_panels`
- L199-204 `_live_uis`
- L208-213 `_rebind_uis`
- L216-220 `_units_of`
- L223-242 `_sync_rail`
- L349-357 `_is_live_unit_ui`
- L360-367 `_get_valid_orb`
- L370-386 `_get_valid_unit_ui`
- L389-397 `_same_units_and_valid_orbs`
- L400-415 `_auto_bind_scene_rows`
- L418-419 `_on_row_children_changed`
- L422-423 `_on_wave_or_turn_changed`
- L426-430 `_queue_auto_sync`
- L433-446 `_run_auto_sync`
- L449-454 `_clear_container`
- L462-497 `_build_rails`
- L500-519 `_build_tooltip`
- L522-534 `_setup_pile_viewer`
- L537-544 `_spawn_orb`
- L547-565 `_extract_unit_portrait`
- L568-578 `_find_character_texture_in_node`
- L582-587 `_is_chrome_node`
- L590-597 `_texture_of`
- L600-613 `_animation_frame`
- L617-630 `_sprite_texture`
- L633-636 `_rect_texture`
- L639-650 `_bind_unit_ui`
- L653-659 `_get_state`
- L662-673 `_find_intent_for_enemy`
- L676-685 `_on_unit_card_hover_started`
- L688-692 `_on_unit_card_hover_ended`
- L695-702 `_on_unit_intent_hover_started`
- L705-706 `_on_unit_intent_hover_ended`
- L709-720 `_on_orb_hover_started`
- L723-727 `_on_orb_hover_ended`
- L730-733 `_on_orb_activated`
- L736-739 `_on_ultimate_cast`
- L743-752 `_on_game_over`
- L755-768 `_begin_inspection`
- L772-784 `_open_keyword_card`
- L787-789 `_on_keyword_hover_started`
- L792-793 `_on_keyword_hover_ended`
- L797-801 `_on_keyword_clicked`
- L805-812 `_dismiss_inspection`

Uses: AccessibilityProfile, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, TooltipInspectionState, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

