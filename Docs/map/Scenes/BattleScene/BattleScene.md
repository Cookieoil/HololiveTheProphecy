<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.gd` — `class_name BattleScene` extends `GameUI`

`871` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends GameUI, 2 signal(s), 14 export(s), 67 function(s)

Sections: GameUI Overrides · Helpers & Interaction Handlers · Settings Menu · Debug Menu · Battle Result · Telemetry Consent

Signals:
- L97 `action_decided(action_dict: Dictionary)`
- L98 `unit_selected_for_target(unit: Unit)`

Constants:
- L101 `INTENT_STAGGER: float = 0.08` — seconds between each enemy's intent appearing
- L105 `HOTKEY_FLAG: String = "combat_hotkeys"` — Staged feature flag that bounds the combat hotkeys (Core/FeatureFlags.gd). Off for a run that is not in the canary, so the control path is untouched and rollbac…
- L109 `ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — The two top-bar action buttons draw no button chrome (see BattleScene.tscn), so hovering brightens their icon a little instead, the same cue the ultimate orbs g…

Exports:
- L4 `icon_catalog: CardIconCatalog`
- L5 `status_icon_catalog: StatusIconCatalog`
- L6 `tooltip_icon_catalog: TooltipIconCatalog`
- L8 `sound_bank: SoundBank` — Moment id -> cue, so a designer can author sounds without touching code.
- L9 `unit_ui_scene: PackedScene`
- L10 `turn_dice_progression: Array[int] = []`
- L13 `debug_menu_enabled: bool = true` — Tester tools (the Debug button + F1). Turn off for a build that must not show them. A release export hides them regardless of this flag — see `_debug_tools_allo…
- L16 `victory_icon: Texture2D` — Emblems for the end-of-battle cutscene. Placeholder art until the hand-drawn icons land; the overlay shows them framed above the VICTORY / DEFEAT banner.
- L17 `defeat_icon: Texture2D`
- L20 `fixed_seed_override: int = 0` — Pins the run seed for replay tooling: the dealt hand, the rolls and the enemy intents become identical on every machine. 0 keeps the normal random seed.
- L24 `consent_path_override: String = ""` — Points the telemetry disclosure at a throwaway file instead of the player's real `user://` answer. Set by the UI snapshot runner so a capture never overwrites t…
- L28 `audio_settings_path_override: String = ""` — Points the audio mix at a throwaway file instead of the player's real `user://` answer. Set by the UI snapshot runner so a capture never overwrites the develope…
- L32 `hotkey_settings_path_override: String = ""` — Points the keyboard bindings at a throwaway file instead of the player's real `user://` answer. Set by the tooling runners so a capture or a playtest never over…
- L35 `flag_overrides: Dictionary = {}` — Tester/tooling seam: forces staged flags on or off for this battle, on top of the rollout in features.json (see Core/FeatureFlags.gd). Empty in a normal run.

Onready:
- L37 `hand_bar: HandBar`
- L38 `allies_container: HBoxContainer`
- L39 `enemies_container: HBoxContainer`
- L41 `battle_overlay: BattleOverlayController`
- L43 `wave_value_label: Label`
- L44 `dice_value_label: Label`
- L45 `actions_value_label: Label`
- L46 `merges_value_label: Label`
- L47 `deck_value_label: Label`
- L48 `discard_value_label: Label`
- L49 `convert_button: Button`
- L50 `end_turn_button: Button`
- L51 `settings_button: Button`
- L52 `log_label: RichTextLabel`
- L54 `debug_layer: CanvasLayer`
- L55 `debug_button: Button`

State:
- L57 `game_manager: GameManager`
- L59 `debug_menu: DebugMenuPopup` — Tester overlay, built in code and mounted on `debug_layer`.
- L61 `result_overlay: BattleResultOverlay` — End-of-battle cutscene, built in code and mounted on its own top layer.
- L62 `result_layer: CanvasLayer`
- L66 `result_back_buffer: BackBufferCopy` — Copies the rendered battle into the back buffer, so the cutscene's backdrop shader can grade what is behind it (a CanvasItem screen texture needs a BackBufferCo…
- L69 `consent_popup: TelemetryConsentPopup` — First-launch telemetry disclosure, built in code and mounted on its own top layer so it owns the screen until the player answers.
- L70 `consent_layer: CanvasLayer`
- L73 `telemetry_uploader: TelemetryUploader` — Background uploader for the telemetry outbox (Stage 2). Does nothing until `telemetry/endpoint` is configured in project settings.
- L75 `audio_manager: AudioManager` — Owns the mixer: applies the player's settings and plays cues from the bank.
- L78 `hotkey_settings: HotkeySettings` — The player's keyboard bindings, plus the quick-cast rules. Loaded from a throwaway file when `hotkey_settings_path_override` is set.
- L81 `hotkeys: BattleHotkeyController` — Turns a key press into a battle decision. The only path a keybind takes, so a hotkey is validated by the same turn loop as a mouse click.
- L84 `settings_popup: SettingsPopup` — The options window, built in code and mounted on its own layer (25): above the HUD and the debug palette, below the result cutscene and the consent gate.
- L85 `settings_layer: CanvasLayer`
- L86 `_settings_snapshot: Dictionary = {}`
- L87 `_settings_hotkey_snapshot: Dictionary = {}`
- L91 `target_candidates: Array[Unit] = []` — The units a pending `ask_pick_targets()` prompt is offering, empty when no prompt is open. Read by BattleHotkeyController so a prompt can be answered by pressin…
- L94 `_awaiting_player_action: bool = false`
- L95 `_intent_cache: Dictionary[Unit, Dictionary] = {}`

Public API:
- L166-168 `on_card_played(card: Card, state: GameState) -> void`
- L174-176 `on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void` — Two cards in hand were fused into `result`: the hand plays the merge (the two cards drift into each other from where they were dropped, fold closed, and the mer…
- L181-182 `flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void` — Cards the game selected without asking (auto_top_n / auto_highest) get a short highlight so the player can see what was picked for them. `hostile` is set when a…
- L187-199 `show_battle_result(victory: bool) -> void` — End of battle: the turn loop is parked, so every player control is locked and the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so th…
- L204-209 `play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own actions, lower for chained enemy turns that overlap their animations (see Ga…
- L211-214 `play_unit_ultimate(unit: Unit) -> void`
- L216-224 `show_message(msg: String) -> void`
- L227-234 `show_game_state(state: GameState) -> void`
- L237-241 `show_hand_and_resources(state: GameState) -> void`
- L264-276 `show_enemy_intents(intents: Array[EnemyIntent]) -> void`
- L279-283 `clear_unit_intent(unit: Unit) -> void`
- L310-331 `get_player_action(state: GameState) -> Dictionary`
- L334-359 `ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]`
- L362-390 `ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]`
- L491-497 `open_settings() -> void` — Opens the options window with the current mix, exactly as the top-bar icon does. Tooling seam: the UI snapshot runner captures it without synthesising a click.
- L503-504 `toggle_settings() -> void` — Opens the options window when it is closed and cancels out of it when it is open. The settings hotkey and the top-bar icon both land here, so the two routes can…
- L509-510 `is_awaiting_player_action() -> bool` — True only while GameManager is parked on the player-action queue: the one window in which the keyboard may submit an action.

Private:
- L111-161 `_ready`
- L244-254 `_update_top_bar`
- L259-261 `_setup_icon_button_hover`
- L286-290 `_apply_cached_intents`
- L293-305 `_apply_intent_to`
- L395-400 `_on_merge_requested`
- L403-408 `_on_card_dropped_on_unit`
- L411-412 `_on_unit_clicked`
- L418-419 `_on_ally_ultimate_requested`
- L423-432 `_sync_overlay_units`
- L435-439 `_highlight_target_candidates`
- L442-449 `_get_unit_ui`
- L452-483 `_sync_unit_row`
- L513-519 `_setup_hotkeys`
- L522-526 `_combat_hotkeys_active`
- L529-535 `_setup_audio`
- L538-560 `_setup_settings_menu`
- L563-564 `_settings_open`
- L567-573 `_on_settings_button_pressed`
- L576-578 `_on_settings_volume_changed`
- L581-583 `_on_settings_bus_mute_toggled`
- L586-588 `_on_settings_mute_all_toggled`
- L591-593 `_on_settings_mute_unfocused_toggled`
- L596-601 `_on_settings_restore_defaults`
- L604-608 `_on_settings_accepted`
- L611-618 `_on_settings_cancelled`
- L621-623 `_on_settings_hotkey_bound`
- L626-628 `_on_settings_hotkey_quick_cast_toggled`
- L631-633 `_on_settings_hotkey_quick_cast_all`
- L636-637 `_on_settings_hotkey_indicator_toggled`
- L640-641 `_on_settings_hotkey_switch_on_press_toggled`
- L654-655 `_debug_tools_allowed`
- L658-674 `_unhandled_key_input`
- L679-690 `_setup_debug_menu`
- L693-698 `_on_debug_button_pressed`
- L702-705 `_sync_debug_toggle`
- L708-710 `_set_debug_interactive`
- L713-716 `_on_debug_command_requested`
- L719-725 `_refresh_debug_menu`
- L728-731 `_debug_state`
- L735-749 `_debug_snapshot`
- L755-764 `_build_debug_targets`
- L774-789 `_setup_result_overlay`
- L795-797 `_on_restart_requested`
- L801-806 `_debug_target_entry`
- L813-825 `_setup_consent_gate`
- L831-839 `_run_consent_gate`
- L844-850 `_setup_telemetry_uploader`
- L855-857 `_on_game_over_drain`
- L864-869 `_should_prompt_consent`

Uses: AudioManager, BattleHotkeyController, BattleOverlayController, BattleResultOverlay, Card, CardIconCatalog, DataLoader, DebugMenuPopup, EnemyIntent, FeatureFlags, GameDatabase, GameManager, GameState, GameUI, HandBar, HotkeySettings, SettingsPopup, SoundBank, StatusIconCatalog, TelemetryConsent, TelemetryConsentPopup, TelemetryUploader, TooltipIconCatalog, Unit, UnitData, UnitUI
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/MessageLogTest.gd, GDTest/UiSnapshotTest.gd, Scenes/BattleScene/BattleHotkeyController.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

