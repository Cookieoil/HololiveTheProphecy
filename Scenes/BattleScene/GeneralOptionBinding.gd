class_name GeneralOptionBinding
extends RefCounted
## Owns the General page of the options window: the LanguageSettings and GameplaySettings
## records behind its two groups, the locale it hands the engine, and the pacing it hands
## every animator.
##
## Split out of Scenes/BattleScene/BattleScene.gd for the reason the controller half is:
## the scene is the seam every subsystem hangs from, and this half is self-contained - it
## needs the scene only for the flag set that bounds each group. The binding is the only
## writer of both records, so a pick, a switch, Cancel and Restore Defaults all land in one
## place and the popup never holds state of its own.
##
## The locale is written to the engine here rather than by the page: TranslationServer
## is global state, and a preview that changed the words on screen without pointing the
## engine at the same locale would leave the first real translation loading in the wrong
## language. Nothing is translated yet, which is exactly why the page previews sample
## words instead of claiming to have switched the interface over.
##
## Battle Speed is written the same way, into Core/Gameplay/BattleSpeedProfile.gd rather than
## into the widgets: every tween already asks AccessibilityProfile for its duration, and a
## per-widget scale would have to be threaded through every card, unit and HUD bar. The
## profile is forced back to the shipped pace whenever the experiment is off for this run,
## so a switching flag can never leave a control-group player in a sped-up battle.

#region Constants
## Staged flag that bounds the page (Data/json/features.json). Off hides the General
## tab - unless the Gameplay group's own flag keeps it alive - and leaves the options
## window exactly as it shipped, so rollback is one JSON edit.
const FLAG_NAME: String = "general_language_settings"
## Staged flag that bounds loading the translation catalogs (Data/json/features.json).
## Off means the `.po` files are never read, so every string stays the English source.
const LIVE_FLAG_NAME: String = "live_translations"
## Staged flag that bounds the Gameplay group and the pace it sets
## (Data/json/features.json). Off hides the row and forces the shipped speed.
const SPEED_FLAG: String = "battle_speed"
## Staged flag that bounds the Tooltips group and the comfort it applies
## (Data/json/features.json). Off hides the rows and restores the instant slab.
const TOOLTIP_FLAG: String = "tooltip_comfort"
#endregion

#region Public Variables
## The language record. The General page's language group renders it.
var settings: LanguageSettings
## The gameplay record. The General page's Gameplay group renders it, and
## BattleSpeedProfile mirrors it.
var gameplay: GameplaySettings
## The tooltip comfort record. The General page's Tooltips group renders it, and
## TooltipProfile mirrors it.
var tooltip: TooltipSettings
#endregion

#region Private Variables
var _scene: BattleScene
var _popup: SettingsPopup
var _snapshot: Dictionary = {}
var _gameplay_snapshot: Dictionary = {}
var _tooltip_snapshot: Dictionary = {}
#endregion

#region Lifecycle Methods
## Wires the binding to its scene and popup, loads both records from `path_override` (or
## the real `user://` paths) and connects the page's two requests plus the window's three
## answers.
##
## One override covers both records: the pacing is written beside the language record in
## whatever folder tooling redirected it to, so a runner cannot redirect one and forget the
## other and clobber a developer's real file with a capture.
func setup(scene: BattleScene, popup: SettingsPopup, path_override: String) -> void:
	_scene = scene
	_popup = popup
	var path: String = path_override if not path_override.is_empty() else LanguageSettings.DEFAULT_PATH
	settings = LanguageSettings.new(path)
	settings.load_from_path()
	var gameplay_path: String = GameplaySettings.DEFAULT_PATH
	if not path_override.is_empty():
		gameplay_path = path_override.get_base_dir().path_join(GameplaySettings.FILE_NAME)
	gameplay = GameplaySettings.new(gameplay_path)
	gameplay.load_from_path()
	var tooltip_path: String = TooltipSettings.DEFAULT_PATH
	if not path_override.is_empty():
		tooltip_path = path_override.get_base_dir().path_join(TooltipSettings.FILE_NAME)
	tooltip = TooltipSettings.new(tooltip_path)
	tooltip.load_from_path()
	apply_locale()
	apply_speed()
	apply_tooltip()
	popup.language_changed.connect(_on_language_changed)
	popup.battle_speed_changed.connect(_on_battle_speed_changed)
	popup.tooltip_delay_changed.connect(_on_tooltip_delay_changed)
	popup.minimal_tooltips_toggled.connect(_on_minimal_tooltips_toggled)
	popup.opened.connect(_on_opened)
	popup.accepted.connect(_on_accepted)
	popup.cancelled.connect(_on_cancelled)
	popup.restore_defaults_requested.connect(_on_restore_defaults)
	if not EventBus.wave_started.is_connected(_on_wave_started):
		EventBus.wave_started.connect(_on_wave_started)
	_scene.tree_exited.connect(_on_scene_exited)
	refresh()
#endregion

#region Public Methods
## Shows or hides each half of the page for this run and repaints both without emitting a
## change signal. The tab itself stays while either half is live.
func refresh() -> void:
	if not is_instance_valid(_popup):
		return
	refresh_staged_flags()
	_popup.refresh_general(settings)
	_popup.refresh_gameplay(gameplay)
	_popup.refresh_tooltip(tooltip)


## Applies the staged flags and republishes the pacing, without repainting either page.
##
## The flag set resolves inside GameManager.setup_game(), after this window was built, so
## the rule is applied again from `_on_wave_started`: a run that fell out of the canary has
## to play at the shipped speed without the player touching a control, and a control-group
## player must not keep the pacing a canary run once stored.
func refresh_staged_flags() -> void:
	if not is_instance_valid(_popup):
		return
	apply_speed()
	apply_tooltip()
	_popup.set_general_tab_visible(_feature_active() or _speed_active() or _tooltip_active())
	_popup.set_language_group_visible(_feature_active())
	_popup.set_gameplay_group_visible(_speed_active())
	_popup.set_tooltips_group_visible(_tooltip_active())


## Points the engine at the stored locale. Called after every preview and after a
## rollback, so the words on screen and the locale the engine would translate with are
## never two different languages.
##
## The page draws its own sample with the chosen script's face
## (Scenes/HUD/GeneralTabView.gd); the chain every other control draws with is left alone,
## because the game has no other CJK copy and rewriting that chain at runtime stalls the
## engine on a machine whose font set is slow to enumerate.
func apply_locale() -> void:
	TranslationServer.set_locale(settings.locale)
	if _translation_active():
		TranslationLoader.load_all()


## Publishes the pace every animator reads. Called after every stop and after a rollback, and
## once more when the experiment's flag set resolves, so a run outside the flag plays at the
## shipped speed whatever the record says.
func apply_speed() -> void:
	BattleSpeedProfile.set_speed(_active_speed())


## Publishes the tooltip comfort the overlay reads. Called after every stop and after a
## rollback, and once more when the experiment's flag set resolves: a run outside the flag
## keeps the instant slab and every hint, which is the control path.
func apply_tooltip() -> void:
	if not _tooltip_active():
		TooltipProfile.set_hover_delay(0.0)
		TooltipProfile.set_minimal(false)
		TooltipProfile.set_strip_help(false)
		return
	TooltipProfile.set_strip_help(true)
	TooltipProfile.apply(tooltip)
#endregion

#region Private Methods
func _active_speed() -> float:
	if not _speed_active():
		return GameplaySettings.DEFAULT_SPEED
	return gameplay.battle_speed


func _translation_active() -> bool:
	var state: GameState = _state()
	if state == null:
		return true
	return FeatureFlags.is_active(state.flags, LIVE_FLAG_NAME)


func _feature_active() -> bool:
	var state: GameState = _state()
	if state == null:
		return true
	return FeatureFlags.is_active(state.flags, FLAG_NAME)


func _speed_active() -> bool:
	var state: GameState = _state()
	if state == null:
		return true
	return FeatureFlags.is_active(state.flags, SPEED_FLAG)


func _tooltip_active() -> bool:
	var state: GameState = _state()
	if state == null:
		return true
	return FeatureFlags.is_active(state.flags, TOOLTIP_FLAG)


func _state() -> GameState:
	if _scene == null or _scene.game_manager == null:
		return null
	if not is_instance_valid(_scene.game_manager):
		return null
	return _scene.game_manager.state
#endregion

#region Signal Handlers
func _on_language_changed(locale: String) -> void:
	settings.set_locale(locale)
	apply_locale()
	refresh()


func _on_battle_speed_changed(speed: float) -> void:
	if not _speed_active():
		return
	gameplay.set_battle_speed(speed)
	apply_speed()
	refresh()


func _on_tooltip_delay_changed(delay: float) -> void:
	if not _tooltip_active():
		return
	tooltip.set_hover_delay(delay)
	apply_tooltip()
	refresh()


func _on_minimal_tooltips_toggled(enabled: bool) -> void:
	if not _tooltip_active():
		return
	tooltip.set_minimal(enabled)
	apply_tooltip()
	refresh()


func _on_opened() -> void:
	_snapshot = settings.to_dict()
	_gameplay_snapshot = gameplay.to_dict()
	_tooltip_snapshot = tooltip.to_dict()
	refresh()


func _on_accepted() -> void:
	settings.save_to_path()
	gameplay.save_to_path()
	tooltip.save_to_path()
	_snapshot = {}
	_gameplay_snapshot = {}
	_tooltip_snapshot = {}


func _on_cancelled() -> void:
	if not _snapshot.is_empty():
		settings.apply_dict(_snapshot)
	if not _gameplay_snapshot.is_empty():
		gameplay.apply_dict(_gameplay_snapshot)
	if not _tooltip_snapshot.is_empty():
		tooltip.apply_dict(_tooltip_snapshot)
	_snapshot = {}
	_gameplay_snapshot = {}
	_tooltip_snapshot = {}
	apply_locale()
	apply_speed()
	apply_tooltip()
	refresh()


func _on_restore_defaults() -> void:
	settings.restore_defaults()
	gameplay.restore_defaults()
	tooltip.restore_defaults()
	apply_locale()
	apply_speed()
	apply_tooltip()
	refresh()


func _on_wave_started(_wave_index: int) -> void:
	refresh_staged_flags()


func _on_scene_exited() -> void:
	if EventBus.wave_started.is_connected(_on_wave_started):
		EventBus.wave_started.disconnect(_on_wave_started)
#endregion
