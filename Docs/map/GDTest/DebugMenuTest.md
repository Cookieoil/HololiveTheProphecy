<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DebugMenuTest.gd` — `class_name DebugMenuTest` extends `GdUnitTestSuite`

`875` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the tester debug tools (Debug button -> DebugMenuPopup -> GameManager): - the panel is view-only: it reports readouts, gates its tools while the turn loop…

Sections: Panel (view-only) tests · Header drag (the panel can be moved out of the way) · Card tools (overflow, merge tiers, hand operations) · Resource tools · Unit tools · Wave tools · Build-type gate · Scene wiring
- L27 `class RecordingUI extends GameUI` (members are not indexed)

Constants:
- L14 `GENERAL_DIR: String = "user://_debug_menu_general"` — The General page's two records, pointed at a folder this suite never creates: the loader reads a missing file as the shipped defaults, so the pace or language s…
- L16 `MAX_WAIT_FRAMES: int = 900` — How long the scene's opening fade is given to hand the board over before a test stops waiting.

Public API:
- L150-158 `test_menu_starts_closed_and_toggles() -> void`
- L162-173 `test_panel_chrome_has_square_corners() -> void` — The panel and the hover tooltip slabs are one flat surface: square on all four edges.
- L176-189 `test_close_button_closes_the_menu_and_reports_it() -> void`
- L192-206 `test_gate_locks_every_tool_and_the_close_button_stays_live() -> void`
- L209-217 `test_refresh_flags_an_over_cap_hand() -> void`
- L220-231 `test_refresh_lists_targets_and_keeps_the_selection() -> void`
- L234-256 `test_unit_tool_carries_the_selected_target() -> void`
- L259-271 `test_unit_tool_without_a_target_does_nothing() -> void`
- L276-295 `test_result_preview_tools_emit_their_commands() -> void` — The result cutscene is otherwise only reachable by actually winning or losing, so the panel offers a preview tool for each outcome.
- L300-320 `test_result_previews_live_in_their_own_tab() -> void` — The result previews have their own Screen tab, so they are not buried under the unit tools.
- L327-348 `test_the_density_row_offers_every_advertised_factor() -> void` — The atlas-density row is generated from OVERSAMPLING_TITLES, so a factor that is advertised without a button - or a button whose payload names a different facto…
- L363-383 `test_dragging_the_header_moves_the_panel() -> void`
- L386-396 `test_header_drag_ignores_other_mouse_buttons() -> void`
- L399-404 `test_header_is_a_wired_drag_handle() -> void`
- L407-421 `test_dragging_cannot_push_the_panel_off_screen() -> void`
- L427-435 `test_spawning_ignores_the_hand_cap() -> void`
- L438-455 `test_custom_spawn_builds_each_merge_tier() -> void`
- L458-466 `test_spawned_merged_card_evaporates_instead_of_poisoning_the_deck() -> void`
- L469-477 `test_clearing_the_hand_still_discards_real_deck_cards() -> void`
- L480-488 `test_discard_random_removes_exactly_one_card() -> void`
- L491-503 `test_draw_tools_pull_from_the_deck() -> void`
- L506-521 `test_buff_hand_raises_every_card_and_announces_it() -> void`
- L524-532 `test_hand_tools_on_an_empty_hand_do_not_crash() -> void`
- L538-547 `test_resource_tools_top_up_actions_and_merges() -> void`
- L550-559 `test_hand_cap_stepper_clamps_at_both_ends() -> void`
- L562-568 `test_next_skill_bonus_accumulates() -> void`
- L574-582 `test_fill_moxie_makes_the_ultimate_castable() -> void`
- L585-593 `test_zero_moxie_clears_the_gauge_and_the_used_lock() -> void`
- L596-606 `test_damage_tools_absorb_through_shield_then_hp() -> void`
- L609-619 `test_true_damage_bypasses_the_shield() -> void`
- L622-632 `test_heal_full_restores_the_target_only() -> void`
- L635-645 `test_shield_tools_add_and_clear() -> void`
- L648-655 `test_kill_defeats_only_the_targeted_slot() -> void`
- L658-665 `test_scope_all_hits_both_rows() -> void`
- L668-674 `test_untargeted_command_never_touches_the_enemy_row() -> void`
- L677-688 `test_status_tools_apply_and_clear() -> void`
- L694-700 `test_clear_wave_defeats_every_living_enemy() -> void`
- L703-715 `test_respawn_wave_rebuilds_the_enemy_row() -> void`
- L718-724 `test_reroll_intents_skips_defeated_enemies() -> void`
- L727-739 `test_dice_step_rerolls_with_the_new_dice() -> void`
- L742-748 `test_unknown_command_is_ignored() -> void`
- L756-757 `before_test() -> void` — The engine is in charge by default: the suite must never leave a forced answer behind for another test file to inherit.
- L760-763 `after_test() -> void`
- L768-769 `test_a_debug_build_keeps_the_tools_available() -> void` — The headless run uses the editor binary, so the tools stay available here. If this ever fails, the rest of the suite is running against a release binary.
- L774-786 `test_a_release_build_never_mounts_the_overlay() -> void` — A release export must never mount the overlay, even though the shipped scene file still carries `debug_menu_enabled = true`.
- L791-799 `test_a_release_build_refuses_a_debug_command() -> void` — And a debug action that somehow reaches the turn loop is refused there too: the manager is the authority, not the UI.
- L807-832 `test_battle_scene_mounts_and_toggles_the_debug_menu() -> void` — The battle scene is the only place the toggle button, the hotkey and the panel meet, so this loads the real scene and checks they are actually connected.
- L835-848 `test_battle_scene_locks_the_tools_until_the_player_turn_starts() -> void`
- L853-871 `test_battle_scene_applies_a_tool_through_the_turn_loop() -> void` — _ready() runs the loop up to its first player action, so a tool press goes straight onto the queue and the turn loop applies it for real.

Private:
- L19-23 `_wait_for_player_action`
- L47-48 `_make_skill`
- L51-59 `_make_ally_data`
- L62-66 `_make_enemy_data`
- L69-70 `_make_enemy`
- L73-86 `_make_manager`
- L89-90 `_run`
- L93-106 `_snapshot`
- L109-116 `_targets`
- L119-127 `_find_button`
- L130-138 `_find_tab_container`
- L141-145 `_tab_index`
- L354-360 `_mounted_panel`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, Card, DebugCommandRunner, DebugMenuPopup, EnemyIntent, GameManager, GameState, GameUI, SkillData, UiInteractionDriver, Unit, UnitData
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

