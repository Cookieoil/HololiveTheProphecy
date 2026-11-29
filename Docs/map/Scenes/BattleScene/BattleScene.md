<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.gd` — `class_name BattleScene` extends `GameUI`

`899` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends GameUI, 2 signal(s), 16 export(s), 69 function(s)

Sections: GameUI Overrides · Helpers & Interaction Handlers · Settings Menu · Debug Menu · Battle Result · Telemetry Consent

Signals:
- L107 `action_decided(action_dict: Dictionary)`
- L108 `unit_selected_for_target(unit: Unit)`

Constants:
- L111 `INTENT_STAGGER: float = 0.08` — seconds between each enemy's intent appearing
- L115 `HOTKEY_FLAG: String = "combat_hotkeys"` — Staged feature flag that bounds the combat hotkeys (Core/FeatureFlags.gd). Off for a run that is not in the canary, so the control path is untouched and rollbac…
- L117 `CONTROLLER_FLAG: String = "controller_support"` — Staged feature flag that bounds gamepad play (Core/FeatureFlags.gd).
- L121 `ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — The two top-bar action buttons draw no button chrome (see BattleScene.tscn), so hovering brightens their icon a little instead, the same cue the ultimate orbs g…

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
- L36 `controller_settings_path_override: String = ""` — Points the gamepad bindings at a throwaway file instead of the player's real `user://` answer. Set by the tooling runners so a playtest never overwrites the dev…
- L39 `steam_input_override: int = -1` — Forces Steam Input detection off (0) or on (1) for this battle; -1 keeps the real probe. A tooling seam, so a snapshot can photograph both halves of the Control…
- L42 `flag_overrides: Dictionary = {}` — Tester/tooling seam: forces staged flags on or off for this battle, on top of the rollout in features.json (see Core/FeatureFlags.gd). Empty in a normal run.

Onready:
- L44 `hand_bar: HandBar`
- L45 `allies_container: HBoxContainer`
- L46 `enemies_container: HBoxContainer`
- L48 `battle_overlay: BattleOverlayController`
- L50 `wave_value_label: Label`
- L51 `dice_value_label: Label`
- L52 `actions_value_label: Label`
- L53 `merges_value_label: Label`
- L54 `deck_value_label: Label`
- L55 `discard_value_label: Label`
- L56 `convert_button: Button`
- L57 `end_turn_button: Button`
- L58 `settings_button: Button`
- L59 `log_label: RichTextLabel`
- L61 `debug_layer: CanvasLayer`
- L62 `debug_button: Button`

State:
- L64 `game_manager: GameManager`
- L66 `debug_menu: DebugMenuPopup` — Tester overlay, built in code and mounted on `debug_layer`.
- L68 `result_overlay: BattleResultOverlay` — End-of-battle cutscene, built in code and mounted on its own top layer.
- L69 `result_layer: CanvasLayer`
- L73 `result_back_buffer: BackBufferCopy` — Copies the rendered battle into the back buffer, so the cutscene's backdrop shader can grade what is behind it (a CanvasItem screen texture needs a BackBufferCo…
- L76 `consent_popup: TelemetryConsentPopup` — First-launch telemetry disclosure, built in code and mounted on its own top layer so it owns the screen until the player answers.
- L77 `consent_layer: CanvasLayer`
- L80 `telemetry_uploader: TelemetryUploader` — Background uploader for the telemetry outbox (Stage 2). Does nothing until `telemetry/endpoint` is configured in project settings.
- L82 `audio_manager: AudioManager` — Owns the mixer: applies the player's settings and plays cues from the bank.
- L85 `hotkey_settings: HotkeySettings` — The player's keyboard bindings, plus the quick-cast rules. Loaded from a throwaway file when `hotkey_settings_path_override` is set.
- L88 `hotkeys: BattleHotkeyController` — Turns a key press into a battle decision. The only path a keybind takes, so a hotkey is validated by the same turn loop as a mouse click.
- L91 `controller_options: ControllerOptionBinding = ControllerOptionBinding.new()` — Everything the controller half of the options window owns: the bindings record, the Steam Input status and the pad's route into the turn loop.
- L94 `settings_popup: SettingsPopup` — The options window, built in code and mounted on its own layer (25): above the HUD and the debug palette, below the result cutscene and the consent gate.
- L95 `settings_layer: CanvasLayer`
- L96 `_settings_snapshot: Dictionary = {}`
- L97 `_settings_hotkey_snapshot: Dictionary = {}`
- L101 `target_candidates: Array[Unit] = []` — The units a pending `ask_pick_targets()` prompt is offering, empty when no prompt is open. Read by BattleHotkeyController so a prompt can be answered by pressin…
- L104 `_awaiting_player_action: bool = false`
- L105 `_intent_cache: Dictionary[Unit, Dictionary] = {}`

Public API:
- L179-181 `on_card_played(card: Card, state: GameState) -> void`
- L187-189 `on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void` — Two cards in hand were fused into `result`: the hand plays the merge (the two cards drift into each other from where they were dropped, fold closed, and the mer…
- L194-195 `flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void` — Cards the game selected without asking (auto_top_n / auto_highest) get a short highlight so the player can see what was picked for them. `hostile` is set when a…
- L200-212 `show_battle_result(victory: bool) -> void` — End of battle: the turn loop is parked, so every player control is locked and the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so th…
- L217-222 `play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own actions, lower for chained enemy turns that overlap their animations (see Ga…
- L224-227 `play_unit_ultimate(unit: Unit) -> void`
- L229-237 `show_message(msg: String) -> void`
- L240-247 `show_game_state(state: GameState) -> void`
- L250-254 `show_hand_and_resources(state: GameState) -> void`
- L277-289 `show_enemy_intents(intents: Array[EnemyIntent]) -> void`
- L292-296 `clear_unit_intent(unit: Unit) -> void`
- L323-345 `get_player_action(state: GameState) -> Dictionary`
- L348-373 `ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]`
- L376-404 `ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]`
- L505-512 `open_settings() -> void` — Opens the options window with the current mix, exactly as the top-bar icon does. Tooling seam: the UI snapshot runner captures it without synthesising a click.
- L518-519 `toggle_settings() -> void` — Opens the options window when it is closed and cancels out of it when it is open. The settings hotkey and the top-bar icon both land here, so the two routes can…
- L524-525 `is_awaiting_player_action() -> bool` — True only while GameManager is parked on the player-action queue: the one window in which the keyboard may submit an action.

Private:
- L123-174 `_ready`
- L257-267 `_update_top_bar`
- L272-274 `_setup_icon_button_hover`
- L299-303 `_apply_cached_intents`
- L306-318 `_apply_intent_to`
- L409-414 `_on_merge_requested`
- L417-422 `_on_card_dropped_on_unit`
- L425-426 `_on_unit_clicked`
- L432-433 `_on_ally_ultimate_requested`
- L437-446 `_sync_overlay_units`
- L449-453 `_highlight_target_candidates`
- L456-463 `_get_unit_ui`
- L466-497 `_sync_unit_row`
- L528-534 `_setup_hotkeys`
- L537-538 `_setup_controller`
- L541-545 `_combat_hotkeys_active`
- L548-554 `_setup_audio`
- L557-579 `_setup_settings_menu`
- L582-583 `_settings_open`
- L586-592 `_on_settings_button_pressed`
- L595-597 `_on_settings_volume_changed`
- L600-602 `_on_settings_bus_mute_toggled`
- L605-607 `_on_settings_mute_all_toggled`
- L610-612 `_on_settings_mute_unfocused_toggled`
- L615-621 `_on_settings_restore_defaults`
- L624-629 `_on_settings_accepted`
- L632-640 `_on_settings_cancelled`
- L643-645 `_on_settings_hotkey_bound`
- L648-650 `_on_settings_hotkey_quick_cast_toggled`
- L653-655 `_on_settings_hotkey_quick_cast_all`
- L658-659 `_on_settings_hotkey_indicator_toggled`
- L662-663 `_on_settings_hotkey_switch_on_press_toggled`
- L676-677 `_debug_tools_allowed`
- L680-696 `_unhandled_key_input`
- L699-702 `_unhandled_input`
- L707-718 `_setup_debug_menu`
- L721-726 `_on_debug_button_pressed`
- L730-733 `_sync_debug_toggle`
- L736-738 `_set_debug_interactive`
- L741-744 `_on_debug_command_requested`
- L747-753 `_refresh_debug_menu`
- L756-759 `_debug_state`
- L763-777 `_debug_snapshot`
- L783-792 `_build_debug_targets`
- L802-817 `_setup_result_overlay`
- L823-825 `_on_restart_requested`
- L829-834 `_debug_target_entry`
- L841-853 `_setup_consent_gate`
- L859-867 `_run_consent_gate`
- L872-878 `_setup_telemetry_uploader`
- L883-885 `_on_game_over_drain`
- L892-897 `_should_prompt_consent`

Uses: AudioManager, BattleHotkeyController, BattleOverlayController, BattleResultOverlay, Card, CardIconCatalog, ControllerOptionBinding, DataLoader, DebugMenuPopup, EnemyIntent, FeatureFlags, GameDatabase, GameManager, GameState, GameUI, HandBar, HotkeySettings, SettingsPopup, SoundBank, StatusIconCatalog, TelemetryConsent, TelemetryConsentPopup, TelemetryUploader, TooltipIconCatalog, Unit, UnitData, UnitUI
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/MessageLogTest.gd, GDTest/UiSnapshotTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

