<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/EndTurnButton.gd` — `class_name EndTurnButton` extends `Button`

`217` lines · [back to the map](../../../CODEBASE_MAP.md)

> The turn's own control: a slim bar in the bottom right corner the hand leaves free. It says the word the top bar's icon-only button could not, so the one action…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L17 `TEXT_KEY: String = "ui.battle.end_turn"` — Locale key and English source the plate draws (Data/Localization/ui_strings.json).
- L18 `TEXT_SOURCE: String = "End Turn"`
- L19 `FONT_SIZE: int = 16`
- L21 `PAD_X: int = 14` — Padding around the word: the bar is the text it draws and nothing else.
- L22 `PAD_Y: int = 8`
- L25 `CORNER_RADIUS: int = 0` — Square corners and a two-pixel edge: the same flat surface as the pause menu, the options window and the debug palette.
- L26 `BORDER_WIDTH: int = 2`
- L28 `GLOW_BLEED: float = 12.0` — How far the readiness glow bleeds past the plate, and the preset it wears.
- L29 `GLOW_PRESET: OutlineGlow.Preset = OutlineGlow.Preset.ARCANE_GOLD`
- L32 `FADE_IN_TIME: float = 0.24` — The two half-beats of a turn: the plate arrives with the hand, and leaves on the press that ends the turn.
- L33 `FADE_OUT_TIME: float = 0.16`
- L34 `STATES: Array[String]`
- L35 `FILL: Color = HotkeysTabView.KEYCAP_BG`
- L36 `FILL_HOVER: Color = HotkeysTabView.KEYCAP_HOVER_BG`
- L37 `FILL_PRESSED: Color = HotkeysTabView.KEYCAP_PRESSED_BG`
- L38 `EDGE: Color = HotkeysTabView.KEYCAP_BORDER`
- L39 `EDGE_HOVER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER`
- L40 `FILL_DISABLED: Color = SettingsRowChrome.CONTROL_DISABLED_BG`
- L41 `EDGE_DISABLED: Color`
- L42 `INK: Color = DebugMenuPopup.READOUT_COLOR`
- L45 `INK_HOVER: Color = DebugMenuPopup.OVERFLOW_COLOR` — The warning tone the HUD already gives a hand that would overflow: the press hands the turn to the enemy, and the ink says so.
- L46 `INK_DISABLED: Color = HotkeysTabView.CAPTION_COLOR`

State:
- L50 `_actions_left: int = 0`
- L51 `_glow: OutlineGlow`
- L52 `_ready_lit: bool = false`
- L53 `_fade_tween: Tween`

Public API:
- L77-79 `set_actions_left(count: int) -> void` — Sets the actions the player has left and lights the plate when none are. The top bar's own refresh calls this, so a spent action updates both readouts on the sa…
- L85-87 `set_interactive(enabled: bool) -> void` — Opens or closes the press without leaving the glow lit. The scene sets this wherever it used to write `disabled`, so the two can never disagree.
- L92-104 `appear() -> void` — Fades the plate in. A no-op once it is on screen, so re-entering the player phase after an action does not blink the button it already draws.
- L108-119 `disappear() -> void` — Fades the plate out and hides it, so the enemy phase has no button left to press.
- L124-125 `refresh_text() -> void` — Redraws the text in this locale's words. The plate is a scene node rather than a rebuilt widget, so a language change has to reach it where it stands.
- L129-130 `is_ready_lit() -> bool` — Whether the plate is lighting the end of the turn as the only move left.
- L134-135 `actions_left() -> int` — The action count the plate is currently reading, mirrored from the top bar.
- L140-142 `refresh_accessibility() -> void` — Repaints the motion this plate owns from the accessibility profile: a reduced-motion player gets a still glow. The options window calls it right after it applie…

Private:
- L57-65 `_ready`
- L68-70 `_notification`
- L146-147 `_get_tooltip`
- L152-153 `_refresh_ready`
- L156-162 `_apply_ready`
- L165-173 `_apply_style`
- L176-186 `_box`
- L189-196 `_fill`
- L199-204 `_edge`
- L207-210 `_kill_fade`
- L214-215 `_on_faded_out`

Uses: AccessibilityProfile, DebugMenuPopup, HotkeysTabView, OutlineGlow, SettingsRowChrome, TranslationLoader
Used by: GDTest/ConvertButtonTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/TooltipDisciplineTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

