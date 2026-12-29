<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/TelemetryConsentPopup.gd` — `class_name TelemetryConsentPopup` extends `Control`

`327` lines · [back to the map](../../../CODEBASE_MAP.md)

> First-launch disclosure for gameplay telemetry: a full-screen modal that asks the player whether their decisions may be collected to improve game design. Built…

Sections: Signals · Constants · Public Variables · Private Variables · Public Methods · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

Signals:
- L13 `decided(agreed: bool)` — The player answered. Agreed false means "do not collect anything".

Constants:
- L17 `HEADER_TEXT: String = "Data Consent"`
- L18 `MAIN_TEXT: String`
- L19 `SUB_TEXT: String = \`
- L22 `ALLOW_TEXT: String = "Allow"`
- L23 `DECLINE_TEXT: String = "Decline"`
- L26 `PANEL_WIDTH: float = 660.0` — Panel geometry and type scale.
- L27 `HEADER_FONT_SIZE: int = 30`
- L28 `MAIN_FONT_SIZE: int = 21`
- L29 `SUB_FONT_SIZE: int = 17`
- L30 `BUTTON_FONT_SIZE: int = 21`
- L33 `HEADER_PAD_X: int = 46` — Padding around the header text, so the plate hugs the title instead of spanning the whole window.
- L34 `HEADER_PAD_Y: int = 12`
- L38 `FRAME_BORDER: int = 2` — The frame is thin; the header plate sits inside it with a deliberately thicker blue border, which is what makes the top read as the heavier edge.
- L39 `HEADER_BORDER: int = 4`
- L43 `DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.6)` — Stage behind the window: dark enough to read against, light enough that the battle stays visible through it.
- L45 `FRAME_BG: Color = Color(0.06, 0.07, 0.10, 1.0)` — Window: black plate with a blue frame, matching the disclosure mock-up.
- L46 `FRAME_BORDER_COLOR: Color = Color(0.24, 0.48, 0.74, 1.0)`
- L47 `HEADER_BG: Color = Color(0.11, 0.19, 0.30, 1.0)`
- L48 `HEADER_BORDER_COLOR: Color = Color(0.34, 0.62, 0.89, 1.0)`
- L50 `HEADER_COLOR: Color = Color(0.96, 0.97, 1.0, 1.0)`
- L51 `MAIN_COLOR: Color = Color(0.93, 0.94, 0.97, 1.0)`
- L52 `SUB_COLOR: Color = Color(0.70, 0.74, 0.81, 1.0)`
- L56 `ALLOW_BG: Color = Color(0.40, 0.72, 0.34, 1.0)` — Buttons: a green "Allow" and a red "Decline", each with a darker outline and near-black label ink, as in the mock-up.
- L57 `ALLOW_HOVER: Color = Color(0.47, 0.80, 0.40, 1.0)`
- L58 `ALLOW_BORDER: Color = Color(0.16, 0.38, 0.14, 1.0)`
- L59 `DECLINE_BG: Color = Color(0.85, 0.42, 0.45, 1.0)`
- L60 `DECLINE_HOVER: Color = Color(0.92, 0.50, 0.53, 1.0)`
- L61 `DECLINE_BORDER: Color = Color(0.52, 0.19, 0.23, 1.0)`
- L62 `BUTTON_INK: Color = Color(0.09, 0.11, 0.10, 1.0)`
- L63 `BUTTON_SIZE: Vector2 = Vector2(220.0, 58.0)`
- L66 `OPEN_FADE_TIME: float = 0.25` — How long the disclosure takes to arrive. It owns the screen before anything else has drawn, so fading it in is what keeps the first frame of the game from being…

State:
- L72 `consent: TelemetryConsent = TelemetryConsent.load_from()` — The consent record this popup writes to. Injectable so tests can point it at a throwaway path.
- L74 `agree_button: Button` — Exposed for tests: pressing these is the same as the player clicking them.
- L75 `decline_button: Button`
- L77 `header_label: Label` — Exposed for tests, so the required wording and button order can be locked.
- L78 `main_label: Label`
- L79 `sub_label: Label`
- L80 `buttons_row: HBoxContainer`
- L85 `_asked_this_launch: bool = false`
- L86 `_header_slot: MarginContainer`
- L87 `_header_row: CenterContainer`
- L88 `_fade_tween: Tween`

Public API:
- L97-98 `static should_prompt_this_launch() -> bool` — True while this launch has not asked yet. Deliberately ignores the stored answer: the disclosure is shown once per launch so a returning player still sees what…
- L102-103 `static reset_launch_flag() -> void` — Test seam: forgets the launch flag so the once-per-launch rule can be checked.
- L119-125 `open() -> void` — Shows the panel. Callers `await decided` to hold the game until answered.
- L128-129 `is_open() -> bool`
- L133-138 `decide(agreed: bool) -> void` — Records the answer and closes. Exposed so a test can decide without a click.

Private:
- L107-114 `_ready`
- L142-143 `_fade_in`
- L147-151 `_sync_to_viewport`
- L154-180 `_build_ui`
- L183-208 `_build_header`
- L211-219 `_sync_header_lift`
- L222-240 `_build_body`
- L243-258 `_build_buttons`
- L261-269 `_make_wrapped_label`
- L272-285 `_make_button`
- L288-294 `_make_button_style`
- L297-303 `_make_frame_style`
- L306-316 `_make_header_style`
- L320-321 `_on_agree_pressed`
- L324-325 `_on_decline_pressed`

Uses: AccessibilityProfile, HudValues, TelemetryConsent
Used by: GDTest/BattleStagePlaytestTest.gd, GDTest/ConvertButtonTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/PauseMenuPlaytestTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ConsentGateBinding.gd
Loads: —

