<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GeneralTabView.gd` — `class_name GeneralTabView` extends `VBoxContainer`

`292` lines · [back to the map](../../../CODEBASE_MAP.md)

> The General page of the options window: interface language and its sample words, plus the Gameplay group holding the Battle Speed gauge. View-only, like every p…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L20 `language_changed(locale: String)` — The player picked a language. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
- L23 `battle_speed_changed(speed: float)` — The player picked a stop on the Battle Speed gauge. `speed` is one of GameplaySettings.SPEEDS.

Constants:
- L28 `TAB_TITLE: String = "General"` — The tab title, and the node name the TabContainer shows as the tab label.
- L29 `LANGUAGE_SECTION: String = "Language"`
- L30 `PREVIEW_SECTION: String = "Script Preview"`
- L31 `GAMEPLAY_SECTION: String = "Gameplay"`
- L32 `SPEED_CAPTION: String = "Battle Speed"`
- L33 `PREVIEW_TITLE_SIZE: int = 14`
- L34 `PREVIEW_TEXT_SIZE: int = 12`
- L35 `PREVIEW_PADDING: int = 8`
- L36 `PREVIEW_ROW_SEPARATION: int = 3`
- L37 `PREVIEW_BORDER_WIDTH: int = 1`
- L38 `PREVIEW_BG: Color = Color(0.07, 0.09, 0.12, 1.0)`
- L39 `PREVIEW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER`
- L40 `NOTE_COLOR: Color = Color(0.62, 0.67, 0.75, 0.9)`
- L43 `NOTE_TEXT: String = (` — What the block is for, said on the page: a player who reads Korean and finds English sample words has to know the selector is a preview, not a shipped translati…

State:
- L52 `language_dropdown: CanvasDropdown` — The language selector, exposed so a test or the playtest runner opens the list with a real click instead of reaching into private state.
- L54 `preview_heading: Label` — The three preview controls, exposed so a test can read the words back.
- L55 `preview_tags: Label`
- L56 `preview_body: RichTextLabel`
- L58 `preview_note: Label` — The note under the preview block.
- L60 `speed_buttons: Array[Button] = []` — The Battle Speed gauge's stops, exposed so a test can click one like a player would.
- L65 `_syncing: bool = false`
- L66 `_selected_speed_index: int = -1`
- L68 `_language_group: VBoxContainer`
- L69 `_gameplay_group: VBoxContainer`
- L70 `_gameplay_gap: Control`
- L71 `_language_visible: bool = true`
- L72 `_gameplay_visible: bool = true`

Public API:
- L84-88 `refresh(settings: LanguageSettings) -> void` — Pushes a record into the controls without emitting any change signal.
- L96-102 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes the gameplay record into its gauge without emitting any change signal. Every stop is written rather than only the chosen one, because the stops are a But…
- L107-110 `set_language_visible(shown: bool) -> void` — Shows or hides the language half of the page. A staged flag that is off leaves the page's other group where it was, so the tab still opens on something a player…
- L114-117 `set_gameplay_visible(shown: bool) -> void` — Shows or hides the gameplay half of the page.

Private:
- L76-79 `_init`
- L122-129 `_build_layout`
- L132-138 `_make_group`
- L141-146 `_build_gameplay_group`
- L149-161 `_build_speed_row`
- L164-165 `_refresh_group_gap`
- L168-178 `_build_language_row`
- L181-197 `_build_preview_block`
- L200-203 `_build_note`
- L206-213 `_apply_preview`
- L217-232 `_apply_face`
- L235-241 `_make_label`
- L244-255 `_make_body`
- L258-268 `_preview_box`
- L271-276 `_sample_text`
- L281-284 `_on_language_selected`
- L287-290 `_on_speed_selected`

Uses: CanvasDropdown, FontFallbackPlan, GameplaySettings, HudOptionsChrome, LanguageSettings, SettingsRowChrome
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

