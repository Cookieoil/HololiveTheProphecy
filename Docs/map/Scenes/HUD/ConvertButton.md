<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ConvertButton.gd` — `class_name ConvertButton` extends `Button`

`199` lines · [back to the map](../../../CODEBASE_MAP.md)

> The turn's second leaf control: one action traded for one merge, parked directly under the End Turn plate so both leaves of a turn sit in the hand's free corner…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L21 `TEXT_KEY: String = "ui.battle.convert"` — Locale key and English source the plate draws (Data/Localization/ui_strings.json).
- L22 `TEXT_SOURCE: String = "Convert"`
- L24 `FONT_SIZE: int = 16` — The End Turn plate's own type and padding, so the pair stands one height and one width.
- L25 `PAD_X: int = 14`
- L26 `PAD_Y: int = 8`
- L28 `CORNER_RADIUS: int = 0` — The square corners and edge the rest of the HUD wears, two pixels like the plate above it.
- L29 `BORDER_WIDTH: int = 2`
- L31 `FADE_IN_TIME: float = 0.24` — The two half-beats of a turn, on the End Turn plate's own timing so the pair moves as one.
- L32 `FADE_OUT_TIME: float = 0.16`
- L33 `STATES: Array[String]`
- L34 `FILL: Color = HotkeysTabView.KEYCAP_BG`
- L35 `FILL_HOVER: Color = HotkeysTabView.KEYCAP_HOVER_BG`
- L36 `FILL_PRESSED: Color = HotkeysTabView.KEYCAP_PRESSED_BG`
- L37 `EDGE: Color = HotkeysTabView.KEYCAP_BORDER`
- L38 `EDGE_HOVER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER`
- L39 `FILL_DISABLED: Color = SettingsRowChrome.CONTROL_DISABLED_BG`
- L40 `EDGE_DISABLED: Color`
- L41 `INK: Color = DebugMenuPopup.READOUT_COLOR`
- L44 `INK_HOVER: Color = HudTooltip.TITLE_COLOR` — The accent tone a hover lifts the ink to. Not the End Turn plate's warning amber: this press spends an action rather than the whole turn.
- L45 `INK_DISABLED: Color = HotkeysTabView.CAPTION_COLOR`

State:
- L49 `_actions_left: int = 0`
- L50 `_interactive: bool = false`
- L51 `_fade_tween: Tween`

Public API:
- L74-76 `set_actions_left(count: int) -> void` — Sets the actions the player has left. Zero disables the plate, because a press with nothing to spend is the dead click `_handle_convert()` would only answer wit…
- L82-84 `set_interactive(enabled: bool) -> void` — Opens or closes the press for this turn. The scene sets this wherever it used to write `disabled`, so the action count and the turn's phase can never disagree.
- L89-100 `appear() -> void` — Fades the plate in beside the End Turn plate. A no-op once it is on screen, so re-entering the player phase after an action does not blink the button it already…
- L105-117 `disappear() -> void` — Fades the plate out, closes the press and hides it, so the enemy phase has no button left to press and no stale permission for when it comes back.
- L122-123 `refresh_text() -> void` — Redraws the text in this locale's words. The plate is a scene node rather than a rebuilt widget, so a language change has to reach it where it stands.
- L127-128 `actions_left() -> int` — The action count the plate is currently reading, mirrored from the top bar.
- L132-133 `is_pressable() -> bool` — Whether the plate would accept a press right now: the turn is open and an action is left.

Private:
- L55-62 `_ready`
- L65-67 `_notification`
- L137-138 `_get_tooltip`
- L143-144 `_refresh_disabled`
- L147-155 `_apply_style`
- L158-168 `_box`
- L171-178 `_fill`
- L181-186 `_edge`
- L189-192 `_kill_fade`
- L196-197 `_on_faded_out`

Uses: AccessibilityProfile, DebugMenuPopup, HotkeysTabView, HudTooltip, SettingsRowChrome, TranslationLoader
Used by: GDTest/ConvertButtonTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

