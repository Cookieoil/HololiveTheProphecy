class_name BattleScene
extends GameUI

@export var icon_catalog: CardIconCatalog
@export var status_icon_catalog: StatusIconCatalog
@export var tooltip_icon_catalog: TooltipIconCatalog
## Moment id -> cue, so a designer can author sounds without touching code.
@export var sound_bank: SoundBank
@export var unit_ui_scene: PackedScene = preload("res://Scenes/BattleUnit/UnitUI.tscn")
@export var turn_dice_progression: Array[int] = []
## Tester tools (the Debug button + F1). Turn off for a build that must not show them.
## A release export hides them regardless of this flag — see `_debug_tools_allowed`.
@export var debug_menu_enabled: bool = true
## Emblems for the end-of-battle cutscene. Placeholder art until the hand-drawn
## icons land; the overlay shows them framed above the VICTORY / DEFEAT banner.
@export var victory_icon: Texture2D = preload("res://Scenes/BattleScene/Assets/icon2.png")
@export var defeat_icon: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")
## Pins the run seed for replay tooling: the dealt hand, the rolls and the enemy
## intents become identical on every machine. 0 keeps the normal random seed.
@export var fixed_seed_override: int = 0
## Points the telemetry disclosure at a throwaway file instead of the player's real
## `user://` answer. Set by the UI snapshot runner so a capture never overwrites the
## developer's stored consent. Empty keeps the normal path.
@export var consent_path_override: String = ""
## Points the audio mix at a throwaway file instead of the player's real `user://`
## answer. Set by the UI snapshot runner so a capture never overwrites the
## developer's stored mix. Empty keeps the normal path.
@export var audio_settings_path_override: String = ""
## Points the keyboard bindings at a throwaway file instead of the player's real
## `user://` answer. Set by the tooling runners so a capture or a playtest never
## overwrites the developer's stored binds. Empty keeps the normal path.
@export var hotkey_settings_path_override: String = ""
## Points the gamepad bindings at a throwaway file instead of the player's real
## `user://` answer. Set by the tooling runners so a playtest never overwrites the
## developer's stored bindings. Empty keeps the normal path.
@export var controller_settings_path_override: String = ""
## Redirects both display records into a throwaway folder so tooling never overwrites
## the developer's stored preferences. Empty keeps the normal `user://` paths.
@export var display_settings_dir_override: String = ""
## Forces Steam Input detection off (0) or on (1) for this battle; -1 keeps the real
## probe. A tooling seam, so a snapshot can photograph both halves of the Controller page.
@export var steam_input_override: int = -1
## Points the language record at a throwaway file instead of the player's real
## `user://` answer. Set by the tooling runners so a capture or a playtest never
## overwrites the developer's stored language. Empty keeps the normal path.
@export var language_settings_path_override: String = ""
## Tester/tooling seam: forces staged flags on or off for this battle, on top of the
## rollout in features.json (see Core/FeatureFlags.gd). Empty in a normal run.
@export var flag_overrides: Dictionary = {}

@onready var hand_bar: HandBar = $HUD/HandBar
@onready var allies_container: HBoxContainer = $EntityOverlay/AlliesRow
@onready var enemies_container: HBoxContainer = $EntityOverlay/EnemiesRow

@onready var battle_overlay: BattleOverlayController = $BattleOverlay

@onready var wave_value_label: Label = $HUD/TopBar/Margin/HBox/LeftGroup/WaveStat/Value
@onready var dice_value_label: Label = $HUD/TopBar/Margin/HBox/LeftGroup/DiceStat/Value
@onready var actions_value_label: Label = $HUD/TopBar/Margin/HBox/CenterGroup/ActionsStat/Value
@onready var merges_value_label: Label = $HUD/TopBar/Margin/HBox/CenterGroup/MergesStat/Value
@onready var deck_value_label: Label = $HUD/TopBar/Margin/HBox/CenterGroup/DeckStat/Value
@onready var discard_value_label: Label = $HUD/TopBar/Margin/HBox/CenterGroup/DiscardStat/Value
@onready var convert_button: Button = $HUD/TopBar/Margin/HBox/RightGroup/ConvertButton
@onready var end_turn_button: Button = $HUD/TopBar/Margin/HBox/RightGroup/EndTurnButton
@onready var settings_button: Button = $HUD/TopBar/Margin/HBox/RightGroup/SettingsButton
@onready var log_label: RichTextLabel = $HUD/MessageLog

@onready var debug_layer: CanvasLayer = $DebugLayer
@onready var debug_button: Button = $DebugLayer/DebugButton

var game_manager: GameManager
## Tester overlay, built in code and mounted on `debug_layer`.
var debug_menu: DebugMenuPopup
## End-of-battle cutscene, built in code and mounted on its own top layer.
var result_overlay: BattleResultOverlay
var result_layer: CanvasLayer
## Copies the rendered battle into the back buffer, so the cutscene's backdrop
## shader can grade what is behind it (a CanvasItem screen texture needs a
## BackBufferCopy drawn in front of the reader).
var result_back_buffer: BackBufferCopy
## First-launch telemetry disclosure, built in code and mounted on its own top layer so it owns
## the screen until the player answers. `consent_gate` owns the popup, the layer and the
## uploader; the field below is the popup itself, which every playtest clicks.
var consent_gate: ConsentGateBinding = ConsentGateBinding.new()
var consent_popup: TelemetryConsentPopup
## Owns the mixer: applies the player's settings and plays cues from the bank.
var audio_manager: AudioManager
## The player's keyboard bindings, plus the quick-cast rules. Loaded from a
## throwaway file when `hotkey_settings_path_override` is set.
var hotkey_settings: HotkeySettings
## Turns a key press into a battle decision. The only path a keybind takes, so a
## hotkey is validated by the same turn loop as a mouse click.
var hotkeys: BattleHotkeyController
## Everything the controller half of the options window owns: the bindings record,
## the Steam Input status and the pad's route into the turn loop.
var controller_options: ControllerOptionBinding = ControllerOptionBinding.new()
## The display and accessibility halves of the options window: both records and the overlay.
var display_options: DisplayOptionBinding = DisplayOptionBinding.new()
## The General page of the options window: the language record and its preview copy.
var general_options: GeneralOptionBinding = GeneralOptionBinding.new()
## The pause menu the top bar's Settings icon and the Escape key raise: Resume, Settings,
## Give Up and Save and Quit. Built in code and mounted on its own layer (24).
var pause_menu: PauseMenuBinding = PauseMenuBinding.new()
## The multi-plane backdrop and its camera (Core/Stage/), one call per moment it answers.
var stage_binding: StageBinding = StageBinding.new()
## The options window, built in code and mounted on its own layer (25): above the
## HUD and the debug palette, below the result cutscene and the consent gate.
var settings_popup: SettingsPopup
var settings_layer: CanvasLayer
var _settings_snapshot: Dictionary = {}
var _settings_hotkey_snapshot: Dictionary = {}
## The units a pending `ask_pick_targets()` prompt is offering, empty when no
## prompt is open. Read by BattleHotkeyController so a prompt can be answered by
## pressing a slot key instead of clicking the unit.
var target_candidates: Array[Unit] = []
# True only while GameManager awaits a player action: the one window in which a
# debug tool may be applied, because the turn loop is sitting on the action queue.
var _awaiting_player_action: bool = false
# A Give Up asked for while the board was not parked on the player's action. Spent by
# `get_player_action()` at the next decision - see `request_give_up()`.
var _give_up_pending: bool = false
var _intent_cache: Dictionary[Unit, Dictionary] = {}

signal action_decided(action_dict: Dictionary)
signal unit_selected_for_target(unit: Unit)

## seconds between each enemy's intent appearing
const INTENT_STAGGER: float = 0.08
## Staged feature flag that bounds the combat hotkeys (Core/FeatureFlags.gd). Off
## for a run that is not in the canary, so the control path is untouched and
## rollback is one JSON edit.
const HOTKEY_FLAG: String = "combat_hotkeys"
## Staged feature flag that bounds gamepad play (Core/FeatureFlags.gd).
const CONTROLLER_FLAG: String = "controller_support"
## The two top-bar action buttons draw no button chrome (see BattleScene.tscn), so hovering
## brightens their icon a little instead, the same cue the ultimate orbs give their
## portrait. Above 1.0 the icon lights up; white is the resting state.
const ICON_BUTTON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)

func _ready() -> void:
	if status_icon_catalog == null:
		status_icon_catalog = StatusIconCatalog.new()
	if tooltip_icon_catalog == null:
		tooltip_icon_catalog = TooltipIconCatalog.new()

	end_turn_button.pressed.connect(func() -> void: action_decided.emit({"type": "end_turn"}))
	convert_button.pressed.connect(func() -> void: action_decided.emit({"type": "convert"}))
	_setup_icon_button_hover(convert_button)
	_setup_icon_button_hover(end_turn_button)
	_setup_icon_button_hover(settings_button)
	hand_bar.merge_requested.connect(_on_merge_requested)
	_setup_audio()
	_setup_hotkeys()
	_setup_settings_menu()
	_setup_controller()
	_setup_debug_menu()
	_setup_result_overlay()
	_setup_consent_gate()

	game_manager = GameManager.new()
	add_child(game_manager)

	# wire overlay right after game_manager exists, before setup_game
	# so that show_game_state() -> _sync_overlay_units() has a valid overlay
	battle_overlay.setup(game_manager, icon_catalog, tooltip_icon_catalog)
	battle_overlay.ally_ultimate_requested.connect(_on_ally_ultimate_requested)
	pause_menu.setup(self)
	stage_binding.setup(self)

	var db: GameDatabase = DataLoader.db()
	var ally_ids: Array = db.config.get("allies", ["striker", "healer", "buff"])
	var ally_data: Array[UnitData] = []
	for id: String in ally_ids:
		if db.units.has(id):
			var ud: UnitData = db.units[id]
			ally_data.append(ud)

	var config: Dictionary = db.config.duplicate()
	if not turn_dice_progression.is_empty():
		config["dice_progression"] = turn_dice_progression
	# Replay tooling can pin the deal and the rolls; 0 keeps the random seed.
	if fixed_seed_override != 0:
		config["seed"] = fixed_seed_override
	# The state resolves its own flags from the registry plus any override, bucketed
	# on the run seed, so a staged experiment is reproducible run to run.
	config["flag_definitions"] = db.flags
	config["flag_overrides"] = flag_overrides

	# Ask for telemetry consent before the run starts, so a first-session "Agree"
	# captures turn 1 and a "Decline" never buffers a single decision.
	await consent_gate.run()
	# A stored run is offered before the first wave spawns, so an interrupted one continues.
	if await RunSaveBinding.new().begin_run(self, game_manager, db, ally_data, config):
		general_options.refresh_staged_flags()


#region GameUI Overrides

func on_card_played(card: Card, state: GameState) -> void:
	hand_bar.remove_card(card)   # animated collapse
	_update_top_bar(state)       # Actions counter updates immediately too

## Two cards in hand were fused into `result`: the hand plays the merge (the two
## cards drift into each other from where they were dropped, fold closed, and the
## merged card opens back out of that fold), then the merge counter updates
## immediately so the top bar never lags the animation.
func on_cards_merged(source_a: Card, source_b: Card, result: Card, state: GameState) -> void:
	hand_bar.play_merge(source_a, source_b, result, state.hand)
	_update_top_bar(state)

## Cards the game selected without asking (auto_top_n / auto_highest) get a
## short highlight so the player can see what was picked for them.
## `hostile` is set when an enemy caused the change; those cards flash red.
func flash_auto_selected_cards(cards: Array[Card], hostile: bool = false) -> void:
	await hand_bar.flash_auto_selected(cards, hostile)

## End of battle: the turn loop is parked, so every player control is locked and
## the Victory / Defeat cutscene takes over the screen. Awaited by GameManager, so
## the loop only finishes once the banner has settled in.
func show_battle_result(victory: bool) -> void:
	end_turn_button.disabled = true
	convert_button.disabled = true
	battle_overlay.set_player_turn_interactive(false)
	stage_binding.release_to_neutral()
	if debug_menu != null and debug_menu.is_open():
		debug_menu.close_menu()
		_sync_debug_toggle()
	if result_overlay == null:
		return
	# Clear the stage first: the Moxie rails are combat chrome, so they step off
	# before the cutscene takes the screen.
	await battle_overlay.retreat_for_result()
	await result_overlay.play_cutscene(victory)

## `lead` is the fraction of the skill animation to wait for: 1.0 for the player's own
## actions, lower for chained enemy turns; `skill` and `targets` pick the camera move.
func play_unit_skill(unit: Unit, skill_index: int, rank: int = 0, lead: float = 1.0, skill: SkillData = null, targets: Array[Unit] = [], is_merged: bool = false) -> void:
	var unit_ui := _get_unit_ui(unit)
	if unit_ui == null:
		push_warning("BattleScene.play_unit_skill(): no UnitUI found for %s" % unit)
		return
	stage_binding.play_skill_cue(unit_ui, targets, skill, is_merged, skill_index, rank)
	await unit_ui.play_skill_animation(skill_index, rank, lead)


func play_unit_ultimate(unit: Unit, targets: Array[Unit] = [], skill: SkillData = null) -> void:
	var uui := _get_unit_ui(unit)  # existing Unit -> UnitUI lookup
	if uui == null:
		return
	stage_binding.play_skill_ultimate(uui, targets, skill)
	await uui.play_ultimate_animation()

func show_message(msg: String) -> void:
	# The message log is authored in BBCode (ColorUtils.colorize and the help text),
	# so it must be parsed as rich text and the line centred, which a Label could do
	# with a property but a RichTextLabel cannot.
	log_label.text = "[center]%s[/center]" % msg
	var t := create_tween()
	t.tween_property(log_label, "modulate:a", 1.0, 0.1)
	t.tween_interval(1.8)
	t.tween_property(log_label, "modulate:a", 0.0, 0.4)


func show_game_state(state: GameState) -> void:
	hand_bar.game_state = state
	hand_bar.set_hand(state.hand)
	_update_top_bar(state)
	_sync_unit_row(enemies_container, state.enemies, false)
	_sync_unit_row(allies_container, state.allies, true)
	_sync_overlay_units()   # refresh A1/A2/A3 & E1/E2/E3 rails
	_refresh_debug_menu(state)
	stage_binding.apply_flag(state)


func show_hand_and_resources(state: GameState) -> void:
	_update_top_bar(state)
	hand_bar.game_state = state
	hand_bar.set_hand(state.hand)
	_refresh_debug_menu(state)


func _update_top_bar(state: GameState) -> void:
	if state == null:
		return
	var wave_num: int = state.current_wave + 1

	wave_value_label.text = str(wave_num)
	dice_value_label.text = str(state.get_dice_size(state.turn_number))
	actions_value_label.text = str(state.actions_left)
	merges_value_label.text = str(state.merges_left)
	deck_value_label.text = str(state.deck.size())
	discard_value_label.text = str(state.discard.size())


# The top-bar action buttons are flat icons, so they light up while the pointer is over
# them instead of drawing a hover chrome - the cue that they are clickable.
func _setup_icon_button_hover(button: Button) -> void:
	button.mouse_entered.connect(func() -> void: button.self_modulate = ICON_BUTTON_HOVER_TINT)
	button.mouse_exited.connect(func() -> void: button.self_modulate = Color.WHITE)


func show_enemy_intents(intents: Array[EnemyIntent]) -> void:
	_intent_cache.clear()
	for i in intents.size():
		var intent := intents[i]
		_intent_cache[intent.enemy] = {
			"text": "Roll %d: %s" % [intent.effective_value, intent.skill.skill_name],
			"categories": intent.skill.get_active_categories(intent.condition_met),
			"order": i,
		}
	_apply_cached_intents()

	battle_overlay.sync_enemy_intent_previews()


func clear_unit_intent(unit: Unit) -> void:
	_intent_cache.erase(unit)  # so a later row rebuild can't bring it back
	var u_ui := _get_unit_ui(unit)
	if u_ui:
		u_ui.clear_intent(true)


func _apply_cached_intents() -> void:
	for child in enemies_container.get_children():
		var u_ui := child as UnitUI
		if u_ui and not u_ui.is_queued_for_deletion():
			_apply_intent_to(u_ui)


func _apply_intent_to(u_ui: UnitUI) -> void:
	var entry: Dictionary = _intent_cache.get(u_ui.unit, {})
	if entry.is_empty() or u_ui.unit.is_dead:
		u_ui.clear_intent()
	else:
		var intent_text: String = entry["text"]
		var intent_cats: PackedStringArray = entry["categories"]
		var intent_order: int = entry["order"]
		u_ui.show_intent(
			intent_text,
			intent_cats,
			intent_order * INTENT_STAGGER
		)


func get_player_action(state: GameState) -> Dictionary:
	await stage_binding.release_and_wait()
	end_turn_button.disabled = false
	convert_button.disabled = false

	battle_overlay.set_player_turn_interactive(true)
	# Debug tools unlock here and nowhere else: this is the one moment the turn
	# loop is parked on the action queue and can accept another action.
	_awaiting_player_action = true
	_set_debug_interactive(true)
	_refresh_debug_menu(state)

	# A Give Up pressed while an enemy turn or a skill prompt still had the board went into
	# this flag; it is spent here, at the one moment the turn machine is listening.
	var action: Dictionary
	if _give_up_pending:
		action = {"type": "give_up"}
	else:
		action = await action_decided
	_give_up_pending = false

	_awaiting_player_action = false
	_set_debug_interactive(false)
	battle_overlay.set_player_turn_interactive(false)
	end_turn_button.disabled = true
	convert_button.disabled = true
	if hotkeys != null:
		hotkeys.clear_selection()
	controller_options.clear_selection()
	return action


func ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]:
	if units.is_empty():
		return []
	if units.size() <= count:
		return units.duplicate()

	await stage_binding.release_and_wait()
	show_message("Click %d target(s) to attack!" % count)
	_highlight_target_candidates(units, true)

	var chosen: Array[Unit] = []
	var available: Array[Unit] = units.duplicate()
	target_candidates = units.duplicate()

	while chosen.size() < count and not available.is_empty():
		var picked: Unit = await unit_selected_for_target
		if available.has(picked):
			chosen.append(picked)
			available.erase(picked)
			var u_ui := _get_unit_ui(picked)
			if u_ui:
				u_ui.set_target_highlight(false)

	target_candidates = []
	_highlight_target_candidates(units, false)
	return chosen


func ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]:
	if cards.is_empty():
		return []
	if cards.size() <= count:
		# Nothing to choose: the game takes every matching card, so flash them
		# instead of a prompt to show the player which cards were selected.
		var auto_picked: Array[Card] = cards.duplicate()
		await flash_auto_selected_cards(auto_picked)
		return auto_picked

	show_message("Click %d card(s) in hand!" % count)
	var chosen: Array[Card] = []
	var available: Array[Card] = cards.duplicate()
	hand_bar.set_pick_candidates(available, true)

	while chosen.size() < count and not available.is_empty():
		var picked: Card = await hand_bar.card_clicked
		if not available.has(picked):
			continue
		chosen.append(picked)
		available.erase(picked)
		# Already-picked cards go dark while the remaining candidates keep glowing
		# until the last requested card has been chosen.
		hand_bar.set_pick_candidates(available, true)
		if chosen.size() < count:
			show_message("Click %d more card(s) in hand!" % (count - chosen.size()))

	hand_bar.set_pick_candidates([], false)
	return chosen
#endregion


#region Helpers & Interaction Handlers

func _on_merge_requested(card_a: Card, card_b: Card) -> void:
	action_decided.emit({
		"type": "merge",
		"card_a": card_a,
		"card_b": card_b
	})


func _on_card_dropped_on_unit(card: Card, unit: Unit) -> void:
	action_decided.emit({
		"type": "play",
		"card": card,
		"target_ally": unit
	})


func _on_unit_clicked(unit: Unit) -> void:
	unit_selected_for_target.emit(unit)


func _on_ally_ultimate_requested(ally: Unit) -> void:
	action_decided.emit({"type": "ultimate", "caster": ally})


func _sync_overlay_units() -> void:
	var ally_uis: Array[UnitUI] = []
	for child in allies_container.get_children():
		if child is UnitUI:
			ally_uis.append(child)
	var enemy_uis: Array[UnitUI] = []
	for child in enemies_container.get_children():
		if child is UnitUI:
			enemy_uis.append(child)
	battle_overlay.rebuild_for_units(ally_uis, enemy_uis)


func _highlight_target_candidates(units: Array[Unit], active: bool) -> void:
	for u in units:
		var u_ui := _get_unit_ui(u)
		if u_ui:
			u_ui.set_target_highlight(active)


func _get_unit_ui(target_unit: Unit) -> UnitUI:
	var containers: Array[HBoxContainer] = [enemies_container, allies_container]
	for container: HBoxContainer in containers:
		for child: Node in container.get_children():
			var u_ui: UnitUI = child as UnitUI
			if u_ui and not u_ui.is_queued_for_deletion() and u_ui.unit == target_unit:
				return u_ui
	return null


func _sync_unit_row(container: HBoxContainer, units: Array[Unit], is_ally: bool) -> void:
	var total: int = units.size()

	# Reuse existing UnitUI nodes if they already match the current units
	if container.get_child_count() == total:
		var same_units: bool = true
		for idx: int in total:
			var data_idx: int = idx if is_ally else (total - 1 - idx)
			var u_ui: UnitUI = container.get_child(idx) as UnitUI
			if u_ui == null or u_ui.unit != units[data_idx]:
				same_units = false
				break
		if same_units:
			return

	for child: Node in container.get_children():
		child.queue_free()

	for idx: int in total:
		var data_idx: int = idx if is_ally else (total - 1 - idx)
		var unit: Unit = units[data_idx]
		var card_ui: UnitUI = unit_ui_scene.instantiate() as UnitUI
		container.add_child(card_ui)
		card_ui.setup(unit, icon_catalog, status_icon_catalog)
		card_ui.play_intro(idx * 0.1)
		card_ui.set_staggered(data_idx == 1)

		if is_ally:
			card_ui.card_dropped_on_unit.connect(_on_card_dropped_on_unit)
		else:
			_apply_intent_to(card_ui)
		card_ui.unit_clicked.connect(_on_unit_clicked)

#endregion


#region Settings Menu
## Opens the options window with the current mix, exactly as the top-bar icon does.
## Tooling seam: the UI snapshot runner captures it without synthesising a click.
func open_settings() -> void:
	if settings_popup == null or settings_popup.is_open():
		return
	_settings_snapshot = audio_manager.settings.to_dict()
	_settings_hotkey_snapshot = hotkey_settings.to_dict()
	settings_popup.open_with(_settings_snapshot)
	settings_popup.refresh_hotkeys(hotkey_settings)
	controller_options.open()


## Opens the pause menu when it is closed and closes it when it is open. The settings hotkey
## and the top-bar icon both land here, so the two routes can never disagree about the
## window's state.
func toggle_settings() -> void:
	_on_settings_button_pressed()


## True only while GameManager is parked on the player-action queue: the one
## window in which the keyboard may submit an action.
func is_awaiting_player_action() -> bool:
	return _awaiting_player_action


## Ends the run as a Defeat because the player asked to stop. A board parked on the player's
## action ends through the same queue a real decision uses, so the turn machine is the only
## thing that closes a run; anywhere else (mid enemy turn, inside a skill prompt) the request
## is spent at the player's next decision, because a turn half-resolved is not a state to end
## a run on.
func request_give_up() -> void:
	if _awaiting_player_action:
		action_decided.emit({"type": "give_up"})
		return
	_give_up_pending = true


## Writes the run where it stands and closes the game.
##
## The checkpoint is only refreshed while the board is parked on the player's answer, so
## quitting during an enemy turn keeps the snapshot taken at the player's last decision
## instead of freezing a half-resolved round (ADR-0009) - the run the player was in.
func save_and_quit() -> void:
	pause_menu.close()
	if game_manager != null:
		game_manager.checkpoint_now()
	pause_menu.quit_game()


func _setup_hotkeys() -> void:
	var path: String = hotkey_settings_path_override
	if path.is_empty():
		path = HotkeySettings.DEFAULT_PATH
	hotkey_settings = HotkeySettings.new(path)
	hotkeys = BattleHotkeyController.new()
	hotkeys.setup(self, hotkey_settings)


func _setup_controller() -> void:
	controller_options.setup(self, controller_settings_path_override, steam_input_override)


func _combat_hotkeys_active() -> bool:
	var state: GameState = _debug_state()
	if state == null:
		return false
	return FeatureFlags.is_active(state.flags, HOTKEY_FLAG)


func _setup_audio() -> void:
	audio_manager = AudioManager.new()
	audio_manager.name = "AudioManager"
	if not audio_settings_path_override.is_empty():
		audio_manager.configure_storage_path(audio_settings_path_override)
	audio_manager.configure_bank(sound_bank)
	add_child(audio_manager)


func _setup_settings_menu() -> void:
	settings_layer = CanvasLayer.new()
	settings_layer.name = "SettingsLayer"
	settings_layer.layer = 25
	add_child(settings_layer)

	settings_popup = SettingsPopup.new()
	settings_popup.name = "SettingsPopup"
	settings_popup.volume_changed.connect(_on_settings_volume_changed)
	settings_popup.bus_mute_toggled.connect(_on_settings_bus_mute_toggled)
	settings_popup.mute_all_toggled.connect(_on_settings_mute_all_toggled)
	settings_popup.mute_unfocused_toggled.connect(_on_settings_mute_unfocused_toggled)
	settings_popup.restore_defaults_requested.connect(_on_settings_restore_defaults)
	settings_popup.accepted.connect(_on_settings_accepted)
	settings_popup.cancelled.connect(_on_settings_cancelled)
	settings_popup.hotkey_bound.connect(_on_settings_hotkey_bound)
	settings_popup.hotkey_quick_cast_toggled.connect(_on_settings_hotkey_quick_cast_toggled)
	settings_popup.hotkey_quick_cast_all.connect(_on_settings_hotkey_quick_cast_all)
	settings_popup.hotkey_indicator_toggled.connect(_on_settings_hotkey_indicator_toggled)
	settings_popup.hotkey_switch_on_press_toggled.connect(_on_settings_hotkey_switch_on_press_toggled)
	settings_layer.add_child(settings_popup)
	display_options.setup(self, settings_popup, display_settings_dir_override)
	general_options.setup(self, settings_popup, language_settings_path_override)

	settings_button.pressed.connect(_on_settings_button_pressed)


func _on_settings_button_pressed() -> void:
	if pause_menu.is_open():
		pause_menu.close()
		return
	if settings_popup != null and settings_popup.is_open():
		settings_popup.cancel()
		return
	if pause_menu.open():
		return
	open_settings()


func _on_settings_volume_changed(bus: String, linear: float) -> void:
	audio_manager.settings.set_volume(bus, linear)
	audio_manager.apply_settings()


func _on_settings_bus_mute_toggled(bus: String, muted: bool) -> void:
	audio_manager.settings.set_bus_muted(bus, muted)
	audio_manager.apply_settings()


func _on_settings_mute_all_toggled(muted: bool) -> void:
	audio_manager.settings.mute_all = muted
	audio_manager.apply_settings()


func _on_settings_mute_unfocused_toggled(muted: bool) -> void:
	audio_manager.settings.mute_when_unfocused = muted
	audio_manager.apply_settings()


func _on_settings_restore_defaults() -> void:
	audio_manager.settings.restore_defaults()
	audio_manager.apply_settings()
	settings_popup.refresh(audio_manager.settings.to_dict())
	hotkey_settings.restore_defaults()
	settings_popup.refresh_hotkeys(hotkey_settings)
	controller_options.restore_defaults()


func _on_settings_accepted() -> void:
	audio_manager.settings.save_to_path()
	hotkey_settings.save_to_path()
	controller_options.save()
	_settings_snapshot = {}
	_settings_hotkey_snapshot = {}


func _on_settings_cancelled() -> void:
	if not _settings_snapshot.is_empty():
		audio_manager.settings.apply_dict(_settings_snapshot)
		audio_manager.apply_settings()
	if not _settings_hotkey_snapshot.is_empty():
		hotkey_settings.apply_dict(_settings_hotkey_snapshot)
	controller_options.restore()
	_settings_snapshot = {}
	_settings_hotkey_snapshot = {}


func _on_settings_hotkey_bound(action_id: String, keycode: Key) -> void:
	hotkey_settings.bind_key(action_id, keycode)
	settings_popup.refresh_hotkeys(hotkey_settings)


func _on_settings_hotkey_quick_cast_toggled(action_id: String, enabled: bool) -> void:
	hotkey_settings.set_quick_cast(action_id, enabled)
	settings_popup.refresh_hotkeys(hotkey_settings)


func _on_settings_hotkey_quick_cast_all(enabled: bool) -> void:
	hotkey_settings.set_all_quick_cast(enabled)
	settings_popup.refresh_hotkeys(hotkey_settings)


func _on_settings_hotkey_indicator_toggled(enabled: bool) -> void:
	hotkey_settings.show_cast_indicator = enabled


func _on_settings_hotkey_switch_on_press_toggled(enabled: bool) -> void:
	hotkey_settings.switch_card_on_press = enabled
#endregion


#region Debug Menu
# Tester overlay (Debug button + F1). Everything it asks for is routed through the
# normal action queue, so a debug tool is handled by exactly the same turn-loop code
# as a real action and can never desynchronise the wave machine, the enemy intents
# or the HUD.
#
# The overlay only ever exists in a debug build: `_debug_tools_allowed()` combines the
# inspector toggle with the build type and with "no launch modal owns the screen", so a release
# export cannot mount the panel or emit a "debug" action even if `debug_menu_enabled` was left on.
func _debug_tools_allowed() -> bool:
	return debug_menu_enabled and GameManager.debug_tools_enabled() \
		and not RunSaveBinding.offer_is_open(self)


func _unhandled_key_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_ESCAPE and settings_popup != null and settings_popup.is_open():
		get_viewport().set_input_as_handled()
		settings_popup.cancel()
		return
	# An open pause menu owns the keyboard: Escape steps it back and nothing below reaches
	# the board, the tester palette or a combat hotkey.
	if pause_menu.is_open():
		if key_event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			pause_menu.back()
		return
	if hotkeys != null and _combat_hotkeys_active() and hotkeys.handle_key(key_event):
		get_viewport().set_input_as_handled()
		return
	if not _debug_tools_allowed():
		return
	if key_event.keycode != KEY_F1:
		return
	get_viewport().set_input_as_handled()
	_on_debug_button_pressed()


func _unhandled_input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	if pad and controller_options.handle_event(event):
		get_viewport().set_input_as_handled()


# Builds the tester overlay. The panel is created in code, so the battle scene has
# no extra nodes to keep in sync and the .tscn only carries the toggle button.
func _setup_debug_menu() -> void:
	if not _debug_tools_allowed():
		debug_layer.visible = false
		return

	debug_menu = DebugMenuPopup.new()
	debug_menu.debug_command_requested.connect(_on_debug_command_requested)
	debug_menu.menu_closed.connect(_sync_debug_toggle)
	debug_layer.add_child(debug_menu)

	debug_button.pressed.connect(_on_debug_button_pressed)
	_sync_debug_toggle()


func _on_debug_button_pressed() -> void:
	if debug_menu == null:
		return
	debug_menu.toggle_menu()
	_sync_debug_toggle()
	_refresh_debug_menu()


# The panel can close itself, so the toggle's arrow always matches its state.
func _sync_debug_toggle() -> void:
	if debug_menu == null or debug_button == null:
		return
	debug_button.text = "Debug ▾" if debug_menu.is_open() else "Debug ▴"


func _set_debug_interactive(interactive: bool) -> void:
	if debug_menu != null:
		debug_menu.set_gameplay_enabled(interactive)


func _on_debug_command_requested(command: String, args: Dictionary) -> void:
	if debug_menu == null or not _debug_tools_allowed() or not _awaiting_player_action:
		return
	action_decided.emit({"type": "debug", "command": command, "args": args})


func _refresh_debug_menu(state: GameState = null) -> void:
	if debug_menu == null:
		return
	var live_state: GameState = state if state != null else _debug_state()
	if live_state == null:
		return
	debug_menu.refresh(_debug_snapshot(live_state), _build_debug_targets(live_state))


func _debug_state() -> GameState:
	if game_manager == null or not is_instance_valid(game_manager):
		return null
	return game_manager.state


# Read-only numbers for the panel, built here so the panel needs no game access.
func _debug_snapshot(state: GameState) -> Dictionary:
	return {
		"hand": state.hand.size(),
		"max_hand": state.max_hand_size,
		"deck": state.deck.size(),
		"discard": state.discard.size(),
		"actions": state.actions_left,
		"merges": state.merges_left,
		"turn": state.turn_number + 1,
		"wave": state.current_wave + 1,
		"waves": state.wave_definitions.size(),
		"dice_size": state.get_dice_size(state.turn_number),
		"next_bonus": state.next_skill_bonus,
		"flags": state.flag_report(),
	}


# Target list for the Units tab: both rows plus every individual slot. The payload
# is scope + slot, so the panel never holds a Unit reference that a wave respawn
# could leave stale.
func _build_debug_targets(state: GameState) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	targets.append({"label": "All allies", "scope": DebugMenuPopup.Scope.ALLIES, "slot": -1})
	targets.append({"label": "All enemies", "scope": DebugMenuPopup.Scope.ENEMIES, "slot": -1})
	targets.append({"label": "Every unit", "scope": DebugMenuPopup.Scope.ALL, "slot": -1})
	for i: int in state.allies.size():
		targets.append(_debug_target_entry("A%d" % (i + 1), state.allies[i], i, true))
	for i: int in state.enemies.size():
		targets.append(_debug_target_entry("E%d" % (i + 1), state.enemies[i], i, false))
	return targets


func _debug_target_entry(code: String, unit: Unit, slot: int, is_ally: bool) -> Dictionary:
	return {
		"label": "%s %s%s" % [code, unit.data.display_name, " (dead)" if unit.is_dead else ""],
		"scope": DebugMenuPopup.Scope.ALLIES if is_ally else DebugMenuPopup.Scope.ENEMIES,
		"slot": slot,
	}
#endregion


#region Battle Result
# Builds the end-of-battle cutscene in code and mounts it on its own CanvasLayer.
# Layer 30 sits above the HUD (2), the Moxie rails (3), the tooltip layer (10) and
# the debug palette (20), so the result banner owns the screen and no leftover
# glow or tooltip can draw over it. Built in code for the same reason as the
# debug menu: the .tscn carries no extra nodes to keep in sync.
func _setup_result_overlay() -> void:
	result_layer = CanvasLayer.new()
	result_layer.name = "ResultLayer"
	result_layer.layer = 30
	add_child(result_layer)

	result_back_buffer = BackBufferCopy.new()
	result_back_buffer.name = "ResultBackBuffer"
	result_back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	result_layer.add_child(result_back_buffer)

	result_overlay = BattleResultOverlay.new()
	result_overlay.victory_icon = victory_icon
	result_overlay.defeat_icon = defeat_icon
	result_overlay.restart_requested.connect(_on_restart_requested)
	result_layer.add_child(result_overlay)


# "Play Again": restart from a clean scene. Reloading rebuilds GameManager,
# GameState and the whole board, so nothing from the finished battle (Moxie,
# intents, hand, shields) can leak into the new run.
func _on_restart_requested() -> void:
	_awaiting_player_action = false
	get_tree().reload_current_scene()
#endregion


#region Telemetry Consent
func _setup_consent_gate() -> void:
	consent_gate.setup(self, consent_path_override)
	consent_popup = consent_gate.popup
#endregion
