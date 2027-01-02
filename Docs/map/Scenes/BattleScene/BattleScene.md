<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.gd` — `class_name BattleScene` extends `GameUI`

`901` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends GameUI, 2 signal(s), 18 export(s), 69 function(s)

Sections: GameUI Overrides · Helpers & Interaction Handlers · Settings Menu · Debug Menu · Battle Result · Telemetry Consent

Signals:
- L126 `action_decided(action_dict: Dictionary)`
- L127 `unit_selected_for_target(unit: Unit)`

Constants:
- L130 `INTENT_STAGGER: float = 0.08` — seconds between each enemy's intent appearing
- L134 `HOTKEY_FLAG: String = "combat_hotkeys"` — Staged feature flag that bounds the combat hotkeys (Core/FeatureFlags.gd). Off for a run that is not in the canary, so the control path is untouched and rollbac…
- L136 `CONTROLLER_FLAG: String = "controller_support"` — Staged feature flag that bounds gamepad play (Core/FeatureFlags.gd).
- L140 `ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — The top bar's icon button draws no button chrome (see BattleScene.tscn), so hovering brightens its icon and pops it up the way a Moxie orb does, the cue the ult…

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
- L63 `convert_button: ConvertButton`
- L64 `end_turn_button: EndTurnButton`
- L65 `settings_button: Button`
- L66 `log_label: RichTextLabel`
- L68 `debug_layer: CanvasLayer`
- L69 `debug_button: Button`
- L75 `result_overlay: BattleResultOverlay` — End-of-battle cutscene the scene mounts on `ResultLayer` (30).
- L76 `result_layer: CanvasLayer`
- L80 `result_back_buffer: BackBufferCopy` — Copies the rendered battle into the back buffer, so the cutscene's backdrop shader can grade what is behind it (a CanvasItem screen texture needs a BackBufferCo…
- L111 `settings_popup: SettingsPopup` — The options window the scene mounts on `SettingsLayer` (25): above the HUD and the debug palette, below the result cutscene and the consent gate.
- L112 `settings_layer: CanvasLayer`

State:
- L71 `game_manager: GameManager`
- L73 `debug_menu: DebugMenuPopup` — Tester overlay, built in code and mounted on `debug_layer`.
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
- L108 `hud_intro: HudIntroFade = HudIntroFade.new()` — The opening fade: the chrome arrives with the first state instead of being on screen at the launch frame. `get_player_action()` awaits it.
- L114 `_settings_snapshot: Dictionary = {}`
- L115 `_settings_hotkey_snapshot: Dictionary = {}`
- L119 `target_candidates: Array[Unit] = []` — The units a pending `ask_pick_targets()` prompt is offering, empty when no prompt is open. Read by BattleHotkeyController so a prompt can be answered by pressin…
- L120 `_awaiting_player_action: bool = false`
- L121 `_give_up_pending: bool = false`
- L122 `_intent_cache: Dictionary[Unit, Dictionary] = {}`
- L123 `_message_tween: Tween`
- L124 `_icon_hover_tweens: Dictionary[Button, Tween] = {}`

Public API:
- L193-195 `on_card_played(card: Card, state: GameState) -> void`
- L201-203 `on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void` — Two cards in hand were fused into `result`: the hand plays the merge (the two cards drift into each other from where they were dropped, fold closed, and the mer…
- L208-209 `flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void` — Cards the game selected without asking (auto_top_n / auto_highest) get a short highlight so the player can see what was picked for them. `hostile` is set when a…
- L214-227 `show_battle_result(victory: bool) -> void` — End of battle: the turn loop is parked, so every player control is locked and the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so th…
- L231-239 `play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0, skill: SkillData = null, targets: Array[Unit] = [], is_merged: bool = false) -> void` — `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own actions, lower for chained enemy turns; `skill` and `targets` pick the camer…
- L242-249 `play_unit_ultimate(unit: Unit, targets: Array[Unit] = [], skill: SkillData = null) -> void`
- L251-258 `show_message(msg: String) -> void`
- L261-270 `show_game_state(state: GameState) -> void`
- L273-277 `show_hand_and_resources(state: GameState) -> void`
- L320-331 `show_enemy_intents(intents: Array[EnemyIntent]) -> void`
- L334-338 `clear_unit_intent(unit: Unit) -> void`
- L363-396 `get_player_action(state: GameState) -> Dictionary`
- L399-424 `ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]`
- L427-451 `ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]`
- L552-559 `open_settings() -> void` — Opens the options window with the current mix, exactly as the top-bar icon does. Tooling seam: the UI snapshot runner captures it without synthesising a click.
- L565-566 `toggle_settings() -> void` — Opens the pause menu when it is closed and closes it when it is open. The settings hotkey and the top-bar icon both land here, so the two routes can never disag…
- L571-572 `is_awaiting_player_action() -> bool` — True only while GameManager is parked on the player-action queue: the one window in which the keyboard may submit an action.
- L578-595 `has_blocking_modal_open() -> bool` — True while any window that owns the screen is up - the options window, the pause menu, the consent gate, the result cutscene, the run-save offer, the bag or the…
- L603-607 `request_give_up() -> void` — Ends the run as a Defeat because the player asked to stop. A board parked on the player's action ends through the same queue a real decision uses, so the turn m…
- L615-619 `save_and_quit() -> void` — Writes the run where it stands and closes the game. The checkpoint is only refreshed while the board is parked on the player's answer, so quitting during an ene…

Private:
- L142-188 `_ready`
- L280-292 `_update_top_bar`
- L295-301 `_setup_icon_button_hover`
- L304-307 `_on_icon_button_resized`
- L310-317 `_on_icon_button_hovered`
- L341-345 `_apply_cached_intents`
- L348-360 `_apply_intent_to`
- L457-466 `_on_merge_requested`
- L469-474 `_on_card_dropped_on_unit`
- L477-478 `_on_unit_clicked`
- L481-482 `_on_ally_ultimate_requested`
- L485-494 `_sync_overlay_units`
- L497-501 `_highlight_target_candidates`
- L504-511 `_get_unit_ui`
- L514-544 `_sync_unit_row`
- L622-628 `_setup_hotkeys`
- L631-632 `_setup_controller`
- L635-639 `_combat_hotkeys_active`
- L642-648 `_setup_audio`
- L651-667 `_setup_settings_menu`
- L670-679 `_on_settings_button_pressed`
- L682-684 `_on_settings_volume_changed`
- L687-689 `_on_settings_bus_mute_toggled`
- L692-694 `_on_settings_mute_all_toggled`
- L697-699 `_on_settings_mute_unfocused_toggled`
- L702-708 `_on_settings_restore_defaults`
- L711-716 `_on_settings_accepted`
- L719-727 `_on_settings_cancelled`
- L730-732 `_on_settings_hotkey_bound`
- L735-737 `_on_settings_hotkey_quick_cast_toggled`
- L740-742 `_on_settings_hotkey_quick_cast_all`
- L745-746 `_on_settings_hotkey_indicator_toggled`
- L749-750 `_on_settings_hotkey_switch_on_press_toggled`
- L755-757 `_debug_tools_allowed`
- L760-781 `_unhandled_key_input`
- L784-787 `_unhandled_input`
- L791-802 `_setup_debug_menu`
- L805-810 `_on_debug_button_pressed`
- L813-816 `_sync_debug_toggle`
- L819-821 `_set_debug_interactive`
- L824-827 `_on_debug_command_requested`
- L830-836 `_refresh_debug_menu`
- L839-842 `_debug_state`
- L845-859 `_debug_snapshot`
- L862-871 `_build_debug_targets`
- L874-879 `_debug_target_entry`
- L884-887 `_setup_result_overlay`
- L890-892 `_on_restart_requested`
- L897-899 `_setup_consent_gate`

Uses: AudioManager, BattleHotkeyController, BattleOverlayController, BattleResultOverlay, Card, CardIconCatalog, ConsentGateBinding, ControllerOptionBinding, ConvertButton, DataLoader, DebugMenuPopup, DisplayOptionBinding, EndTurnButton, EnemyIntent, FeatureFlags, GameDatabase, GameManager, GameState, GameUI, GeneralOptionBinding, HandBar, HotkeySettings, HoverPopCurve, HudIntroFade, PauseMenuBinding, RunSaveBinding, SettingsPopup, SkillData, SoundBank, StageBinding, StatusIconCatalog, TelemetryConsentPopup, TooltipIconCatalog, Unit, UnitData, UnitUI
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/BattleSceneSoakTest.gd, GDTest/BattleSceneStyleTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/ConvertButtonTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/MessageLogTest.gd, GDTest/PauseMenuPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/TooltipDisciplineTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TopBarHoverPopTest.gd, GDTest/UiLayoutResolutionTest.gd, GDTest/UiSnapshotTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

