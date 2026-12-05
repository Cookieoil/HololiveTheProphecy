<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ResumeRunPrompt.gd` — `class_name ResumeRunPrompt` extends `Control`

`180` lines · [back to the map](../../../CODEBASE_MAP.md)

> The launch-time offer to continue the run the player was in. Built in code, for the same reason the consent gate and the tester palette are: the battle scene ca…

Sections: Signals · Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L15 `decided(resume: bool)` — The player answered. True keeps the stored run, false starts a fresh one.

Constants:
- L19 `HEADER_TEXT: String = "Continue Run"`
- L20 `RESUME_TEXT: String = "Resume"`
- L21 `NEW_RUN_TEXT: String = "New Run"`
- L22 `PANEL_WIDTH: float = 620.0`
- L23 `HEADER_FONT_SIZE: int = 28`
- L24 `BODY_FONT_SIZE: int = 18`
- L25 `BUTTON_FONT_SIZE: int = 20`
- L26 `BUTTON_SIZE: Vector2 = Vector2(200.0, 54.0)`
- L27 `DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.62)`
- L28 `FRAME_BG: Color = Color(0.06, 0.07, 0.10, 1.0)`
- L29 `FRAME_BORDER_COLOR: Color = Color(0.24, 0.48, 0.74, 1.0)`
- L30 `HEADER_COLOR: Color = Color(0.96, 0.97, 1.0, 1.0)`
- L31 `BODY_COLOR: Color = Color(0.80, 0.84, 0.90, 1.0)`
- L32 `WARNING_COLOR: Color = Color(0.95, 0.76, 0.38, 1.0)`

State:
- L38 `chose_resume: bool = false` — What the player chose. Read by the caller after `decided` fires, so no caller has to take the signal's argument as an untyped value.
- L40 `resume_button: Button` — Exposed so a test (or the playtest driver) can press the same two buttons a player sees.
- L41 `new_run_button: Button`
- L42 `header_label: Label`
- L43 `body_label: Label`
- L44 `warning_label: Label`

Public API:
- L61-72 `open(detail: String, warning: String = "") -> void` — Shows the offer. `detail` names the run, `warning` carries a note about the data it was saved under (empty when the numbers have not moved).
- L76-77 `is_open() -> bool` — True while the offer is on screen.
- L81-86 `decide(resume: bool) -> void` — Answers without a click. Exposed so a test can decide the same way a player does.

Private:
- L48-55 `_ready`
- L91-140 `_build_ui`
- L143-151 `_make_label`
- L154-159 `_make_button`
- L162-168 `_sync_to_viewport`
- L173-174 `_on_resume_pressed`
- L177-178 `_on_new_run_pressed`

Uses: —
Used by: GDTest/RunSaveResumePlaytestTest.gd, Scenes/BattleScene/RunSaveBinding.gd
Loads: —

