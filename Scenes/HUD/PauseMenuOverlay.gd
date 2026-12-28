class_name PauseMenuOverlay
extends Control
## The pause menu: the short stack of actions a player reaches by pressing Escape or the top
## bar's Settings icon.
##
## The surface - the shade, both cards and their row chrome - is `Scenes/HUD/PauseMenuOverlay.tscn`
## inside the shared `Scenes/HUD/HudPanelTheme.tres` variations, so this script owns state only:
## which view is up and which row was pressed. `Scenes/BattleScene/PauseMenuBinding.gd` decides
## what each answer means, and `Managers/GameManager.gd` is the thing that ends the run.
##
## Two views share one overlay: the action stack, and the "Are you sure?" card the Give Up row
## raises. Everything a modal does lives here - the shade that stops the pointer reaching the
## board behind it, focus on the first row, and a `back()` step for Escape.

#region Signals
## Resume was pressed: the battle behind the menu carries on.
signal resume_requested
## Settings was pressed: the caller opens the options window over this one.
signal settings_requested
## The Give Up card's Yes was pressed.
signal give_up_confirmed
## Save and Quit was pressed.
signal save_and_quit_requested
#endregion

#region Constants
## Locale keys and their English sources (`Data/Localization/ui_strings.json`). A key with no
## translation draws the source, so an untranslated build reads exactly as it shipped.
const HEADER_KEY: String = "ui.pause.title"
const HEADER_TEXT: String = "PAUSED"
const RESUME_KEY: String = "ui.pause.resume"
const RESUME_TEXT: String = "Resume"
const SETTINGS_KEY: String = "ui.pause.settings"
const SETTINGS_TEXT: String = "Settings"
const GIVE_UP_KEY: String = "ui.pause.give_up"
const GIVE_UP_TEXT: String = "Give Up"
const SAVE_QUIT_KEY: String = "ui.pause.save_and_quit"
const SAVE_QUIT_TEXT: String = "Save and Quit"
const CONFIRM_TITLE_KEY: String = "ui.pause.confirm.title"
const CONFIRM_TITLE_TEXT: String = "Are you sure?"
const CONFIRM_BODY_KEY: String = "ui.pause.confirm.body"
const CONFIRM_BODY_TEXT: String = "Abandoning the game will result in a loss."
const CONFIRM_NO_KEY: String = "ui.pause.confirm.no"
const CONFIRM_NO_TEXT: String = "No"
const CONFIRM_YES_KEY: String = "ui.pause.confirm.yes"
const CONFIRM_YES_TEXT: String = "Yes"
#endregion

#region Private Variables
var _confirm_shown: bool = false
#endregion

#region Onready Variables
## Exposed so a test or the playtest driver presses the same rows a player sees.
@onready var resume_button: Button = %ResumeButton
@onready var settings_button: Button = %PauseSettingsButton
@onready var give_up_button: Button = %GiveUpButton
@onready var save_and_quit_button: Button = %SaveAndQuitButton
@onready var confirm_no_button: Button = %ConfirmNoButton
@onready var confirm_yes_button: Button = %ConfirmYesButton
@onready var header_label: Label = %PausedTitle
@onready var confirm_label: Label = %ConfirmTitle
@onready var confirm_body_label: Label = %ConfirmBody
@onready var _stack_view: Control = %PauseMenuStack
@onready var _confirm_view: Control = %PauseMenuConfirm
#endregion

#region Lifecycle Methods
func _ready() -> void:
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	give_up_button.pressed.connect(show_confirm)
	save_and_quit_button.pressed.connect(func() -> void: save_and_quit_requested.emit())
	confirm_no_button.pressed.connect(show_stack)
	confirm_yes_button.pressed.connect(func() -> void: give_up_confirmed.emit())
	refresh_text()
#endregion

#region Public Methods
## Shows the action stack, with the keyboard on Resume. Safe to call while already open: the
## stack is the view an open menu returns to.
func open() -> void:
	show_stack()
	refresh_text()
	visible = true
	resume_button.grab_focus()


## Hides the menu.
func close() -> void:
	visible = false


## True while the menu is on screen, in either view.
func is_open() -> bool:
	return visible


## True while the "Are you sure?" card is the view on screen, rather than the action stack.
func is_confirm_shown() -> bool:
	return _confirm_shown


## Returns to the action stack. The card's own "No" and the player's Escape both land here.
func show_stack() -> void:
	_confirm_shown = false
	_stack_view.visible = true
	_confirm_view.visible = false
	if visible:
		resume_button.grab_focus()


## Raises the Give Up card, with the keyboard on No - the answer that changes nothing is the
## one a stray press should land on.
func show_confirm() -> void:
	_confirm_shown = true
	_stack_view.visible = false
	_confirm_view.visible = true
	confirm_no_button.grab_focus()


## One Escape press: the card steps back to the stack, and the stack closes the menu. The
## caller never has to know which view was up.
func back() -> void:
	if _confirm_shown:
		show_stack()
		return
	close()


## Re-reads every string through the translation loader. Called on `open()` so a language
## change lands on the next pause rather than needing a restart.
func refresh_text() -> void:
	header_label.text = TranslationLoader.translate_key(HEADER_KEY, HEADER_TEXT)
	resume_button.text = TranslationLoader.translate_key(RESUME_KEY, RESUME_TEXT)
	settings_button.text = TranslationLoader.translate_key(SETTINGS_KEY, SETTINGS_TEXT)
	give_up_button.text = TranslationLoader.translate_key(GIVE_UP_KEY, GIVE_UP_TEXT)
	save_and_quit_button.text = TranslationLoader.translate_key(SAVE_QUIT_KEY, SAVE_QUIT_TEXT)
	confirm_label.text = TranslationLoader.translate_key(CONFIRM_TITLE_KEY, CONFIRM_TITLE_TEXT)
	confirm_body_label.text = TranslationLoader.translate_key(CONFIRM_BODY_KEY, CONFIRM_BODY_TEXT)
	confirm_no_button.text = TranslationLoader.translate_key(CONFIRM_NO_KEY, CONFIRM_NO_TEXT)
	confirm_yes_button.text = TranslationLoader.translate_key(CONFIRM_YES_KEY, CONFIRM_YES_TEXT)
#endregion

