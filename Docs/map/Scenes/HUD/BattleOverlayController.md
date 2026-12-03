<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`635` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L30 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {} # Unit -> MoxieOrbUI`
- L31 `_units_to_ui: Dictionary[Unit, UnitUI] = {}      # Unit -> UnitUI`
- L32 `_current_ally_units: Array[Unit] = []`
- L33 `_current_enemy_units: Array[Unit] = []`
- L35 `_allies_row: Control`
- L36 `_enemies_row: Control`
- L37 `_player_input_enabled: bool = false`
- L38 `_auto_sync_queued: bool = false`

Public API:
- L55-70 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L74-89 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L142-149 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L153-165 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L168-179 `clear_enemy_intent_previews() -> void`
- L185-196 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. Awaited by the ca…
- L201-202 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout so tooling (the UI snapshot runner) can render a populated tooltip without synthesising mouse hover.
- L208-214 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it in…
- L219-227 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover.

Private:
- L41-52 `_ready`
- L94-99 `_live_uis`
- L104-109 `_rebind_uis`
- L112-116 `_units_of`
- L119-138 `_sync_rail`
- L232-240 `_is_live_unit_ui`
- L243-250 `_get_valid_orb`
- L253-270 `_get_valid_unit_ui`
- L273-281 `_same_units_and_valid_orbs`
- L284-301 `_auto_bind_scene_rows`
- L304-305 `_on_row_children_changed`
- L308-309 `_on_wave_or_turn_changed`
- L312-316 `_queue_auto_sync`
- L319-332 `_run_auto_sync`
- L335-340 `_clear_container`
- L348-383 `_build_rails`
- L386-394 `_build_tooltip`
- L397-409 `_setup_pile_viewer`
- L412-419 `_spawn_orb`
- L422-440 `_extract_unit_portrait`
- L443-453 `_find_character_texture_in_node`
- L459-464 `_is_chrome_node`
- L467-474 `_texture_of`
- L477-490 `_animation_frame`
- L495-508 `_sprite_texture`
- L511-514 `_rect_texture`
- L517-528 `_bind_unit_ui`
- L531-537 `_get_state`
- L540-551 `_find_intent_for_enemy`
- L554-562 `_on_unit_card_hover_started`
- L565-569 `_on_unit_card_hover_ended`
- L572-579 `_on_unit_intent_hover_started`
- L582-583 `_on_unit_intent_hover_ended`
- L586-597 `_on_orb_hover_started`
- L600-604 `_on_orb_hover_ended`
- L607-610 `_on_orb_activated`
- L613-616 `_on_ultimate_cast`
- L622-632 `_on_game_over`

Uses: AccessibilityProfile, Card, CardIconCatalog, EnemyIntent, GameManager, GameState, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

