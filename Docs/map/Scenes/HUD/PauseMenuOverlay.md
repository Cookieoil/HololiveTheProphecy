<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PauseMenuOverlay.gd` — `class_name PauseMenuOverlay` extends `Control`

`345` lines · [back to the map](../../../CODEBASE_MAP.md)

> The pause menu: the short stack of actions a player reaches by pressing Escape or the top bar's Settings icon. Built in code for the same reason the resume offe…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L26 `resume_requested` — Resume was pressed: the battle behind the menu carries on.
- L28 `settings_requested` — Settings was pressed: the caller opens the options window over this one.
- L30 `give_up_confirmed` — The Give Up card's Yes was pressed.
- L32 `save_and_quit_requested` — Save and Quit was pressed.

Constants:
- L38 `HEADER_KEY: String = "ui.pause.title"` — Locale keys and their English sources (`Data/Localization/ui_strings.json`). A key with no translation draws the source, so an untranslated build reads exactly…
- L39 `HEADER_TEXT: String = "PAUSED"`
- L40 `RESUME_KEY: String = "ui.pause.resume"`
- L41 `RESUME_TEXT: String = "Resume"`
- L42 `SETTINGS_KEY: String = "ui.pause.settings"`
- L43 `SETTINGS_TEXT: String = "Settings"`
- L44 `GIVE_UP_KEY: String = "ui.pause.give_up"`
- L45 `GIVE_UP_TEXT: String = "Give Up"`
- L46 `SAVE_QUIT_KEY: String = "ui.pause.save_and_quit"`
- L47 `SAVE_QUIT_TEXT: String = "Save and Quit"`
- L48 `CONFIRM_TITLE_KEY: String = "ui.pause.confirm.title"`
- L49 `CONFIRM_TITLE_TEXT: String = "Are you sure?"`
- L50 `CONFIRM_BODY_KEY: String = "ui.pause.confirm.body"`
- L51 `CONFIRM_BODY_TEXT: String`
- L52 `CONFIRM_NO_KEY: String = "ui.pause.confirm.no"`
- L53 `CONFIRM_NO_TEXT: String = "No"`
- L54 `CONFIRM_YES_KEY: String = "ui.pause.confirm.yes"`
- L55 `CONFIRM_YES_TEXT: String = "Yes"`
- L57 `OVERLAY_NAME: String = "PauseMenuOverlay"`
- L58 `STACK_NAME: String = "PauseMenuStack"`
- L59 `CONFIRM_NAME: String = "PauseMenuConfirm"`
- L65 `PANEL_WIDTH: float = 300.0` — Geometry. The rows are one column the width of the panel, so a hand on the pointer down the stack never has to travel sideways, and the card is a little wider t…
- L66 `CONFIRM_WIDTH: float = 380.0`
- L67 `PANEL_PADDING: int = 16`
- L68 `ROW_SEPARATION: int = 8`
- L69 `BUTTON_SEPARATION: int = 10`
- L70 `BUTTON_HEIGHT: float = 32.0`
- L71 `TITLE_FONT_SIZE: int = 14`
- L72 `BODY_FONT_SIZE: int = 12`
- L75 `CORNER_RADIUS: int = 0` — Square corners (0 px): the menu, the options window, the pile viewer and the display-change confirmation are one flat surface.
- L77 `BORDER_WIDTH: int = 2` — Accent border width, shared with the options window and the debug palette.
- L79 `INK_STATES: Array[String] = [` — The font items a row recolours when it is the destructive one.
- L86 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the menu is provably the same chrome as every other HUD window. `DANGER_COLOR` is that palette's own warning tone - th…
- L87 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L88 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L89 `BODY_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L90 `DANGER_COLOR: Color = DebugMenuPopup.OVERFLOW_COLOR`
- L93 `DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.6)` — The stage behind the panel, matching the display-change confirmation and the consent gate: dark enough to read against, light enough that the board still shows…

State:
- L98 `resume_button: Button` — Exposed so a test or the playtest driver presses the same rows a player sees.
- L99 `settings_button: Button`
- L100 `give_up_button: Button`
- L101 `save_and_quit_button: Button`
- L102 `confirm_no_button: Button`
- L103 `confirm_yes_button: Button`
- L104 `header_label: Label`
- L105 `confirm_label: Label`
- L106 `confirm_body_label: Label`
- L110 `_stack_view: Control`
- L111 `_confirm_view: Control`
- L112 `_confirm_shown: bool = false`

Public API:
- L130-136 `open() -> void` — Shows the action stack, with the keyboard on Resume. Safe to call while already open: the stack is the view an open menu returns to.
- L140-141 `close() -> void` — Hides the menu.
- L145-146 `is_open() -> bool` — True while the menu is on screen, in either view.
- L150-151 `is_confirm_shown() -> bool` — True while the "Are you sure?" card is the view on screen, rather than the action stack.
- L155-162 `show_stack() -> void` — Returns to the action stack. The card's own "No" and the player's Escape both land here.
- L167-174 `show_confirm() -> void` — Raises the Give Up card, with the keyboard on No - the answer that changes nothing is the one a stray press should land on.
- L179-183 `back() -> void` — One Escape press: the card steps back to the stack, and the stack closes the menu. The caller never has to know which view was up.
- L188-206 `refresh_text() -> void` — Re-reads every string through the translation loader. Called on `open()` so a language change lands on the next pause rather than needing a restart.

Private:
- L116-124 `_ready`
- L210-222 `_build_ui`
- L225-240 `_build_stack`
- L243-272 `_build_confirm`
- L275-280 `_make_centre`
- L285-297 `_add_frame`
- L300-307 `_make_title`
- L313-324 `_add_row`
- L327-337 `_frame_box`
- L342-343 `_sync_to_viewport`

Uses: DebugMenuPopup, SettingsRowChrome, TranslationLoader
Used by: GDTest/PauseMenuPlaytestTest.gd, Scenes/BattleScene/PauseMenuBinding.gd
Loads: —

