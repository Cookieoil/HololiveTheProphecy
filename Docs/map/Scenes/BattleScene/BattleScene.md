<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.gd` — `class_name BattleScene` extends `GameUI`

`901` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends GameUI, 2 signal(s), 17 export(s), 68 function(s)

Sections: GameUI Overrides · Helpers & Interaction Handlers · Settings Menu · Debug Menu · Battle Result · Telemetry Consent

Signals:
- L112 `action_decided(action_dict: Dictionary)`
- L113 `unit_selected_for_target(unit: Unit)`

Constants:
- L116 `INTENT_STAGGER: float = 0.08` — seconds between each enemy's intent appearing
- L120 `HOTKEY_FLAG: String = "combat_hotkeys"` — Staged feature flag that bounds the combat hotkeys (Core/FeatureFlags.gd). Off for a run that is not in the canary, so the control path is untouched and rollbac…
- L122 `CONTROLLER_FLAG: String = "controller_support"` — Staged feature flag that bounds gamepad play (Core/FeatureFlags.gd).
- L126 `ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — The two top-bar action buttons draw no button chrome (see BattleScene.tscn), so hovering brightens their icon a little instead, the same cue the ultimate orbs g…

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
- L39 `display_settings_dir_override: String = ""` — Redirects both display records into a throwaway folder so tooling never overwrites the developer's stored preferences. Empty keeps the normal `user://` paths.
- L42 `steam_input_override: int = -1` — Forces Steam Input detection off (0) or on (1) for this battle; -1 keeps the real probe. A tooling seam, so a snapshot can photograph both halves of the Control…
- L45 `flag_overrides: Dictionary = {}` — Tester/tooling seam: forces staged flags on or off for this battle, on top of the rollout in features.json (see Core/FeatureFlags.gd). Empty in a normal run.

Onready:
- L47 `hand_bar: HandBar`
- L48 `allies_container: HBoxContainer`
- L49 `enemies_container: HBoxContainer`
- L51 `battle_overlay: BattleOverlayController`
- L53 `wave_value_label: Label`
- L54 `dice_value_label: Label`
- L55 `actions_value_label: Label`
- L56 `merges_value_label: Label`
- L57 `deck_value_label: Label`
- L58 `discard_value_label: Label`
- L59 `convert_button: Button`
- L60 `end_turn_button: Button`
- L61 `settings_button: Button`
- L62 `log_label: RichTextLabel`
- L64 `debug_layer: CanvasLayer`
- L65 `debug_button: Button`

State:
- L67 `game_manager: GameManager`
- L69 `debug_menu: DebugMenuPopup` — Tester overlay, built in code and mounted on `debug_layer`.
- L71 `result_overlay: BattleResultOverlay` — End-of-battle cutscene, built in code and mounted on its own top layer.
- L72 `result_layer: CanvasLayer`
- L76 `result_back_buffer: BackBufferCopy` — Copies the rendered battle into the back buffer, so the cutscene's backdrop shader can grade what is behind it (a CanvasItem screen texture needs a BackBufferCo…
- L79 `consent_popup: TelemetryConsentPopup` — First-launch telemetry disclosure, built in code and mounted on its own top layer so it owns the screen until the player answers.
- L80 `consent_layer: CanvasLayer`
- L83 `telemetry_uploader: TelemetryUploader` — Background uploader for the telemetry outbox (Stage 2). Does nothing until `telemetry/endpoint` is configured in project settings.
- L85 `audio_manager: AudioManager` — Owns the mixer: applies the player's settings and plays cues from the bank.
- L88 `hotkey_settings: HotkeySettings` — The player's keyboard bindings, plus the quick-cast rules. Loaded from a throwaway file when `hotkey_settings_path_override` is set.
- L91 `hotkeys: BattleHotkeyController` — Turns a key press into a battle decision. The only path a keybind takes, so a hotkey is validated by the same turn loop as a mouse click.
- L94 `controller_options: ControllerOptionBinding = ControllerOptionBinding.new()` — Everything the controller half of the options window owns: the bindings record, the Steam Input status and the pad's route into the turn loop.
- L96 `display_options: DisplayOptionBinding = DisplayOptionBinding.new()` — The display and accessibility halves of the options window: both records and the overlay.
- L99 `settings_popup: SettingsPopup` — The options window, built in code and mounted on its own layer (25): above the HUD and the debug palette, below the result cutscene and the consent gate.
- L100 `settings_layer: CanvasLayer`
- L101 `_settings_snapshot: Dictionary = {}`
- L102 `_settings_hotkey_snapshot: Dictionary = {}`
- L106 `target_candidates: Array[Unit] = []` — The units a pending `ask_pick_targets()` prompt is offering, empty when no prompt is open. Read by BattleHotkeyController so a prompt can be answered by pressin…
- L109 `_awaiting_player_action: bool = false`
- L110 `_intent_cache: Dictionary[Unit, Dictionary] = {}`

Public API:
- L184-186 `on_card_played(card: Card, state: GameState) -> void`
- L192-194 `on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void` — Two cards in hand were fused into `result`: the hand plays the merge (the two cards drift into each other from where they were dropped, fold closed, and the mer…
- L199-200 `flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void` — Cards the game selected without asking (auto_top_n / auto_highest) get a short highlight so the player can see what was picked for them. `hostile` is set when a…
- L205-217 `show_battle_result(victory: bool) -> void` — End of battle: the turn loop is parked, so every player control is locked and the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so th…
- L222-227 `play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own actions, lower for chained enemy turns that overlap their animations (see Ga…
- L229-232 `play_unit_ultimate(unit: Unit) -> void`
- L234-242 `show_message(msg: String) -> void`
- L245-252 `show_game_state(state: GameState) -> void`
- L255-259 `show_hand_and_resources(state: GameState) -> void`
- L282-294 `show_enemy_intents(intents: Array[EnemyIntent]) -> void`
- L297-301 `clear_unit_intent(unit: Unit) -> void`
- L328-350 `get_player_action(state: GameState) -> Dictionary`
- L353-378 `ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]`
- L381-409 `ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]`
- L510-517 `open_settings() -> void` — Opens the options window with the current mix, exactly as the top-bar icon does. Tooling seam: the UI snapshot runner captures it without synthesising a click.
- L523-524 `toggle_settings() -> void` — Opens the options window when it is closed and cancels out of it when it is open. The settings hotkey and the top-bar icon both land here, so the two routes can…
- L529-530 `is_awaiting_player_action() -> bool` — True only while GameManager is parked on the player-action queue: the one window in which the keyboard may submit an action.

Private:
- L128-179 `_ready`
- L262-272 `_update_top_bar`
- L277-279 `_setup_icon_button_hover`
- L304-308 `_apply_cached_intents`
- L311-323 `_apply_intent_to`
- L414-419 `_on_merge_requested`
- L422-427 `_on_card_dropped_on_unit`
- L430-431 `_on_unit_clicked`
- L437-438 `_on_ally_ultimate_requested`
- L442-451 `_sync_overlay_units`
- L454-458 `_highlight_target_candidates`
- L461-468 `_get_unit_ui`
- L471-502 `_sync_unit_row`
- L533-539 `_setup_hotkeys`
- L542-543 `_setup_controller`
- L546-550 `_combat_hotkeys_active`
- L553-559 `_setup_audio`
- L562-585 `_setup_settings_menu`
- L588-594 `_on_settings_button_pressed`
- L597-599 `_on_settings_volume_changed`
- L602-604 `_on_settings_bus_mute_toggled`
- L607-609 `_on_settings_mute_all_toggled`
- L612-614 `_on_settings_mute_unfocused_toggled`
- L617-623 `_on_settings_restore_defaults`
- L626-631 `_on_settings_accepted`
- L634-642 `_on_settings_cancelled`
- L645-647 `_on_settings_hotkey_bound`
- L650-652 `_on_settings_hotkey_quick_cast_toggled`
- L655-657 `_on_settings_hotkey_quick_cast_all`
- L660-661 `_on_settings_hotkey_indicator_toggled`
- L664-665 `_on_settings_hotkey_switch_on_press_toggled`
- L678-679 `_debug_tools_allowed`
- L682-698 `_unhandled_key_input`
- L701-704 `_unhandled_input`
- L709-720 `_setup_debug_menu`
- L723-728 `_on_debug_button_pressed`
- L732-735 `_sync_debug_toggle`
- L738-740 `_set_debug_interactive`
- L743-746 `_on_debug_command_requested`
- L749-755 `_refresh_debug_menu`
- L758-761 `_debug_state`
- L765-779 `_debug_snapshot`
- L785-794 `_build_debug_targets`
- L804-819 `_setup_result_overlay`
- L825-827 `_on_restart_requested`
- L831-836 `_debug_target_entry`
- L843-855 `_setup_consent_gate`
- L861-869 `_run_consent_gate`
- L874-880 `_setup_telemetry_uploader`
- L885-887 `_on_game_over_drain`
- L894-899 `_should_prompt_consent`

Uses: AudioManager, BattleHotkeyController, BattleOverlayController, BattleResultOverlay, Card, CardIconCatalog, ControllerOptionBinding, DataLoader, DebugMenuPopup, DisplayOptionBinding, EnemyIntent, FeatureFlags, GameDatabase, GameManager, GameState, GameUI, HandBar, HotkeySettings, SettingsPopup, SoundBank, StatusIconCatalog, TelemetryConsent, TelemetryConsentPopup, TelemetryUploader, TooltipIconCatalog, Unit, UnitData, UnitUI
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/MessageLogTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/UiSnapshotTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

