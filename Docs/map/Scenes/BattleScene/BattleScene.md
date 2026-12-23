<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.gd` — `class_name BattleScene` extends `GameUI`

`884` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends GameUI, 2 signal(s), 18 export(s), 67 function(s)

Sections: GameUI Overrides · Helpers & Interaction Handlers · Settings Menu · Debug Menu · Battle Result · Telemetry Consent

Signals:
- L123 `action_decided(action_dict: Dictionary)`
- L124 `unit_selected_for_target(unit: Unit)`

Constants:
- L127 `INTENT_STAGGER: float = 0.08` — seconds between each enemy's intent appearing
- L131 `HOTKEY_FLAG: String = "combat_hotkeys"` — Staged feature flag that bounds the combat hotkeys (Core/FeatureFlags.gd). Off for a run that is not in the canary, so the control path is untouched and rollbac…
- L133 `CONTROLLER_FLAG: String = "controller_support"` — Staged feature flag that bounds gamepad play (Core/FeatureFlags.gd).
- L137 `ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — The two top-bar action buttons draw no button chrome (see BattleScene.tscn), so hovering brightens their icon a little instead, the same cue the ultimate orbs g…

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
- L64 `end_turn_button: EndTurnButton`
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
- L84 `consent_gate: ConsentGateBinding = ConsentGateBinding.new()` — First-launch telemetry disclosure, built in code and mounted on its own top layer so it owns the screen until the player answers. `consent_gate` owns the popup,…
- L85 `consent_popup: TelemetryConsentPopup`
- L87 `audio_manager: AudioManager` — Owns the mixer: applies the player's settings and plays cues from the bank.
- L90 `hotkey_settings: HotkeySettings` — The player's keyboard bindings, plus the quick-cast rules. Loaded from a throwaway file when `hotkey_settings_path_override` is set.
- L93 `hotkeys: BattleHotkeyController` — Turns a key press into a battle decision. The only path a keybind takes, so a hotkey is validated by the same turn loop as a mouse click.
- L96 `controller_options: ControllerOptionBinding = ControllerOptionBinding.new()` — Everything the controller half of the options window owns: the bindings record, the Steam Input status and the pad's route into the turn loop.
- L98 `display_options: DisplayOptionBinding = DisplayOptionBinding.new()` — The display and accessibility halves of the options window: both records and the overlay.
- L100 `general_options: GeneralOptionBinding = GeneralOptionBinding.new()` — The General page of the options window: the language record and its preview copy.
- L103 `pause_menu: PauseMenuBinding = PauseMenuBinding.new()` — The pause menu the top bar's Settings icon and the Escape key raise: Resume, Settings, Give Up and Save and Quit. Built in code and mounted on its own layer (24…
- L105 `stage_binding: StageBinding = StageBinding.new()` — The multi-plane backdrop and its camera (Core/Stage/), one call per moment it answers.
- L108 `hud_intro: HudIntroFade = HudIntroFade.new()` — The opening fade: the chrome arrives with the first state instead of being on screen at the launch frame. Bounded by `battle_hud_intro`; `get_player_action()` a…
- L111 `settings_popup: SettingsPopup` — The options window, built in code and mounted on its own layer (25): above the HUD and the debug palette, below the result cutscene and the consent gate.
- L112 `settings_layer: CanvasLayer`
- L113 `_settings_snapshot: Dictionary = {}`
- L114 `_settings_hotkey_snapshot: Dictionary = {}`
- L118 `target_candidates: Array[Unit] = []` — The units a pending `ask_pick_targets()` prompt is offering, empty when no prompt is open. Read by BattleHotkeyController so a prompt can be answered by pressin…
- L119 `_awaiting_player_action: bool = false`
- L120 `_give_up_pending: bool = false`
- L121 `_intent_cache: Dictionary[Unit, Dictionary] = {}`

Public API:
- L192-194 `on_card_played(card: Card, state: GameState) -> void`
- L200-202 `on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void` — Two cards in hand were fused into `result`: the hand plays the merge (the two cards drift into each other from where they were dropped, fold closed, and the mer…
- L207-208 `flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void` — Cards the game selected without asking (auto_top_n / auto_highest) get a short highlight so the player can see what was picked for them. `hostile` is set when a…
- L213-225 `show_battle_result(victory: bool) -> void` — End of battle: the turn loop is parked, so every player control is locked and the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so th…
- L229-235 `play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0, skill: SkillData = null, targets: Array[Unit] = [], is_merged: bool = false) -> void` — `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own actions, lower for chained enemy turns; `skill` and `targets` pick the camer…
- L238-243 `play_unit_ultimate(unit: Unit, targets: Array[Unit] = [], skill: SkillData = null) -> void`
- L245-250 `show_message(msg: String) -> void`
- L253-262 `show_game_state(state: GameState) -> void`
- L265-269 `show_hand_and_resources(state: GameState) -> void`
- L291-302 `show_enemy_intents(intents: Array[EnemyIntent]) -> void`
- L305-309 `clear_unit_intent(unit: Unit) -> void`
- L334-364 `get_player_action(state: GameState) -> Dictionary`
- L367-392 `ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]`
- L395-419 `ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]`
- L516-523 `open_settings() -> void` — Opens the options window with the current mix, exactly as the top-bar icon does. Tooling seam: the UI snapshot runner captures it without synthesising a click.
- L529-530 `toggle_settings() -> void` — Opens the pause menu when it is closed and closes it when it is open. The settings hotkey and the top-bar icon both land here, so the two routes can never disag…
- L535-536 `is_awaiting_player_action() -> bool` — True only while GameManager is parked on the player-action queue: the one window in which the keyboard may submit an action.
- L542-557 `has_blocking_modal_open() -> bool` — True while any window that owns the screen is up - the options window, the pause menu, the consent gate, the result cutscene, the run-save offer, the bag or the…
- L565-569 `request_give_up() -> void` — Ends the run as a Defeat because the player asked to stop. A board parked on the player's action ends through the same queue a real decision uses, so the turn m…
- L577-581 `save_and_quit() -> void` — Writes the run where it stands and closes the game. The checkpoint is only refreshed while the board is parked on the player's answer, so quitting during an ene…

Private:
- L139-187 `_ready`
- L272-283 `_update_top_bar`
- L286-288 `_setup_icon_button_hover`
- L312-316 `_apply_cached_intents`
- L319-331 `_apply_intent_to`
- L425-430 `_on_merge_requested`
- L433-438 `_on_card_dropped_on_unit`
- L441-442 `_on_unit_clicked`
- L445-446 `_on_ally_ultimate_requested`
- L449-458 `_sync_overlay_units`
- L461-465 `_highlight_target_candidates`
- L468-475 `_get_unit_ui`
- L478-508 `_sync_unit_row`
- L584-590 `_setup_hotkeys`
- L593-594 `_setup_controller`
- L597-601 `_combat_hotkeys_active`
- L604-610 `_setup_audio`
- L613-637 `_setup_settings_menu`
- L640-649 `_on_settings_button_pressed`
- L652-654 `_on_settings_volume_changed`
- L657-659 `_on_settings_bus_mute_toggled`
- L662-664 `_on_settings_mute_all_toggled`
- L667-669 `_on_settings_mute_unfocused_toggled`
- L672-678 `_on_settings_restore_defaults`
- L681-686 `_on_settings_accepted`
- L689-697 `_on_settings_cancelled`
- L700-702 `_on_settings_hotkey_bound`
- L705-707 `_on_settings_hotkey_quick_cast_toggled`
- L710-712 `_on_settings_hotkey_quick_cast_all`
- L715-716 `_on_settings_hotkey_indicator_toggled`
- L719-720 `_on_settings_hotkey_switch_on_press_toggled`
- L725-727 `_debug_tools_allowed`
- L730-751 `_unhandled_key_input`
- L754-757 `_unhandled_input`
- L761-772 `_setup_debug_menu`
- L775-780 `_on_debug_button_pressed`
- L783-786 `_sync_debug_toggle`
- L789-791 `_set_debug_interactive`
- L794-797 `_on_debug_command_requested`
- L800-806 `_refresh_debug_menu`
- L809-812 `_debug_state`
- L815-829 `_debug_snapshot`
- L832-841 `_build_debug_targets`
- L844-849 `_debug_target_entry`
- L855-870 `_setup_result_overlay`
- L873-875 `_on_restart_requested`
- L880-882 `_setup_consent_gate`

Uses: AudioManager, BattleHotkeyController, BattleOverlayController, BattleResultOverlay, Card, CardIconCatalog, ConsentGateBinding, ControllerOptionBinding, DataLoader, DebugMenuPopup, DisplayOptionBinding, EndTurnButton, EnemyIntent, FeatureFlags, GameDatabase, GameManager, GameState, GameUI, GeneralOptionBinding, HandBar, HotkeySettings, HudIntroFade, PauseMenuBinding, RunSaveBinding, SettingsPopup, SkillData, SoundBank, StageBinding, StatusIconCatalog, TelemetryConsentPopup, TooltipIconCatalog, Unit, UnitData, UnitUI
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/MessageLogTest.gd, GDTest/PauseMenuPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UiSnapshotTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

