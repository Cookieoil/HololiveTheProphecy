<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GeneralTabView.gd` — `class_name GeneralTabView` extends `VBoxContainer`

`301` lines · [back to the map](../../../CODEBASE_MAP.md)

> The General page of the options window: the interface language and the sample words it draws, plus the Gameplay group that holds Fast Mode. View-only, like ever…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L28 `language_changed(locale: String)` — The player picked a language. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
- L30 `fast_mode_changed(enabled: bool)` — The player flipped Fast Mode.

Constants:
- L35 `TAB_TITLE: String = "General"` — The tab title, and the node name the TabContainer shows as the tab label.
- L36 `LANGUAGE_SECTION: String = "Language"`
- L37 `PREVIEW_SECTION: String = "Script Preview"`
- L38 `GAMEPLAY_SECTION: String = "Gameplay"`
- L39 `PREVIEW_TITLE_SIZE: int = 14`
- L40 `PREVIEW_TEXT_SIZE: int = 12`
- L41 `PREVIEW_PADDING: int = 8`
- L42 `PREVIEW_ROW_SEPARATION: int = 3`
- L43 `PREVIEW_BORDER_WIDTH: int = 1`
- L44 `PREVIEW_BG: Color = Color(0.07, 0.09, 0.12, 1.0)`
- L45 `PREVIEW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER`
- L46 `NOTE_COLOR: Color = Color(0.62, 0.67, 0.75, 0.9)`
- L49 `NOTE_TEXT: String = (` — What the block is for, said on the page: a player who reads Korean and finds English sample words has to know the selector is a preview, not a shipped translati…

State:
- L58 `language_dropdown: CanvasDropdown` — The language selector, exposed so a test or the playtest runner opens the list with a real click instead of reaching into private state.
- L60 `preview_heading: Label` — The three preview controls, exposed so a test can read the words back.
- L61 `preview_tags: Label`
- L62 `preview_body: RichTextLabel`
- L64 `preview_note: Label` — The note under the preview block.
- L66 `fast_mode_check: CheckBox` — The Fast Mode switch, exposed so a test can click it like a player would.
- L72 `_syncing: bool = false`
- L77 `_language_group: VBoxContainer`
- L78 `_gameplay_group: VBoxContainer`
- L79 `_gameplay_gap: Control`
- L80 `_language_visible: bool = true`
- L81 `_gameplay_visible: bool = true`

Public API:
- L93-97 `refresh(settings: LanguageSettings) -> void` — Pushes a record into the controls without emitting any change signal.
- L101-104 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes the gameplay record into its switch without emitting any change signal.
- L109-112 `set_language_visible(is_visible: bool) -> void` — Shows or hides the language half of the page. A staged flag that is off leaves the page's other group where it was, so the tab still opens on something a player…
- L116-119 `set_gameplay_visible(is_visible: bool) -> void` — Shows or hides the gameplay half of the page.

Private:
- L85-88 `_init`
- L124-131 `_build_layout`
- L134-140 `_make_group`
- L146-151 `_build_gameplay_group`
- L154-162 `_build_fast_mode_row`
- L165-166 `_refresh_group_gap`
- L169-179 `_build_language_row`
- L182-198 `_build_preview_block`
- L201-204 `_build_note`
- L207-214 `_apply_preview`
- L223-238 `_apply_face`
- L241-247 `_make_label`
- L253-264 `_make_body`
- L267-277 `_preview_box`
- L280-285 `_sample_text`
- L290-293 `_on_language_selected`
- L296-299 `_on_fast_mode_toggled`

Uses: CanvasDropdown, FontFallbackPlan, GameplaySettings, HudOptionsChrome, LanguageSettings, SettingsRowChrome
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

