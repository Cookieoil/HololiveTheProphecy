<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.gd` — `class_name BattleScene` extends `GameUI`

`779` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends GameUI, 2 signal(s), 13 export(s), 58 function(s)

Sections: GameUI Overrides · Helpers & Interaction Handlers · Settings Menu · Debug Menu · Battle Result · Telemetry Consent

Signals:
- L82 `action_decided(action_dict: Dictionary)`
- L83 `unit_selected_for_target(unit: Unit)`

Constants:
- L86 `INTENT_STAGGER: float = 0.08` — seconds between each enemy's intent appearing
- L90 `ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — The two top-bar action buttons draw no button chrome (see BattleScene.tscn), so hovering brightens their icon a little instead, the same cue the ultimate orbs g…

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
- L31 `flag_overrides: Dictionary = {}` — Tester/tooling seam: forces staged flags on or off for this battle, on top of the rollout in features.json (see Core/FeatureFlags.gd). Empty in a normal run.

Onready:
- L33 `hand_bar: HandBar`
- L34 `allies_container: HBoxContainer`
- L35 `enemies_container: HBoxContainer`
- L37 `battle_overlay: BattleOverlayController`
- L39 `wave_value_label: Label`
- L40 `dice_value_label: Label`
- L41 `actions_value_label: Label`
- L42 `merges_value_label: Label`
- L43 `deck_value_label: Label`
- L44 `discard_value_label: Label`
- L45 `convert_button: Button`
- L46 `end_turn_button: Button`
- L47 `settings_button: Button`
- L48 `log_label: RichTextLabel`
- L50 `debug_layer: CanvasLayer`
- L51 `debug_button: Button`

State:
- L53 `game_manager: GameManager`
- L55 `debug_menu: DebugMenuPopup` — Tester overlay, built in code and mounted on `debug_layer`.
- L57 `result_overlay: BattleResultOverlay` — End-of-battle cutscene, built in code and mounted on its own top layer.
- L58 `result_layer: CanvasLayer`
- L62 `result_back_buffer: BackBufferCopy` — Copies the rendered battle into the back buffer, so the cutscene's backdrop shader can grade what is behind it (a CanvasItem screen texture needs a BackBufferCo…
- L65 `consent_popup: TelemetryConsentPopup` — First-launch telemetry disclosure, built in code and mounted on its own top layer so it owns the screen until the player answers.
- L66 `consent_layer: CanvasLayer`
- L69 `telemetry_uploader: TelemetryUploader` — Background uploader for the telemetry outbox (Stage 2). Does nothing until `telemetry/endpoint` is configured in project settings.
- L71 `audio_manager: AudioManager` — Owns the mixer: applies the player's settings and plays cues from the bank.
- L74 `settings_popup: SettingsPopup` — The options window, built in code and mounted on its own layer (25): above the HUD and the debug palette, below the result cutscene and the consent gate.
- L75 `settings_layer: CanvasLayer`
- L76 `_settings_snapshot: Dictionary = {}`
- L79 `_awaiting_player_action: bool = false`
- L80 `_intent_cache: Dictionary[Unit, Dictionary] = {}`

Public API:
- L146-148 `on_card_played(card: Card, state: GameState) -> void`
- L154-156 `on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void` — Two cards in hand were fused into `result`: the hand plays the merge (the two cards drift into each other from where they were dropped, fold closed, and the mer…
- L161-162 `flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void` — Cards the game selected without asking (auto_top_n / auto_highest) get a short highlight so the player can see what was picked for them. `hostile` is set when a…
- L167-179 `show_battle_result(victory: bool) -> void` — End of battle: the turn loop is parked, so every player control is locked and the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so th…
- L184-189 `play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own actions, lower for chained enemy turns that overlap their animations (see Ga…
- L191-194 `play_unit_ultimate(unit: Unit) -> void`
- L196-204 `show_message(msg: String) -> void`
- L207-214 `show_game_state(state: GameState) -> void`
- L217-221 `show_hand_and_resources(state: GameState) -> void`
- L244-256 `show_enemy_intents(intents: Array[EnemyIntent]) -> void`
- L259-263 `clear_unit_intent(unit: Unit) -> void`
- L290-309 `get_player_action(state: GameState) -> Dictionary`
- L312-335 `ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]`
- L338-366 `ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]`
- L467-471 `open_settings() -> void` — Opens the options window with the current mix, exactly as the top-bar icon does. Tooling seam: the UI snapshot runner captures it without synthesising a click.

Private:
- L92-141 `_ready`
- L224-234 `_update_top_bar`
- L239-241 `_setup_icon_button_hover`
- L266-270 `_apply_cached_intents`
- L273-285 `_apply_intent_to`
- L371-376 `_on_merge_requested`
- L379-384 `_on_card_dropped_on_unit`
- L387-388 `_on_unit_clicked`
- L394-395 `_on_ally_ultimate_requested`
- L399-408 `_sync_overlay_units`
- L411-415 `_highlight_target_candidates`
- L418-425 `_get_unit_ui`
- L428-459 `_sync_unit_row`
- L474-480 `_setup_audio`
- L483-500 `_setup_settings_menu`
- L503-504 `_settings_open`
- L507-513 `_on_settings_button_pressed`
- L516-518 `_on_settings_volume_changed`
- L521-523 `_on_settings_bus_mute_toggled`
- L526-528 `_on_settings_mute_all_toggled`
- L531-533 `_on_settings_mute_unfocused_toggled`
- L536-539 `_on_settings_restore_defaults`
- L542-544 `_on_settings_accepted`
- L547-552 `_on_settings_cancelled`
- L565-566 `_debug_tools_allowed`
- L569-582 `_unhandled_key_input`
- L587-598 `_setup_debug_menu`
- L601-606 `_on_debug_button_pressed`
- L610-613 `_sync_debug_toggle`
- L616-618 `_set_debug_interactive`
- L621-624 `_on_debug_command_requested`
- L627-633 `_refresh_debug_menu`
- L636-639 `_debug_state`
- L643-657 `_debug_snapshot`
- L663-672 `_build_debug_targets`
- L682-697 `_setup_result_overlay`
- L703-705 `_on_restart_requested`
- L709-714 `_debug_target_entry`
- L721-733 `_setup_consent_gate`
- L739-747 `_run_consent_gate`
- L752-758 `_setup_telemetry_uploader`
- L763-765 `_on_game_over_drain`
- L772-777 `_should_prompt_consent`

Uses: AudioManager, BattleOverlayController, BattleResultOverlay, Card, CardIconCatalog, DataLoader, DebugMenuPopup, EnemyIntent, GameDatabase, GameManager, GameState, GameUI, HandBar, SettingsPopup, SoundBank, StatusIconCatalog, TelemetryConsent, TelemetryConsentPopup, TelemetryUploader, TooltipIconCatalog, Unit, UnitData, UnitUI
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/MessageLogTest.gd, GDTest/UiSnapshotTest.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

