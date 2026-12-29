<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd from the first-party sources. -->
# Game data shapes — Data/json

[back to the codebase map](CODEBASE_MAP.md)
## Every JSON file

| file | shape | entries | per-entry keys |
| --- | --- | --- | --- |
| `Data/json/allies.json` | object | 3 | display_name, is_enemy, max_hp, max_moxie, skill_1, skill_2, ultimate |
| `Data/json/config.json` | object | 11 | — |
| `Data/json/enemies.json` | object | 2 | display_name, is_boss, is_enemy, max_hp, max_moxie, skill_1, skill_2, ultimate |
| `Data/json/features.json` | object | 1 | battle_parallax_stage, battle_speed, battle_stage_motion, canary, chained_keyword_tooltips, combat_hotkeys, controller_support, description, display_accessibility_settings, enabled, general_language_settings, grid_inventory, hook_pipeline, live_translations, named_rng_streams, pause_menu, pile_viewer, rollout_percent, run_save_resume, tooltip_comfort, unit_inspector |
| `Data/json/items.json` | object | 13 | action, amount, cap_percent, cost, damage_dealt_flat, damage_taken_flat, description, display_name, heal_flat, item_effect, op, primary, recipe, scale, scope, secondary, shape, shield_flat, side, status_id, stone_effect, stone_slots, tier, trigger, (+1 more) |
| `Data/json/skills.json` | object | 15 | action, base_categories, card_count, card_mod_type, card_select_mode, condition, condition_threshold, description, display_name, effect_id, effects, fixed_amount, merged_categories, merged_description, merged_mode, negate_condition, order, status_id, store_resolved_value, target_count, target_mode, trigger, value_cap, value_divisor, (+3 more) |
| `Data/json/statuses.json` | object | 2 | count_mode, is_debuff, tick_amount, tick_kind, tick_scale |
| `Data/json/waves.json` | object | 1 | display_name_override, enemies, max_hp_override, unit_id, wave_index |

Top-level keys:
- `Data/json/allies.json`: buff, healer, striker
- `Data/json/config.json`: actions_per_turn, allies, decklist, dice_progression, hand_size, inventory_height, inventory_width, merges_per_turn, starting_items, starting_stash, wave_transition_mode
- `Data/json/enemies.json`: boss_enemy, normal_enemy
- `Data/json/features.json`: flags
- `Data/json/items.json`: banner, buckler, bulwark, choir, damage_stone, gloom_stone, hollow_idol, luck_stone, regen_stone, salve, warblade, warding_clasp, whetstone
- `Data/json/skills.json`: boss_enemy_1, boss_enemy_2, boss_enemy_ult, buff_1, buff_2, buff_ult, healer_1, healer_2, healer_ult, normal_enemy_1, normal_enemy_2, normal_enemy_ult, striker_1, striker_2, striker_ult
- `Data/json/statuses.json`: gloom, regeneration
- `Data/json/waves.json`: waves

