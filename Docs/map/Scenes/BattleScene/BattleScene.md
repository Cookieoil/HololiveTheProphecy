<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.gd` — `class_name BattleScene` extends `GameUI`

`899` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends GameUI, 2 signal(s), 18 export(s), 68 function(s)

Sections: GameUI Overrides · Helpers & Interaction Handlers · Settings Menu · Debug Menu · Battle Result · Telemetry Consent

Signals:
- L118 `action_decided(action_dict: Dictionary)`
- L119 `unit_selected_for_target(unit: Unit)`

Constants:
- L122 `INTENT_STAGGER: float = 0.08` — seconds between each enemy's intent appearing
- L126 `HOTKEY_FLAG: String = "combat_hotkeys"` — Staged feature flag that bounds the combat hotkeys (Core/FeatureFlags.gd). Off for a run that is not in the canary, so the control path is untouched and rollbac…
- L128 `CONTROLLER_FLAG: String = "controller_support"` — Staged feature flag that bounds gamepad play (Core/FeatureFlags.gd).
- L132 `ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — The two top-bar action buttons draw no button chrome (see BattleScene.tscn), so hovering brightens their icon a little instead, the same cue the ultimate orbs g…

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
- L46 `language_settings_path_override: String = ""` — Points the language record at a throwaway file instead of the player's real `user://` answer. Set by the tooling runners so a capture or a playtest never overwr…
- L49 `flag_overrides: Dictionary = {}` — Tester/tooling seam: forces staged flags on or off for this battle, on top of the rollout in features.json (see Core/FeatureFlags.gd). Empty in a normal run.

Onready:
- L51 `hand_bar: HandBar`
- L52 `allies_container: HBoxContainer`
- L53 `enemies_container: HBoxContainer`
- L55 `battle_overlay: BattleOverlayController`
- L57 `wave_value_label: Label`
- L58 `dice_value_label: Label`
- L59 `actions_value_label: Label`
- L60 `merges_value_label: Label`
- L61 `deck_value_label: Label`
- L62 `discard_value_label: Label`
- L63 `convert_button: Button`
- L64 `end_turn_button: Button`
- L65 `settings_button: Button`
- L66 `log_label: RichTextLabel`
- L68 `debug_layer: CanvasLayer`
- L69 `debug_button: Button`

State:
- L71 `game_manager: GameManager`
- L73 `debug_menu: DebugMenuPopup` — Tester overlay, built in code and mounted on `debug_layer`.
- L75 `result_overlay: BattleResultOverlay` — End-of-battle cutscene, built in code and mounted on its own top layer.
- L76 `result_layer: CanvasLayer`
- L80 `result_back_buffer: BackBufferCopy` — Copies the rendered battle into the back buffer, so the cutscene's backdrop shader can grade what is behind it (a CanvasItem screen texture needs a BackBufferCo…
- L83 `consent_popup: TelemetryConsentPopup` — First-launch telemetry disclosure, built in code and mounted on its own top layer so it owns the screen until the player answers.
- L84 `consent_layer: CanvasLayer`
- L87 `telemetry_uploader: TelemetryUploader` — Background uploader for the telemetry outbox (Stage 2). Does nothing until `telemetry/endpoint` is configured in project settings.
- L89 `audio_manager: AudioManager` — Owns the mixer: applies the player's settings and plays cues from the bank.
- L92 `hotkey_settings: HotkeySettings` — The player's keyboard bindings, plus the quick-cast rules. Loaded from a throwaway file when `hotkey_settings_path_override` is set.
- L95 `hotkeys: BattleHotkeyController` — Turns a key press into a battle decision. The only path a keybind takes, so a hotkey is validated by the same turn loop as a mouse click.
- L98 `controller_options: ControllerOptionBinding = ControllerOptionBinding.new()` — Everything the controller half of the options window owns: the bindings record, the Steam Input status and the pad's route into the turn loop.
- L100 `display_options: DisplayOptionBinding = DisplayOptionBinding.new()` — The display and accessibility halves of the options window: both records and the overlay.
- L102 `general_options: GeneralOptionBinding = GeneralOptionBinding.new()` — The General page of the options window: the language record and its preview copy.
- L105 `settings_popup: SettingsPopup` — The options window, built in code and mounted on its own layer (25): above the HUD and the debug palette, below the result cutscene and the consent gate.
- L106 `settings_layer: CanvasLayer`
- L107 `_settings_snapshot: Dictionary = {}`
- L108 `_settings_hotkey_snapshot: Dictionary = {}`
- L112 `target_candidates: Array[Unit] = []` — The units a pending `ask_pick_targets()` prompt is offering, empty when no prompt is open. Read by BattleHotkeyController so a prompt can be answered by pressin…
- L115 `_awaiting_player_action: bool = false`
- L116 `_intent_cache: Dictionary[Unit, Dictionary] = {}`

Public API:
- L191-193 `on_card_played(card: Card, state: GameState) -> void`
- L199-201 `on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void` — Two cards in hand were fused into `result`: the hand plays the merge (the two cards drift into each other from where they were dropped, fold closed, and the mer…
- L206-207 `flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void` — Cards the game selected without asking (auto_top_n / auto_highest) get a short highlight so the player can see what was picked for them. `hostile` is set when a…
- L212-224 `show_battle_result(victory: bool) -> void` — End of battle: the turn loop is parked, so every player control is locked and the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so th…
- L229-234 `play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own actions, lower for chained enemy turns that overlap their animations (see Ga…
- L236-239 `play_unit_ultimate(unit: Unit) -> void`
- L241-249 `show_message(msg: String) -> void`
- L252-259 `show_game_state(state: GameState) -> void`
- L262-266 `show_hand_and_resources(state: GameState) -> void`
- L289-300 `show_enemy_intents(intents: Array[EnemyIntent]) -> void`
- L303-307 `clear_unit_intent(unit: Unit) -> void`
- L332-353 `get_player_action(state: GameState) -> Dictionary`
- L356-381 `ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]`
- L384-412 `ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]`
- L510-517 `open_settings() -> void` — Opens the options window with the current mix, exactly as the top-bar icon does. Tooling seam: the UI snapshot runner captures it without synthesising a click.
- L523-524 `toggle_settings() -> void` — Opens the options window when it is closed and cancels out of it when it is open. The settings hotkey and the top-bar icon both land here, so the two routes can…
- L529-530 `is_awaiting_player_action() -> bool` — True only while GameManager is parked on the player-action queue: the one window in which the keyboard may submit an action.

Private:
- L134-186 `_ready`
- L269-279 `_update_top_bar`
- L284-286 `_setup_icon_button_hover`
- L310-314 `_apply_cached_intents`
- L317-329 `_apply_intent_to`
- L418-423 `_on_merge_requested`
- L426-431 `_on_card_dropped_on_unit`
- L434-435 `_on_unit_clicked`
- L438-439 `_on_ally_ultimate_requested`
- L442-451 `_sync_overlay_units`
- L454-458 `_highlight_target_candidates`
- L461-468 `_get_unit_ui`
- L471-502 `_sync_unit_row`
- L533-539 `_setup_hotkeys`
- L542-543 `_setup_controller`
- L546-550 `_combat_hotkeys_active`
- L553-559 `_setup_audio`
- L562-586 `_setup_settings_menu`
- L589-595 `_on_settings_button_pressed`
- L598-600 `_on_settings_volume_changed`
- L603-605 `_on_settings_bus_mute_toggled`
- L608-610 `_on_settings_mute_all_toggled`
- L613-615 `_on_settings_mute_unfocused_toggled`
- L618-624 `_on_settings_restore_defaults`
- L627-632 `_on_settings_accepted`
- L635-643 `_on_settings_cancelled`
- L646-648 `_on_settings_hotkey_bound`
- L651-653 `_on_settings_hotkey_quick_cast_toggled`
- L656-658 `_on_settings_hotkey_quick_cast_all`
- L661-662 `_on_settings_hotkey_indicator_toggled`
- L665-666 `_on_settings_hotkey_switch_on_press_toggled`
- L679-680 `_debug_tools_allowed`
- L683-699 `_unhandled_key_input`
- L702-705 `_unhandled_input`
- L710-721 `_setup_debug_menu`
- L724-729 `_on_debug_button_pressed`
- L733-736 `_sync_debug_toggle`
- L739-741 `_set_debug_interactive`
- L744-747 `_on_debug_command_requested`
- L750-756 `_refresh_debug_menu`
- L759-762 `_debug_state`
- L766-780 `_debug_snapshot`
- L786-795 `_build_debug_targets`
- L798-803 `_debug_target_entry`
- L813-828 `_setup_result_overlay`
- L834-836 `_on_restart_requested`
- L843-853 `_setup_consent_gate`
- L859-867 `_run_consent_gate`
- L872-878 `_setup_telemetry_uploader`
- L883-885 `_on_game_over_drain`
- L892-897 `_should_prompt_consent`

Uses: AudioManager, BattleHotkeyController, BattleOverlayController, BattleResultOverlay, Card, CardIconCatalog, ControllerOptionBinding, DataLoader, DebugMenuPopup, DisplayOptionBinding, EnemyIntent, FeatureFlags, GameDatabase, GameManager, GameState, GameUI, GeneralOptionBinding, HandBar, HotkeySettings, RunSaveBinding, SettingsPopup, SoundBank, StatusIconCatalog, TelemetryConsent, TelemetryConsentPopup, TelemetryUploader, TooltipIconCatalog, Unit, UnitData, UnitUI
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/MessageLogTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UiSnapshotTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

