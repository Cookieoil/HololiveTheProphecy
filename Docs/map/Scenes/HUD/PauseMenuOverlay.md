<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PauseMenuOverlay.gd` — `class_name PauseMenuOverlay` extends `Control`

`353` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L65 `PANEL_WIDTH: float = 320.0` — Geometry. The rows are one column the width of the panel, so a hand on the pointer down the stack never has to travel sideways. Each plate is sized by what is i…
- L68 `CONFIRM_WIDTH: float = 260.0` — Narrower than the stack, so the question's two answers wrap their own copy into the portrait shape the stack has instead of leaving a band of empty plate under…
- L69 `PANEL_PADDING: int = 26`
- L70 `ROW_SEPARATION: int = 12`
- L71 `BUTTON_HEIGHT: float = 56.0`
- L74 `TITLE_FONT_SIZE: int = 20` — Type sized to the plate: a 44 px gold title was too much for it and the HUD's own 14 px too little, so the menu takes the size a 320 px column reads at.
- L75 `BODY_FONT_SIZE: int = 15`
- L76 `BUTTON_FONT_SIZE: int = 20`
- L79 `CORNER_RADIUS: int = 0` — Square corners (0 px): the menu, the options window, the pile viewer and the display-change confirmation are one flat surface.
- L81 `BORDER_WIDTH: int = 2` — Accent border width, shared with the options window and the debug palette.
- L83 `INK_STATES: Array[String] = [` — The font items a row recolours when it is the destructive one.
- L90 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the menu is provably the same chrome as every other HUD window. `DANGER_COLOR` is that palette's own warning tone - th…
- L91 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L92 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L93 `BODY_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L94 `DANGER_COLOR: Color = DebugMenuPopup.OVERFLOW_COLOR`
- L97 `DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.6)` — The stage behind the panel, matching the display-change confirmation and the consent gate: dark enough to read against, light enough that the board still shows…

State:
- L102 `resume_button: Button` — Exposed so a test or the playtest driver presses the same rows a player sees.
- L103 `settings_button: Button`
- L104 `give_up_button: Button`
- L105 `save_and_quit_button: Button`
- L106 `confirm_no_button: Button`
- L107 `confirm_yes_button: Button`
- L108 `header_label: Label`
- L109 `confirm_label: Label`
- L110 `confirm_body_label: Label`
- L114 `_stack_view: Control`
- L115 `_confirm_view: Control`
- L116 `_confirm_shown: bool = false`

Public API:
- L134-140 `open() -> void` — Shows the action stack, with the keyboard on Resume. Safe to call while already open: the stack is the view an open menu returns to.
- L144-145 `close() -> void` — Hides the menu.
- L149-150 `is_open() -> bool` — True while the menu is on screen, in either view.
- L154-155 `is_confirm_shown() -> bool` — True while the "Are you sure?" card is the view on screen, rather than the action stack.
- L159-166 `show_stack() -> void` — Returns to the action stack. The card's own "No" and the player's Escape both land here.
- L171-178 `show_confirm() -> void` — Raises the Give Up card, with the keyboard on No - the answer that changes nothing is the one a stray press should land on.
- L183-187 `back() -> void` — One Escape press: the card steps back to the stack, and the stack closes the menu. The caller never has to know which view was up.
- L192-210 `refresh_text() -> void` — Re-reads every string through the translation loader. Called on `open()` so a language change lands on the next pause rather than needing a restart.

Private:
- L120-128 `_ready`
- L214-226 `_build_ui`
- L229-245 `_build_stack`
- L248-277 `_build_confirm`
- L280-285 `_make_centre`
- L291-304 `_add_frame`
- L307-314 `_make_title`
- L320-332 `_add_row`
- L335-345 `_frame_box`
- L350-351 `_sync_to_viewport`

Uses: DebugMenuPopup, SettingsRowChrome, TranslationLoader
Used by: GDTest/PauseMenuPlaytestTest.gd, Scenes/BattleScene/PauseMenuBinding.gd
Loads: —

