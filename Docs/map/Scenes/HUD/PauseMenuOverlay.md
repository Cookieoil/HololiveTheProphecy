<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PauseMenuOverlay.gd` — `class_name PauseMenuOverlay` extends `Control`

`353` lines · [back to the map](../../../CODEBASE_MAP.md)

> The pause menu: the short stack of actions a player reaches by pressing Escape or the top bar's Settings icon. Built in code for the same reason the resume offe…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L18 `resume_requested` — Resume was pressed: the battle behind the menu carries on.
- L20 `settings_requested` — Settings was pressed: the caller opens the options window over this one.
- L22 `give_up_confirmed` — The Give Up card's Yes was pressed.
- L24 `save_and_quit_requested` — Save and Quit was pressed.

Constants:
- L30 `HEADER_KEY: String = "ui.pause.title"` — Locale keys and their English sources (`Data/Localization/ui_strings.json`). A key with no translation draws the source, so an untranslated build reads exactly…
- L31 `HEADER_TEXT: String = "Paused"`
- L32 `RESUME_KEY: String = "ui.pause.resume"`
- L33 `RESUME_TEXT: String = "Resume"`
- L34 `SETTINGS_KEY: String = "ui.pause.settings"`
- L35 `SETTINGS_TEXT: String = "Settings"`
- L36 `GIVE_UP_KEY: String = "ui.pause.give_up"`
- L37 `GIVE_UP_TEXT: String = "Give Up"`
- L38 `SAVE_QUIT_KEY: String = "ui.pause.save_and_quit"`
- L39 `SAVE_QUIT_TEXT: String = "Save and Quit"`
- L40 `CONFIRM_TITLE_KEY: String = "ui.pause.confirm.title"`
- L41 `CONFIRM_TITLE_TEXT: String = "Are you sure?"`
- L42 `CONFIRM_BODY_KEY: String = "ui.pause.confirm.body"`
- L43 `CONFIRM_BODY_TEXT: String`
- L44 `CONFIRM_NO_KEY: String = "ui.pause.confirm.no"`
- L45 `CONFIRM_NO_TEXT: String = "No"`
- L46 `CONFIRM_YES_KEY: String = "ui.pause.confirm.yes"`
- L47 `CONFIRM_YES_TEXT: String = "Yes"`
- L49 `OVERLAY_NAME: String = "PauseMenuOverlay"`
- L50 `STACK_NAME: String = "PauseMenuStack"`
- L51 `CONFIRM_NAME: String = "PauseMenuConfirm"`
- L55 `BUTTON_SIZE: Vector2 = Vector2(330.0, 52.0)` — Geometry. The rows are one wide column, so a hand on the pointer down the stack never has to travel sideways, and the card is narrower than the column is: it is…
- L56 `CONFIRM_SIZE: Vector2 = Vector2(460.0, 0.0)`
- L57 `HEADER_FONT_SIZE: int = 44`
- L58 `BUTTON_FONT_SIZE: int = 22`
- L59 `CONFIRM_BODY_FONT_SIZE: int = 18`
- L60 `ROW_SEPARATION: int = 10`
- L61 `HEADER_GAP: int = 26`
- L62 `BUTTON_CORNER_RADIUS: int = 6`
- L63 `BUTTON_BORDER_WIDTH: int = 2`
- L64 `BUTTON_PAD_H: float = 16.0`
- L65 `BUTTON_PAD_V: float = 8.0`
- L66 `CARD_PADDING: int = 22`
- L71 `SHADE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.78)` — Palette: a black scrim over the board, the gold the result cutscene's banner wears for the title, and three row tones - the neutral one every safe action wears,…
- L72 `TITLE_COLOR: Color = Color(0.96, 0.80, 0.35)`
- L73 `BODY_COLOR: Color = Color(0.86, 0.89, 0.94)`
- L74 `ROW_BG: Color = Color(0.20, 0.47, 0.52)`
- L75 `ROW_HOVER: Color = Color(0.27, 0.60, 0.66)`
- L76 `ROW_PRESSED: Color = Color(0.15, 0.37, 0.42)`
- L77 `ROW_BORDER: Color = Color(0.72, 0.90, 0.94, 0.55)`
- L78 `DANGER_BG: Color = Color(0.58, 0.27, 0.27)`
- L79 `DANGER_HOVER: Color = Color(0.70, 0.34, 0.34)`
- L80 `DANGER_PRESSED: Color = Color(0.44, 0.19, 0.19)`
- L81 `DANGER_BORDER: Color = Color(0.96, 0.76, 0.72, 0.55)`
- L84 `CONFIRM_YES_BG: Color = Color(0.22, 0.50, 0.21)` — The card's "Yes": the one answer that ends the run is the only green in the game's chrome, so a player reads "this commits" from the colour before the word.
- L85 `CONFIRM_YES_HOVER: Color = Color(0.29, 0.62, 0.27)`
- L86 `CONFIRM_YES_PRESSED: Color = Color(0.16, 0.38, 0.16)`
- L87 `CONFIRM_YES_BORDER: Color = Color(0.78, 0.95, 0.74, 0.55)`
- L88 `CONFIRM_BG: Color = Color(0.13, 0.20, 0.26, 0.98)`
- L89 `CONFIRM_BORDER: Color = Color(0.45, 0.60, 0.72, 0.85)`

State:
- L94 `resume_button: Button` — Exposed so a test or the playtest driver presses the same rows a player sees.
- L95 `settings_button: Button`
- L96 `give_up_button: Button`
- L97 `save_and_quit_button: Button`
- L98 `confirm_no_button: Button`
- L99 `confirm_yes_button: Button`
- L100 `header_label: Label`
- L101 `confirm_label: Label`
- L105 `_stack_view: Control`
- L106 `_confirm_view: Control`
- L107 `_confirm_shown: bool = false`

Public API:
- L125-131 `open() -> void` — Shows the action stack, with the keyboard on Resume. Safe to call while already open: the stack is the view an open menu returns to.
- L135-136 `close() -> void` — Hides the menu.
- L140-141 `is_open() -> bool` — True while the menu is on screen, in either view.
- L145-146 `is_confirm_shown() -> bool` — True while the "Are you sure?" card is the view on screen, rather than the action stack.
- L150-157 `show_stack() -> void` — Returns to the action stack. The card's own "No" and the player's Escape both land here.
- L162-169 `show_confirm() -> void` — Raises the Give Up card, with the keyboard on No - the answer that changes nothing is the one a stray press should land on.
- L174-178 `back() -> void` — One Escape press: the card steps back to the stack, and the stack closes the menu. The caller never has to know which view was up.
- L183-199 `refresh_text() -> void` — Re-reads every string through the translation loader. Called on `open()` so a language change lands on the next pause rather than needing a restart.

Private:
- L111-119 `_ready`
- L203-215 `_build_ui`
- L218-252 `_build_stack`
- L255-300 `_build_confirm`
- L303-313 `_add_row`
- L318-323 `_apply_row_chrome`
- L327-332 `_row_tones`
- L335-345 `_row_box`
- L350-351 `_sync_to_viewport`

Uses: TranslationLoader
Used by: GDTest/PauseMenuPlaytestTest.gd, Scenes/BattleScene/PauseMenuBinding.gd
Loads: —

