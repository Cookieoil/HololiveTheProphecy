<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`609` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L17 `scene_root: Node` — The scene whose `EntityOverlay/AlliesRow` and `EnemiesRow` this controller binds to. Left unset it defaults to the scene root that owns this node; a test can in…
- L19 `_rail_layer: CanvasLayer`
- L20 `_enemy_rail: VBoxContainer`
- L21 `_ally_rail: VBoxContainer`
- L23 `_tooltip_layer: CanvasLayer`
- L24 `_tooltip: SkillTooltipPopup`
- L26 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {} # Unit -> MoxieOrbUI`
- L27 `_units_to_ui: Dictionary[Unit, UnitUI] = {}      # Unit -> UnitUI`
- L28 `_current_ally_units: Array[Unit] = []`
- L29 `_current_enemy_units: Array[Unit] = []`
- L31 `_allies_row: Control`
- L32 `_enemies_row: Control`
- L33 `_player_input_enabled: bool = false`
- L34 `_auto_sync_queued: bool = false`

Public API:
- L51-64 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L68-80 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L133-140 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L144-156 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L159-170 `clear_enemy_intent_previews() -> void`
- L176-185 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. Awaited by the ca…
- L190-191 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout so tooling (the UI snapshot runner) can render a populated tooltip without synthesising mouse hover.
- L197-203 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it in…
- L208-216 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover.

Private:
- L37-48 `_ready`
- L85-90 `_live_uis`
- L95-100 `_rebind_uis`
- L103-107 `_units_of`
- L110-129 `_sync_rail`
- L221-229 `_is_live_unit_ui`
- L232-239 `_get_valid_orb`
- L242-259 `_get_valid_unit_ui`
- L262-270 `_same_units_and_valid_orbs`
- L273-290 `_auto_bind_scene_rows`
- L293-294 `_on_row_children_changed`
- L297-298 `_on_wave_or_turn_changed`
- L301-305 `_queue_auto_sync`
- L308-321 `_run_auto_sync`
- L324-329 `_clear_container`
- L337-372 `_build_rails`
- L375-383 `_build_tooltip`
- L386-393 `_spawn_orb`
- L396-414 `_extract_unit_portrait`
- L417-427 `_find_character_texture_in_node`
- L433-438 `_is_chrome_node`
- L441-448 `_texture_of`
- L451-464 `_animation_frame`
- L469-482 `_sprite_texture`
- L485-488 `_rect_texture`
- L491-502 `_bind_unit_ui`
- L505-511 `_get_state`
- L514-525 `_find_intent_for_enemy`
- L528-536 `_on_unit_card_hover_started`
- L539-543 `_on_unit_card_hover_ended`
- L546-553 `_on_unit_intent_hover_started`
- L556-557 `_on_unit_intent_hover_ended`
- L560-571 `_on_orb_hover_started`
- L574-578 `_on_orb_hover_ended`
- L581-584 `_on_orb_activated`
- L587-590 `_on_ultimate_cast`
- L596-606 `_on_game_over`

Uses: AccessibilityProfile, Card, CardIconCatalog, EnemyIntent, GameState, MoxieOrbUI, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

