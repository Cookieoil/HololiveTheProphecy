<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DebugMenuTest.gd` — `class_name DebugMenuTest` extends `GdUnitTestSuite`

`856` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the tester debug tools (Debug button -> DebugMenuPopup -> GameManager): - the panel is view-only: it reports readouts, gates its tools while the turn loop…

Sections: Panel (view-only) tests · Header drag (the panel can be moved out of the way) · Card tools (overflow, merge tiers, hand operations) · Resource tools · Unit tools · Wave tools · Build-type gate · Scene wiring
- L13 `class RecordingUI extends GameUI` (members are not indexed)

Public API:
- L141-149 `test_menu_starts_closed_and_toggles() -> void`
- L153-164 `test_panel_chrome_has_square_corners() -> void` — The panel and the hover tooltip slabs are one flat surface: square on all four edges.
- L167-180 `test_close_button_closes_the_menu_and_reports_it() -> void`
- L183-197 `test_gate_locks_every_tool_and_the_close_button_stays_live() -> void`
- L200-208 `test_refresh_flags_an_over_cap_hand() -> void`
- L211-222 `test_refresh_lists_targets_and_keeps_the_selection() -> void`
- L225-247 `test_unit_tool_carries_the_selected_target() -> void`
- L250-262 `test_unit_tool_without_a_target_does_nothing() -> void`
- L267-286 `test_result_preview_tools_emit_their_commands() -> void` — The result cutscene is otherwise only reachable by actually winning or losing, so the panel offers a preview tool for each outcome.
- L291-314 `test_result_previews_live_in_their_own_tab() -> void` — The result previews have their own Screen tab, so they are not buried under the unit tools.
- L333-355 `test_dragging_the_header_moves_the_panel() -> void`
- L358-366 `test_header_drag_ignores_other_mouse_buttons() -> void`
- L369-376 `test_header_is_a_wired_drag_handle() -> void`
- L379-399 `test_dragging_cannot_push_the_panel_off_screen() -> void`
- L405-413 `test_spawning_ignores_the_hand_cap() -> void`
- L416-433 `test_custom_spawn_builds_each_merge_tier() -> void`
- L436-444 `test_spawned_merged_card_evaporates_instead_of_poisoning_the_deck() -> void`
- L447-455 `test_clearing_the_hand_still_discards_real_deck_cards() -> void`
- L458-466 `test_discard_random_removes_exactly_one_card() -> void`
- L469-481 `test_draw_tools_pull_from_the_deck() -> void`
- L484-499 `test_buff_hand_raises_every_card_and_announces_it() -> void`
- L502-510 `test_hand_tools_on_an_empty_hand_do_not_crash() -> void`
- L516-525 `test_resource_tools_top_up_actions_and_merges() -> void`
- L528-537 `test_hand_cap_stepper_clamps_at_both_ends() -> void`
- L540-546 `test_next_skill_bonus_accumulates() -> void`
- L552-560 `test_fill_moxie_makes_the_ultimate_castable() -> void`
- L563-571 `test_zero_moxie_clears_the_gauge_and_the_used_lock() -> void`
- L574-584 `test_damage_tools_absorb_through_shield_then_hp() -> void`
- L587-597 `test_true_damage_bypasses_the_shield() -> void`
- L600-610 `test_heal_full_restores_the_target_only() -> void`
- L613-623 `test_shield_tools_add_and_clear() -> void`
- L626-633 `test_kill_defeats_only_the_targeted_slot() -> void`
- L636-643 `test_scope_all_hits_both_rows() -> void`
- L646-653 `test_untargeted_command_never_touches_the_enemy_row() -> void`
- L656-667 `test_status_tools_apply_and_clear() -> void`
- L673-679 `test_clear_wave_defeats_every_living_enemy() -> void`
- L682-694 `test_respawn_wave_rebuilds_the_enemy_row() -> void`
- L697-703 `test_reroll_intents_skips_defeated_enemies() -> void`
- L706-718 `test_dice_step_rerolls_with_the_new_dice() -> void`
- L721-727 `test_unknown_command_is_ignored() -> void`
- L735-736 `before_test() -> void` — The engine is in charge by default: the suite must never leave a forced answer behind for another test file to inherit.
- L739-740 `after_test() -> void`
- L745-746 `test_a_debug_build_keeps_the_tools_available() -> void` — The headless run uses the editor binary, so the tools stay available here. If this ever fails, the rest of the suite is running against a release binary.
- L751-763 `test_a_release_build_never_mounts_the_overlay() -> void` — A release export must never mount the overlay, even though the shipped scene file still carries `debug_menu_enabled = true`.
- L768-776 `test_a_release_build_refuses_a_debug_command() -> void` — And a debug action that somehow reaches the turn loop is refused there too: the manager is the authority, not the UI.
- L784-812 `test_battle_scene_mounts_and_toggles_the_debug_menu() -> void` — The battle scene is the only place the toggle button, the hotkey and the panel meet, so this loads the real scene and checks they are actually connected.
- L815-829 `test_battle_scene_locks_the_tools_until_the_player_turn_starts() -> void`
- L834-852 `test_battle_scene_applies_a_tool_through_the_turn_loop() -> void` — _ready() runs the loop up to its first player action, so a tool press goes straight onto the queue and the turn loop applies it for real.

Private:
- L33-34 `_make_skill`
- L37-45 `_make_ally_data`
- L48-52 `_make_enemy_data`
- L55-56 `_make_enemy`
- L59-72 `_make_manager`
- L75-76 `_run`
- L79-92 `_snapshot`
- L95-102 `_targets`
- L107-115 `_find_button`
- L119-127 `_find_tab_container`
- L132-136 `_tab_index`
- L320-324 `_press_header`
- L327-330 `_drag_header`

Uses: BattleScene, Card, DebugCommandRunner, DebugMenuPopup, EnemyIntent, GameManager, GameState, GameUI, SkillData, Unit, UnitData
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

