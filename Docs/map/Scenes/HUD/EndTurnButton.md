<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/EndTurnButton.gd` — `class_name EndTurnButton` extends `Button`

`214` lines · [back to the map](../../../CODEBASE_MAP.md)

> The turn's own control: a square plate in the bottom right corner the hand leaves free. It says the word the top bar's icon-only button could not, so the one ac…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L16 `TEXT_KEY: String = "ui.battle.end_turn"` — Locale key and English source the plate draws (Data/Localization/ui_strings.json).
- L17 `TEXT_SOURCE: String = "End Turn"`
- L18 `FONT_SIZE: int = 16`
- L19 `CONTENT_MARGIN: int = 8`
- L22 `CORNER_RADIUS: int = 0` — Square corners and a two-pixel edge: the same flat surface as the pause menu, the options window and the debug palette.
- L23 `BORDER_WIDTH: int = 2`
- L25 `GLOW_BLEED: float = 12.0` — How far the readiness glow bleeds past the plate, and the preset it wears.
- L26 `GLOW_PRESET: OutlineGlow.Preset = OutlineGlow.Preset.ARCANE_GOLD`
- L29 `FADE_IN_TIME: float = 0.24` — The two half-beats of a turn: the plate arrives with the hand, and leaves on the press that ends the turn.
- L30 `FADE_OUT_TIME: float = 0.16`
- L31 `STATES: Array[String]`
- L32 `FILL: Color = HotkeysTabView.KEYCAP_BG`
- L33 `FILL_HOVER: Color = HotkeysTabView.KEYCAP_HOVER_BG`
- L34 `FILL_PRESSED: Color = HotkeysTabView.KEYCAP_PRESSED_BG`
- L35 `EDGE: Color = HotkeysTabView.KEYCAP_BORDER`
- L36 `EDGE_HOVER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER`
- L37 `FILL_DISABLED: Color = SettingsRowChrome.CONTROL_DISABLED_BG`
- L38 `EDGE_DISABLED: Color`
- L39 `INK: Color = DebugMenuPopup.READOUT_COLOR`
- L42 `INK_HOVER: Color = DebugMenuPopup.OVERFLOW_COLOR` — The warning tone the HUD already gives a hand that would overflow: the press hands the turn to the enemy, and the ink says so.
- L43 `INK_DISABLED: Color = HotkeysTabView.CAPTION_COLOR`

State:
- L47 `_actions_left: int = 0`
- L48 `_glow: OutlineGlow`
- L49 `_ready_lit: bool = false`
- L50 `_fade_tween: Tween`

Public API:
- L74-76 `set_actions_left(count: int) -> void` — Sets the actions the player has left and lights the plate when none are. The top bar's own refresh calls this, so a spent action updates both readouts on the sa…
- L82-84 `set_interactive(enabled: bool) -> void` — Opens or closes the press without leaving the glow lit. The scene sets this wherever it used to write `disabled`, so the two can never disagree.
- L89-101 `appear() -> void` — Fades the plate in. A no-op once it is on screen, so re-entering the player phase after an action does not blink the button it already draws.
- L105-116 `disappear() -> void` — Fades the plate out and hides it, so the enemy phase has no button left to press.
- L121-122 `refresh_text() -> void` — Redraws the text in this locale's words. The plate is a scene node rather than a rebuilt widget, so a language change has to reach it where it stands.
- L126-127 `is_ready_lit() -> bool` — Whether the plate is lighting the end of the turn as the only move left.
- L131-132 `actions_left() -> int` — The action count the plate is currently reading, mirrored from the top bar.
- L137-139 `refresh_accessibility() -> void` — Repaints the motion this plate owns from the accessibility profile: a reduced-motion player gets a still glow. The options window calls it right after it applie…

Private:
- L54-62 `_ready`
- L65-67 `_notification`
- L143-144 `_get_tooltip`
- L149-150 `_refresh_ready`
- L153-159 `_apply_ready`
- L162-170 `_apply_style`
- L173-183 `_box`
- L186-193 `_fill`
- L196-201 `_edge`
- L204-207 `_kill_fade`
- L211-212 `_on_faded_out`

Uses: AccessibilityProfile, DebugMenuPopup, HotkeysTabView, OutlineGlow, SettingsRowChrome, TranslationLoader
Used by: GDTest/EndTurnButtonTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

