<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/DisplayRevertDialog.gd` — `class_name DisplayRevertDialog` extends `Control`

`297` lines · [back to the map](../../../CODEBASE_MAP.md)

> Confirms a display-mode change before keeping it. Fullscreen, the monitor, the resolution and the aspect ratio can each leave a player looking at a black screen…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L23 `kept` — The player chose to stay on the new display mode.
- L25 `reverted` — The player chose to go back, or the countdown ran out with no answer.

Constants:
- L30 `DEFAULT_DURATION: float = 15.0` — Seconds the player has to answer before the change reverts itself.
- L31 `TITLE_TEXT: String = "DISPLAY CHANGE"`
- L32 `BODY_TEXT: String = "Keep this display mode?"`
- L33 `KEEP_TEXT: String = "Keep Changes"`
- L34 `REVERT_TEXT: String = "Revert"`
- L35 `COUNTDOWN_TEXT: String = "Reverting in %d s"`
- L37 `PANEL_WIDTH: float = 460.0`
- L38 `PANEL_PADDING: int = 18`
- L40 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L41 `ROW_SEPARATION: int = 10`
- L42 `BUTTON_SEPARATION: int = 12`
- L43 `BUTTON_SIZE: Vector2 = Vector2(150.0, 30.0)`
- L44 `CORNER_RADIUS: int = 0`
- L46 `BORDER_WIDTH: int = 2` — Accent border width, shared with the options window and the debug palette.
- L49 `HUD_THEME: Theme` — The shared HUD theme: the dialog hangs off a CanvasLayer of its own, so it wears the theme itself instead of inheriting one from the options window that opened…
- L51 `TITLE_FONT_SIZE: int = 13`
- L52 `BODY_FONT_SIZE: int = 12`
- L53 `COUNTDOWN_FONT_SIZE: int = 20`
- L57 `PANEL_BG: Color = UiPalette.PANEL_BG` — Palette lifted from the options window, so the confirmation reads as one surface with the window it covers rather than as a second design.
- L58 `PANEL_BORDER: Color = UiPalette.PANEL_BORDER`
- L59 `TITLE_COLOR: Color = UiPalette.TITLE_COLOR`
- L60 `BODY_COLOR: Color = UiPalette.READOUT_COLOR`
- L61 `COUNTDOWN_COLOR: Color = Color(1.0, 0.86, 0.45, 1.0)`
- L64 `DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.6)` — The stage the confirmation sits on, matching the consent gate: dark enough to pull the eye, light enough that the player can still recognise the window undernea…

State:
- L70 `keep_button: Button` — The two answers, exposed so a test can click the real buttons instead of calling the handler they are wired to.
- L71 `revert_button: Button`
- L73 `countdown_label: Label` — The countdown the player reads, exposed so a test can prove it counts down and stops.
- L77 `_open: bool = false`
- L78 `_remaining: float = 0.0`
- L79 `_shown_seconds: int = -1`
- L80 `_frame: PanelContainer`

Public API:
- L117-126 `open(duration: float = DEFAULT_DURATION) -> void` — Shows the confirmation and starts the clock. `duration` is a tooling seam; a real run gets DEFAULT_DURATION.
- L130-131 `is_open() -> bool` — True while a display change is waiting for an answer.
- L135-136 `remaining_seconds() -> float` — Seconds left before the change reverts itself.
- L141-147 `advance(delta: float) -> void` — Ticks the clock. Called by `_process`, and directly by a test so a countdown can be spent without waiting the frames a real one would take.
- L151-155 `keep() -> void` — Keeps the change and closes.
- L159-163 `revert() -> void` — Puts the previous display mode back and closes.
- L169-172 `dismiss() -> void` — Closes without answering. Used when the options window is torn down underneath it: there is nothing left to keep and nothing worth putting back, because the rec…

Private:
- L84-91 `_init`
- L94-98 `_ready`
- L101-102 `_process`
- L105-111 `_input`
- L176-181 `_close`
- L184-191 `_update_countdown`
- L194-202 `_sync_to_viewport`
- L205-234 `_build_ui`
- L237-250 `_build_buttons`
- L253-261 `_make_button`
- L264-273 `_make_label`
- L276-286 `_make_panel_style`
- L290-291 `_on_keep_pressed`
- L294-295 `_on_revert_pressed`

Uses: UiPalette
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsRowStyleTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Tools/PlaytestRunner.gd
Loads: res://Scenes/HUD/HudPanelTheme.tres

