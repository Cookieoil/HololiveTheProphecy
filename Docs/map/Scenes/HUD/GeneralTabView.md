<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GeneralTabView.gd` — `class_name GeneralTabView` extends `VBoxContainer`

`364` lines · [back to the map](../../../CODEBASE_MAP.md)

> The General page of the options window: interface language and its sample words, plus the Gameplay group holding the Battle Speed gauge. View-only, like every p…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L20 `language_changed(locale: String)` — The player picked a language. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
- L23 `battle_speed_changed(speed: float)` — The player picked a stop on the Battle Speed gauge. `speed` is one of GameplaySettings.SPEEDS.
- L25 `tooltip_delay_changed(delay: float)` — The player picked a Tooltip Delay stop. `delay` is one of TooltipSettings.DELAYS.
- L27 `minimal_tooltips_toggled(enabled: bool)` — The Minimal Tooltips switch was flipped.

Constants:
- L32 `TAB_TITLE: String = "General"` — The tab title, and the node name the TabContainer shows as the tab label.
- L33 `LANGUAGE_SECTION: String = "Language"`
- L34 `PREVIEW_SECTION: String = "Script Preview"`
- L35 `GAMEPLAY_SECTION: String = "Gameplay"`
- L36 `SPEED_CAPTION: String = "Battle Speed"`
- L37 `TOOLTIPS_SECTION: String = "Tooltips"`
- L38 `TOOLTIP_DELAY_CAPTION: String = "Tooltip Delay"`
- L39 `MINIMAL_CAPTION: String = "Minimal Tooltips"`
- L40 `PREVIEW_TITLE_SIZE: int = 14`
- L41 `PREVIEW_TEXT_SIZE: int = 12`
- L42 `PREVIEW_PADDING: int = 8`
- L43 `PREVIEW_ROW_SEPARATION: int = 3`
- L44 `PREVIEW_BORDER_WIDTH: int = 1`
- L45 `PREVIEW_BG: Color = Color(0.07, 0.09, 0.12, 1.0)`
- L46 `PREVIEW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER`
- L47 `NOTE_COLOR: Color = Color(0.62, 0.67, 0.75, 0.9)`
- L50 `NOTE_TEXT: String = (` — What the block is for, said on the page: a player who reads Korean and finds English sample words has to know the selector is a preview, not a shipped translati…

State:
- L59 `language_dropdown: CanvasDropdown` — The language selector, exposed so a test or the playtest runner opens the list with a real click instead of reaching into private state.
- L61 `preview_heading: Label` — The three preview controls, exposed so a test can read the words back.
- L62 `preview_tags: Label`
- L63 `preview_body: RichTextLabel`
- L65 `preview_note: Label` — The note under the preview block.
- L67 `speed_buttons: Array[Button] = []` — The Battle Speed gauge's stops, exposed so a test can click one like a player would.
- L69 `tooltip_delay_buttons: Array[Button] = []` — The Tooltip Delay gauge's stops, exposed so a test can click one like a player would.
- L71 `minimal_check: CheckBox` — The Minimal Tooltips switch, exposed so a test can flip it like a player would.
- L76 `_syncing: bool = false`
- L77 `_selected_speed_index: int = -1`
- L79 `_language_group: VBoxContainer`
- L80 `_gameplay_group: VBoxContainer`
- L81 `_gameplay_gap: Control`
- L82 `_language_visible: bool = true`
- L83 `_gameplay_visible: bool = true`
- L84 `_tooltip_group: VBoxContainer`
- L85 `_tooltip_gap: Control`
- L86 `_tooltip_visible: bool = true`
- L87 `_selected_delay_index: int = -1`

Public API:
- L99-103 `refresh(settings: LanguageSettings) -> void` — Pushes a record into the controls without emitting any change signal.
- L111-117 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes the gameplay record into its gauge without emitting any change signal. Every stop is written rather than only the chosen one, because the stops are a But…
- L122-125 `set_language_visible(shown: bool) -> void` — Shows or hides the language half of the page. A staged flag that is off leaves the page's other group where it was, so the tab still opens on something a player…
- L129-132 `set_gameplay_visible(shown: bool) -> void` — Shows or hides the gameplay half of the page.
- L137-140 `set_tooltips_visible(shown: bool) -> void` — Shows or hides the Tooltips group. A staged flag that is off leaves the page's other groups where they were.
- L146-154 `refresh_tooltips(settings: TooltipSettings) -> void` — Pushes the tooltip record into its controls without emitting any change signal. Every stop is written rather than only the chosen one, because the stops are a B…

Private:
- L91-94 `_init`
- L159-167 `_build_layout`
- L170-176 `_make_group`
- L179-184 `_build_gameplay_group`
- L187-193 `_build_speed_row`
- L196-202 `_build_tooltip_group`
- L205-213 `_build_tooltip_delay_row`
- L216-222 `_build_minimal_row`
- L225-227 `_refresh_group_gap`
- L230-237 `_build_language_row`
- L240-256 `_build_preview_block`
- L259-262 `_build_note`
- L265-272 `_apply_preview`
- L276-291 `_apply_face`
- L294-300 `_make_label`
- L303-314 `_make_body`
- L317-327 `_preview_box`
- L330-335 `_sample_text`
- L340-343 `_on_language_selected`
- L346-349 `_on_speed_selected`
- L352-356 `_on_tooltip_delay_selected`
- L359-362 `_on_minimal_toggled`

Uses: CanvasDropdown, FontFallbackPlan, GameplaySettings, HudOptionsChrome, LanguageSettings, SettingsRowChrome, TooltipSettings
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

