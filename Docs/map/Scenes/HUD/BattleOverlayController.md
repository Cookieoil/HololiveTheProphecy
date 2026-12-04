<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleOverlayController.gd` — `class_name BattleOverlayController` extends `Node`

`690` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L31 `damage_preview: DamagePreviewBinding = DamagePreviewBinding.new()` — What a hovered skill would take off its targets, drawn on the health bars.
- L33 `_orbs_by_unit: Dictionary[Unit, MoxieOrbUI] = {} # Unit -> MoxieOrbUI`
- L34 `_units_to_ui: Dictionary[Unit, UnitUI] = {}      # Unit -> UnitUI`
- L35 `_current_ally_units: Array[Unit] = []`
- L36 `_current_enemy_units: Array[Unit] = []`
- L38 `_allies_row: Control`
- L39 `_enemies_row: Control`
- L40 `_player_input_enabled: bool = false`
- L41 `_auto_sync_queued: bool = false`

Public API:
- L58-76 `setup(p_game_manager: Node, p_icon_catalog: CardIconCatalog, p_tooltip_icon_catalog: TooltipIconCatalog = null) -> void`
- L80-95 `rebuild_for_units(ally_uis: Array[UnitUI], enemy_uis: Array[UnitUI]) -> void` — Call whenever allies or a new enemy wave spawns, passing active UnitUI nodes.
- L148-155 `set_player_turn_interactive(enabled: bool) -> void` — Toggle whether ally Ultimate orbs can be clicked right now (true inside get_player_action).
- L159-171 `sync_enemy_intent_previews() -> void` — Updates enemy orb preview segments from GameManager.current_intents & refreshes Enemy Ult warnings.
- L174-185 `clear_enemy_intent_previews() -> void`
- L191-202 `retreat_for_result() -> void` — The battle is over: the rails are combat chrome, so they step off stage and leave the battlefield - and the result cutscene - alone on screen. Awaited by the ca…
- L207-208 `get_skill_tooltip() -> SkillTooltipPopup` — Exposes the shared skill callout so tooling (the UI snapshot runner) can render a populated tooltip without synthesising mouse hover.
- L212-213 `get_keyword_stack() -> KeywordTooltipStack` — Exposes the chained glossary stack, so a playtest can read back what a real drag opened.
- L219-225 `refresh_accessibility() -> void` — Repaints every widget this controller mounts from the accessibility profile, so a contrast or motion switch in the options window reaches the board behind it in…
- L230-238 `show_ally_ultimate_callout(index: int) -> bool` — Shows the ally Ultimate callout for the unit at `index`, anchored on its orb, and returns true once it was shown. Tooling/test seam: the real path is a hover.
- L687-688 `unit_ui_for(unit: Unit) -> UnitUI` — The live widget drawing `unit`, or null when the unit is off the board. The seam the damage preview reads, so a binding never walks the tree to find a bar.

Private:
- L44-55 `_ready`
- L100-105 `_live_uis`
- L110-115 `_rebind_uis`
- L118-122 `_units_of`
- L125-144 `_sync_rail`
- L243-251 `_is_live_unit_ui`
- L254-261 `_get_valid_orb`
- L264-281 `_get_valid_unit_ui`
- L284-292 `_same_units_and_valid_orbs`
- L295-312 `_auto_bind_scene_rows`
- L315-316 `_on_row_children_changed`
- L319-320 `_on_wave_or_turn_changed`
- L323-327 `_queue_auto_sync`
- L330-343 `_run_auto_sync`
- L346-351 `_clear_container`
- L359-394 `_build_rails`
- L397-410 `_build_tooltip`
- L413-425 `_setup_pile_viewer`
- L428-435 `_spawn_orb`
- L438-456 `_extract_unit_portrait`
- L459-469 `_find_character_texture_in_node`
- L475-480 `_is_chrome_node`
- L483-490 `_texture_of`
- L493-506 `_animation_frame`
- L511-524 `_sprite_texture`
- L527-530 `_rect_texture`
- L533-544 `_bind_unit_ui`
- L547-553 `_get_state`
- L556-567 `_find_intent_for_enemy`
- L570-579 `_on_unit_card_hover_started`
- L582-586 `_on_unit_card_hover_ended`
- L589-597 `_on_unit_intent_hover_started`
- L600-601 `_on_unit_intent_hover_ended`
- L604-616 `_on_orb_hover_started`
- L619-623 `_on_orb_hover_ended`
- L626-629 `_on_orb_activated`
- L632-635 `_on_ultimate_cast`
- L641-651 `_on_game_over`
- L654-658 `_show_callout`
- L661-674 `_show_keywords`
- L677-682 `_hide_callout`

Uses: AccessibilityProfile, Card, CardIconCatalog, DamagePreviewBinding, EnemyIntent, GameManager, GameState, KeywordTooltipStack, MoxieOrbUI, PileViewerBinding, SkillPreviewFormatter, SkillTooltipPopup, TooltipIconCatalog, Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

