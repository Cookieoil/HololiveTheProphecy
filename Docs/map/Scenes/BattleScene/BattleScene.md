<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.gd` — `class_name BattleScene` extends `GameUI`

`666` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends GameUI, 2 signal(s), 11 export(s), 46 function(s)

Sections: GameUI Overrides · Helpers & Interaction Handlers · Debug Menu · Battle Result · Telemetry Consent

Signals:
- L68 `action_decided(action_dict: Dictionary)`
- L69 `unit_selected_for_target(unit: Unit)`

Constants:
- L72 `INTENT_STAGGER: float = 0.08` — seconds between each enemy's intent appearing
- L76 `ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — The two top-bar action buttons draw no button chrome (see BattleScene.tscn), so hovering brightens their icon a little instead, the same cue the ultimate orbs g…

Exports:
- L4 `icon_catalog: CardIconCatalog`
- L5 `status_icon_catalog: StatusIconCatalog`
- L6 `tooltip_icon_catalog: TooltipIconCatalog`
- L7 `unit_ui_scene: PackedScene`
- L8 `turn_dice_progression: Array[int] = []`
- L11 `debug_menu_enabled: bool = true` — Tester tools (the Debug button + F1). Turn off for a build that must not show them. A release export hides them regardless of this flag — see `_debug_tools_allo…
- L14 `victory_icon: Texture2D` — Emblems for the end-of-battle cutscene. Placeholder art until the hand-drawn icons land; the overlay shows them framed above the VICTORY / DEFEAT banner.
- L15 `defeat_icon: Texture2D`
- L18 `fixed_seed_override: int = 0` — Pins the run seed for replay tooling: the dealt hand, the rolls and the enemy intents become identical on every machine. 0 keeps the normal random seed.
- L22 `consent_path_override: String = ""` — Points the telemetry disclosure at a throwaway file instead of the player's real `user://` answer. Set by the UI snapshot runner so a capture never overwrites t…
- L25 `flag_overrides: Dictionary = {}` — Tester/tooling seam: forces staged flags on or off for this battle, on top of the rollout in features.json (see Core/FeatureFlags.gd). Empty in a normal run.

Onready:
- L27 `hand_bar: HandBar`
- L28 `allies_container: HBoxContainer`
- L29 `enemies_container: HBoxContainer`
- L31 `battle_overlay: BattleOverlayController`
- L33 `wave_value_label: Label`
- L34 `dice_value_label: Label`
- L35 `actions_value_label: Label`
- L36 `merges_value_label: Label`
- L37 `deck_value_label: Label`
- L38 `discard_value_label: Label`
- L39 `convert_button: Button`
- L40 `end_turn_button: Button`
- L41 `log_label: RichTextLabel`
- L43 `debug_layer: CanvasLayer`
- L44 `debug_button: Button`

State:
- L46 `game_manager: GameManager`
- L48 `debug_menu: DebugMenuPopup` — Tester overlay, built in code and mounted on `debug_layer`.
- L50 `result_overlay: BattleResultOverlay` — End-of-battle cutscene, built in code and mounted on its own top layer.
- L51 `result_layer: CanvasLayer`
- L55 `result_back_buffer: BackBufferCopy` — Copies the rendered battle into the back buffer, so the cutscene's backdrop shader can grade what is behind it (a CanvasItem screen texture needs a BackBufferCo…
- L58 `consent_popup: TelemetryConsentPopup` — First-launch telemetry disclosure, built in code and mounted on its own top layer so it owns the screen until the player answers.
- L59 `consent_layer: CanvasLayer`
- L62 `telemetry_uploader: TelemetryUploader` — Background uploader for the telemetry outbox (Stage 2). Does nothing until `telemetry/endpoint` is configured in project settings.
- L65 `_awaiting_player_action: bool = false`
- L66 `_intent_cache: Dictionary[Unit, Dictionary] = {}`

Public API:
- L129-131 `on_card_played(card: Card, state: GameState) -> void`
- L137-139 `on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void` — Two cards in hand were fused into `result`: the hand plays the merge (the two cards drift into each other from where they were dropped, fold closed, and the mer…
- L144-145 `flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void` — Cards the game selected without asking (auto_top_n / auto_highest) get a short highlight so the player can see what was picked for them. `hostile` is set when a…
- L150-162 `show_battle_result(victory: bool) -> void` — End of battle: the turn loop is parked, so every player control is locked and the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so th…
- L167-172 `play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0) -> void` — `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own actions, lower for chained enemy turns that overlap their animations (see Ga…
- L174-177 `play_unit_ultimate(unit: Unit) -> void`
- L179-187 `show_message(msg: String) -> void`
- L190-197 `show_game_state(state: GameState) -> void`
- L200-204 `show_hand_and_resources(state: GameState) -> void`
- L227-239 `show_enemy_intents(intents: Array[EnemyIntent]) -> void`
- L242-246 `clear_unit_intent(unit: Unit) -> void`
- L273-292 `get_player_action(state: GameState) -> Dictionary`
- L295-318 `ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]`
- L321-349 `ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]`

Private:
- L78-124 `_ready`
- L207-217 `_update_top_bar`
- L222-224 `_setup_icon_button_hover`
- L249-253 `_apply_cached_intents`
- L256-268 `_apply_intent_to`
- L354-359 `_on_merge_requested`
- L362-367 `_on_card_dropped_on_unit`
- L370-371 `_on_unit_clicked`
- L377-378 `_on_ally_ultimate_requested`
- L382-391 `_sync_overlay_units`
- L394-398 `_highlight_target_candidates`
- L401-408 `_get_unit_ui`
- L411-442 `_sync_unit_row`
- L456-457 `_debug_tools_allowed`
- L460-469 `_unhandled_key_input`
- L474-485 `_setup_debug_menu`
- L488-493 `_on_debug_button_pressed`
- L497-500 `_sync_debug_toggle`
- L503-505 `_set_debug_interactive`
- L508-511 `_on_debug_command_requested`
- L514-520 `_refresh_debug_menu`
- L523-526 `_debug_state`
- L530-544 `_debug_snapshot`
- L550-559 `_build_debug_targets`
- L569-584 `_setup_result_overlay`
- L590-592 `_on_restart_requested`
- L596-601 `_debug_target_entry`
- L608-620 `_setup_consent_gate`
- L626-634 `_run_consent_gate`
- L639-645 `_setup_telemetry_uploader`
- L650-652 `_on_game_over_drain`
- L659-664 `_should_prompt_consent`

Uses: BattleOverlayController, BattleResultOverlay, Card, CardIconCatalog, DataLoader, DebugMenuPopup, EnemyIntent, GameDatabase, GameManager, GameState, GameUI, HandBar, StatusIconCatalog, TelemetryConsent, TelemetryConsentPopup, TelemetryUploader, TooltipIconCatalog, Unit, UnitData, UnitUI
Used by: GDTest/BattleEndTest.gd, GDTest/DebugMenuTest.gd, GDTest/MessageLogTest.gd, GDTest/UiSnapshotTest.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

