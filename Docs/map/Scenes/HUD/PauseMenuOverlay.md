<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PauseMenuOverlay.gd` — `class_name PauseMenuOverlay` extends `Control`

`145` lines · [back to the map](../../../CODEBASE_MAP.md)

> The pause menu: the short stack of actions a player reaches by pressing Escape or the top bar's Settings icon. The surface - the shade, both cards and their row…

Sections: Signals · Constants · Private Variables · Onready Variables · Lifecycle Methods · Public Methods

Signals:
- L17 `resume_requested` — Resume was pressed: the battle behind the menu carries on.
- L19 `settings_requested` — Settings was pressed: the caller opens the options window over this one.
- L21 `give_up_confirmed` — The Give Up card's Yes was pressed.
- L23 `save_and_quit_requested` — Save and Quit was pressed.

Constants:
- L29 `HEADER_KEY: String = "ui.pause.title"` — Locale keys and their English sources (`Data/Localization/ui_strings.json`). A key with no translation draws the source, so an untranslated build reads exactly…
- L30 `HEADER_TEXT: String = "PAUSED"`
- L31 `RESUME_KEY: String = "ui.pause.resume"`
- L32 `RESUME_TEXT: String = "Resume"`
- L33 `SETTINGS_KEY: String = "ui.pause.settings"`
- L34 `SETTINGS_TEXT: String = "Settings"`
- L35 `GIVE_UP_KEY: String = "ui.pause.give_up"`
- L36 `GIVE_UP_TEXT: String = "Give Up"`
- L37 `SAVE_QUIT_KEY: String = "ui.pause.save_and_quit"`
- L38 `SAVE_QUIT_TEXT: String = "Save and Quit"`
- L39 `CONFIRM_TITLE_KEY: String = "ui.pause.confirm.title"`
- L40 `CONFIRM_TITLE_TEXT: String = "Are you sure?"`
- L41 `CONFIRM_BODY_KEY: String = "ui.pause.confirm.body"`
- L42 `CONFIRM_BODY_TEXT: String`
- L43 `CONFIRM_NO_KEY: String = "ui.pause.confirm.no"`
- L44 `CONFIRM_NO_TEXT: String = "No"`
- L45 `CONFIRM_YES_KEY: String = "ui.pause.confirm.yes"`
- L46 `CONFIRM_YES_TEXT: String = "Yes"`

Onready:
- L55 `resume_button: Button` — Exposed so a test or the playtest driver presses the same rows a player sees.
- L56 `settings_button: Button`
- L57 `give_up_button: Button`
- L58 `save_and_quit_button: Button`
- L59 `confirm_no_button: Button`
- L60 `confirm_yes_button: Button`
- L61 `header_label: Label`
- L62 `confirm_label: Label`
- L63 `confirm_body_label: Label`
- L64 `_stack_view: Control`
- L65 `_confirm_view: Control`

State:
- L50 `_confirm_shown: bool = false`

Public API:
- L82-86 `open() -> void` — Shows the action stack, with the keyboard on Resume. Safe to call while already open: the stack is the view an open menu returns to.
- L90-91 `close() -> void` — Hides the menu.
- L95-96 `is_open() -> bool` — True while the menu is on screen, in either view.
- L100-101 `is_confirm_shown() -> bool` — True while the "Are you sure?" card is the view on screen, rather than the action stack.
- L105-110 `show_stack() -> void` — Returns to the action stack. The card's own "No" and the player's Escape both land here.
- L115-119 `show_confirm() -> void` — Raises the Give Up card, with the keyboard on No - the answer that changes nothing is the one a stray press should land on.
- L124-128 `back() -> void` — One Escape press: the card steps back to the stack, and the stack closes the menu. The caller never has to know which view was up.
- L133-142 `refresh_text() -> void` — Re-reads every string through the translation loader. Called on `open()` so a language change lands on the next pause rather than needing a restart.

Private:
- L69-76 `_ready`

Uses: TranslationLoader
Used by: GDTest/BattleControllerPlaytestTest.gd, GDTest/PauseMenuPlaytestTest.gd, Scenes/BattleScene/PauseMenuBinding.gd
Loads: —

