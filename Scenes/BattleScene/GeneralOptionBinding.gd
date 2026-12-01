class_name GeneralOptionBinding
extends RefCounted
## Owns the General page of the options window: the LanguageSettings record, the locale
## it hands the engine, and the page's one request.
##
## Split out of Scenes/BattleScene/BattleScene.gd for the reason the controller half is:
## the scene is the seam every subsystem hangs from, and this half is self-contained - it
## needs the scene only for the flag set that bounds the page. The binding is the only
## writer of LanguageSettings, so a language pick, Cancel and Restore Defaults all land
## in one place and the popup never holds state of its own.
##
## The locale is written to the engine here rather than by the page: TranslationServer
## is global state, and a preview that changed the words on screen without pointing the
## engine at the same locale would leave the first real translation loading in the wrong
## language. Nothing is translated yet, which is exactly why the page previews sample
## words instead of claiming to have switched the interface over.

#region Constants
## Staged flag that bounds the page (Data/json/features.json). Off hides the General
## tab and leaves the options window exactly as it shipped, so rollback is one JSON edit.
const FLAG_NAME: String = "general_language_settings"
#endregion

#region Public Variables
## The language record. The General page renders it.
var settings: LanguageSettings
## The theme whose font chain follows the chosen language. The project theme, so the words on
## screen and the locale the engine would translate with never disagree; injectable so tooling
## can hand it a copy instead of the one resource every control in the tree draws from.
var font_theme: Theme
#endregion

#region Private Variables
var _scene: BattleScene
var _popup: SettingsPopup
var _snapshot: Dictionary = {}
#endregion

#region Lifecycle Methods
## Wires the binding to its scene and popup, loads the record from `path_override` (or
## the real `user://` path) and connects the page's request plus the window's three
## answers.
func setup(scene: BattleScene, popup: SettingsPopup, path_override: String) -> void:
	_scene = scene
	_popup = popup
	var path: String = path_override if not path_override.is_empty() else LanguageSettings.DEFAULT_PATH
	settings = LanguageSettings.new(path)
	settings.load_from_path()
	font_theme = ThemeDB.get_project_theme()
	apply_locale()
	popup.language_changed.connect(_on_language_changed)
	popup.opened.connect(_on_opened)
	popup.accepted.connect(_on_accepted)
	popup.cancelled.connect(_on_cancelled)
	popup.restore_defaults_requested.connect(_on_restore_defaults)
	refresh()
#endregion

#region Public Methods
## Shows or hides the page for this run and repaints it without emitting a change signal.
func refresh() -> void:
	if _popup == null:
		return
	_popup.set_general_tab_visible(_feature_active())
	_popup.refresh_general(settings)


## Points the engine at the stored locale. Called after every preview and after a
## rollback, so the words on screen and the locale the engine would translate with are
## never two different languages.
##
## The theme's CJK layers move with it. Han unification means the same codepoint is a
## different glyph in each CJK script, so a chain that always tried Japanese first drew half
## a Chinese sentence in the Japanese face and the rest in the Chinese one.
func apply_locale() -> void:
	TranslationServer.set_locale(settings.locale)
	FontFallbackPlan.apply_locale(font_theme, settings.locale)
#endregion

#region Private Methods
# Before the battle starts there is no flag set to consult, so the page stays available:
# hiding a language selector because the flag set is not ready yet would leave the player
# with no way to read the window in their own script.
func _feature_active() -> bool:
	var state: GameState = _state()
	if state == null:
		return true
	return FeatureFlags.is_active(state.flags, FLAG_NAME)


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


func _on_opened() -> void:
	_snapshot = settings.to_dict()
	refresh()


func _on_accepted() -> void:
	settings.save_to_path()
	_snapshot = {}


func _on_cancelled() -> void:
	if not _snapshot.is_empty():
		settings.apply_dict(_snapshot)
	_snapshot = {}
	apply_locale()
	refresh()


func _on_restore_defaults() -> void:
	settings.restore_defaults()
	apply_locale()
	refresh()
#endregion
