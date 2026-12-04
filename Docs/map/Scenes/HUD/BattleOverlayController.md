<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`878` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L49 `_anchor_rect: Rect2 = Rect2()`

Public API:
- L194-211 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L215-230 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L280-287 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L291-303 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L306-317 `clear_enemy_intent_previews() -> void`
- L323-334 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. Awaited by the ca…
- L339-340 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout so tooling (the UI snapshot runner) can render a populated tooltip without synthesising mouse hover.
- L344-345 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L351-357 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it in…
- L366-377 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover. T…
- L870-871 `dismiss_tooltip() -> void` — Hides the open callout. Tooling and the keyboard routes call this rather than reaching into the popup, so the inspection state can never be left behind by a pan…
- L875-876 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board.

Private:
- L52-61 `_ready`
- L65-75 `_process`
- L80-89 `_update_pointer_surfaces`
- L92-103 `_track_pointer`
- L108-115 `_input`
- L119-131 `_handle_click`
- L135-146 `_handle_escape`
- L150-159 `_handle_touch`
- L162-168 `_pointer_on_panels`
- L171-172 `_pointer_on_anchor`
- L176-184 `_target_prompt_pending`
- L187-191 `_pin_inspection`
- L234-239 `_live_uis`
- L242-247 `_rebind_uis`
- L250-254 `_units_of`
- L257-276 `_sync_rail`
- L382-390 `_is_live_unit_ui`
- L393-400 `_get_valid_orb`
- L403-419 `_get_valid_unit_ui`
- L422-430 `_same_units_and_valid_orbs`
- L433-448 `_auto_bind_scene_rows`
- L451-452 `_on_row_children_changed`
- L455-457 `_on_wave_or_turn_changed`
- L460-464 `_queue_auto_sync`
- L467-480 `_run_auto_sync`
- L483-488 `_clear_container`
- L496-531 `_build_rails`
- L534-553 `_build_tooltip`
- L556-568 `_setup_pile_viewer`
- L571-578 `_spawn_orb`
- L581-598 `_extract_unit_portrait`
- L601-611 `_find_character_texture_in_node`
- L615-620 `_is_chrome_node`
- L623-630 `_texture_of`
- L633-646 `_animation_frame`
- L650-663 `_sprite_texture`
- L666-669 `_rect_texture`
- L672-687 `_bind_unit_ui`
- L689-695 `_get_state`
- L698-709 `_find_intent_for_enemy`
- L712-721 `_on_unit_card_hover_started`
- L724-728 `_on_unit_card_hover_ended`
- L733-740 `_on_ally_hover_started`
- L743-744 `_on_ally_hover_ended`
- L747-754 `_on_unit_intent_hover_started`
- L757-758 `_on_unit_intent_hover_ended`
- L761-772 `_on_orb_hover_started`
- L775-779 `_on_orb_hover_ended`
- L782-785 `_on_orb_activated`
- L788-791 `_on_ultimate_cast`
- L795-804 `_on_game_over`
- L807-821 `_begin_inspection`
- L825-837 `_open_keyword_card`
- L840-842 `_on_keyword_hover_started`
- L845-846 `_on_keyword_hover_ended`
- L850-853 `_on_keyword_clicked`
- L856-864 `_dismiss_inspection`

Uses: AccessibilityProfile, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, TooltipInspectionState, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

