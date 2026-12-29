<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ResumeRunPrompt.gd` — `class_name ResumeRunPrompt` extends `Control`

`208` lines · [back to the map](../../../CODEBASE_MAP.md)

> The launch-time offer to continue the run the player was in. Built in code, for the same reason the consent gate and the tester palette are: the battle scene ca…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L15 `decided(resume: bool)` — The player answered. True keeps the stored run, false starts a fresh one.

Constants:
- L21 `HEADER_KEY: String = "ui.resume_run.title"` — Locale keys and their English sources (`Data/Localization/ui_strings.json`). A key with no translation draws the source, so an untranslated build reads exactly…
- L22 `HEADER_TEXT: String = "Continue Run"`
- L23 `HINT_KEY: String = "ui.resume_run.hint"`
- L24 `HINT_TEXT: String`
- L25 `RESUME_KEY: String = "ui.resume_run.resume"`
- L26 `RESUME_TEXT: String = "Resume"`
- L27 `NEW_RUN_KEY: String = "ui.resume_run.new_run"`
- L28 `NEW_RUN_TEXT: String = "New Run"`
- L29 `PANEL_WIDTH: float = 620.0`
- L30 `HEADER_FONT_SIZE: int = 28`
- L31 `BODY_FONT_SIZE: int = 18`
- L32 `BUTTON_FONT_SIZE: int = 20`
- L33 `BUTTON_SIZE: Vector2 = Vector2(200.0, 54.0)`
- L34 `DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.62)`
- L35 `FRAME_BG: Color = Color(0.06, 0.07, 0.10, 1.0)`
- L36 `FRAME_BORDER_COLOR: Color = Color(0.24, 0.48, 0.74, 1.0)`
- L37 `HEADER_COLOR: Color = Color(0.96, 0.97, 1.0, 1.0)`
- L38 `BODY_COLOR: Color = Color(0.80, 0.84, 0.90, 1.0)`
- L39 `WARNING_COLOR: Color = Color(0.95, 0.76, 0.38, 1.0)`
- L42 `OPEN_FADE_TIME: float = 0.25` — How long the offer takes to arrive. It is the first board a returning player sees, so it fades in rather than replacing whatever was on screen before it.

State:
- L48 `chose_resume: bool = false` — What the player chose. Read by the caller after `decided` fires, so no caller has to take the signal's argument as an untyped value.
- L50 `resume_button: Button` — Exposed so a test (or the playtest driver) can press the same two buttons a player sees.
- L51 `new_run_button: Button`
- L52 `header_label: Label`
- L53 `body_label: Label`
- L54 `hint_label: Label`
- L55 `warning_label: Label`
- L59 `_fade_tween: Tween`

Public API:
- L76-90 `open(detail: String, warning: String = "") -> void` — Shows the offer. `detail` names the run, `warning` carries a note about the data it was saved under (empty when the numbers have not moved).
- L94-95 `is_open() -> bool` — True while the offer is on screen.
- L99-104 `decide(resume: bool) -> void` — Answers without a click. Exposed so a test can decide the same way a player does.

Private:
- L63-70 `_ready`
- L109-110 `_fade_in`
- L113-168 `_build_ui`
- L171-179 `_make_label`
- L182-187 `_make_button`
- L190-196 `_sync_to_viewport`
- L201-202 `_on_resume_pressed`
- L205-206 `_on_new_run_pressed`

Uses: AccessibilityProfile, HudValues, TranslationLoader
Used by: GDTest/RunSaveResumePlaytestTest.gd, Scenes/BattleScene/RunSaveBinding.gd
Loads: —

