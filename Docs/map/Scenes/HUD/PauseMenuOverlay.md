<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PauseMenuOverlay.gd` — `class_name PauseMenuOverlay` extends `Control`

`349` lines · [back to the map](../../../CODEBASE_MAP.md)

> The pause menu: the short stack of actions a player reaches by pressing Escape or the top bar's Settings icon. Built in code for the same reason the resume offe…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L22 `resume_requested` — Resume was pressed: the battle behind the menu carries on.
- L24 `settings_requested` — Settings was pressed: the caller opens the options window over this one.
- L26 `give_up_confirmed` — The Give Up card's Yes was pressed.
- L28 `save_and_quit_requested` — Save and Quit was pressed.

Constants:
- L34 `HEADER_KEY: String = "ui.pause.title"` — Locale keys and their English sources (`Data/Localization/ui_strings.json`). A key with no translation draws the source, so an untranslated build reads exactly…
- L35 `HEADER_TEXT: String = "PAUSED"`
- L36 `RESUME_KEY: String = "ui.pause.resume"`
- L37 `RESUME_TEXT: String = "Resume"`
- L38 `SETTINGS_KEY: String = "ui.pause.settings"`
- L39 `SETTINGS_TEXT: String = "Settings"`
- L40 `GIVE_UP_KEY: String = "ui.pause.give_up"`
- L41 `GIVE_UP_TEXT: String = "Give Up"`
- L42 `SAVE_QUIT_KEY: String = "ui.pause.save_and_quit"`
- L43 `SAVE_QUIT_TEXT: String = "Save and Quit"`
- L44 `CONFIRM_TITLE_KEY: String = "ui.pause.confirm.title"`
- L45 `CONFIRM_TITLE_TEXT: String = "Are you sure?"`
- L46 `CONFIRM_BODY_KEY: String = "ui.pause.confirm.body"`
- L47 `CONFIRM_BODY_TEXT: String`
- L48 `CONFIRM_NO_KEY: String = "ui.pause.confirm.no"`
- L49 `CONFIRM_NO_TEXT: String = "No"`
- L50 `CONFIRM_YES_KEY: String = "ui.pause.confirm.yes"`
- L51 `CONFIRM_YES_TEXT: String = "Yes"`
- L53 `OVERLAY_NAME: String = "PauseMenuOverlay"`
- L54 `STACK_NAME: String = "PauseMenuStack"`
- L55 `CONFIRM_NAME: String = "PauseMenuConfirm"`
- L61 `PANEL_WIDTH: float = 320.0` — Geometry. The rows are one column the width of the panel, so a hand on the pointer down the stack never has to travel sideways. Each plate is sized by what is i…
- L64 `CONFIRM_WIDTH: float = 260.0` — Narrower than the stack, so the question's two answers wrap their own copy into the portrait shape the stack has instead of leaving a band of empty plate under…
- L65 `PANEL_PADDING: int = 26`
- L66 `ROW_SEPARATION: int = 12`
- L67 `BUTTON_HEIGHT: float = 56.0`
- L70 `TITLE_FONT_SIZE: int = 20` — Type sized to the plate: a 44 px gold title was too much for it and the HUD's own 14 px too little, so the menu takes the size a 320 px column reads at.
- L71 `BODY_FONT_SIZE: int = 15`
- L72 `BUTTON_FONT_SIZE: int = 20`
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
- L225-241 `_build_stack`
- L244-273 `_build_confirm`
- L276-281 `_make_centre`
- L287-300 `_add_frame`
- L303-310 `_make_title`
- L316-328 `_add_row`
- L331-341 `_frame_box`
- L346-347 `_sync_to_viewport`

Uses: DebugMenuPopup, SettingsRowChrome, TranslationLoader
Used by: GDTest/BattleControllerPlaytestTest.gd, GDTest/PauseMenuPlaytestTest.gd, Scenes/BattleScene/PauseMenuBinding.gd
Loads: —

