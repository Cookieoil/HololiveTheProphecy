<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GeneralTabView.gd` — `class_name GeneralTabView` extends `VBoxContainer`

`314` lines · [back to the map](../../../CODEBASE_MAP.md)

> The General page of the options window: the interface language and the sample words it draws, plus the Gameplay group that holds the Battle Speed gauge. View-on…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L28 `language_changed(locale: String)` — The player picked a language. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
- L31 `battle_speed_changed(speed: float)` — The player picked a stop on the Battle Speed gauge. `speed` is one of GameplaySettings.SPEEDS.

Constants:
- L36 `TAB_TITLE: String = "General"` — The tab title, and the node name the TabContainer shows as the tab label.
- L37 `LANGUAGE_SECTION: String = "Language"`
- L38 `PREVIEW_SECTION: String = "Script Preview"`
- L39 `GAMEPLAY_SECTION: String = "Gameplay"`
- L40 `SPEED_CAPTION: String = "Battle Speed"`
- L41 `PREVIEW_TITLE_SIZE: int = 14`
- L42 `PREVIEW_TEXT_SIZE: int = 12`
- L43 `PREVIEW_PADDING: int = 8`
- L44 `PREVIEW_ROW_SEPARATION: int = 3`
- L45 `PREVIEW_BORDER_WIDTH: int = 1`
- L46 `PREVIEW_BG: Color = Color(0.07, 0.09, 0.12, 1.0)`
- L47 `PREVIEW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER`
- L48 `NOTE_COLOR: Color = Color(0.62, 0.67, 0.75, 0.9)`
- L51 `NOTE_TEXT: String = (` — What the block is for, said on the page: a player who reads Korean and finds English sample words has to know the selector is a preview, not a shipped translati…

State:
- L60 `language_dropdown: CanvasDropdown` — The language selector, exposed so a test or the playtest runner opens the list with a real click instead of reaching into private state.
- L62 `preview_heading: Label` — The three preview controls, exposed so a test can read the words back.
- L63 `preview_tags: Label`
- L64 `preview_body: RichTextLabel`
- L66 `preview_note: Label` — The note under the preview block.
- L68 `speed_buttons: Array[Button] = []` — The Battle Speed gauge's stops, exposed so a test can click one like a player would.
- L74 `_syncing: bool = false`
- L75 `_selected_speed_index: int = -1`
- L80 `_language_group: VBoxContainer`
- L81 `_gameplay_group: VBoxContainer`
- L82 `_gameplay_gap: Control`
- L83 `_language_visible: bool = true`
- L84 `_gameplay_visible: bool = true`

Public API:
- L96-100 `refresh(settings: LanguageSettings) -> void` — Pushes a record into the controls without emitting any change signal.
- L108-114 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes the gameplay record into its gauge without emitting any change signal. Every stop is written rather than only the chosen one, because the stops are a But…
- L119-122 `set_language_visible(is_visible: bool) -> void` — Shows or hides the language half of the page. A staged flag that is off leaves the page's other group where it was, so the tab still opens on something a player…
- L126-129 `set_gameplay_visible(is_visible: bool) -> void` — Shows or hides the gameplay half of the page.

Private:
- L88-91 `_init`
- L134-141 `_build_layout`
- L144-150 `_make_group`
- L156-161 `_build_gameplay_group`
- L164-176 `_build_speed_row`
- L179-180 `_refresh_group_gap`
- L183-193 `_build_language_row`
- L196-212 `_build_preview_block`
- L215-218 `_build_note`
- L221-228 `_apply_preview`
- L237-252 `_apply_face`
- L255-261 `_make_label`
- L267-278 `_make_body`
- L281-291 `_preview_box`
- L294-299 `_sample_text`
- L304-307 `_on_language_selected`
- L310-313 `_on_speed_selected`

Uses: CanvasDropdown, FontFallbackPlan, GameplaySettings, HudOptionsChrome, LanguageSettings, SettingsRowChrome
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

