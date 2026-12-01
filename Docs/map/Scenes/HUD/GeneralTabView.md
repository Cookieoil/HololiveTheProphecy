<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/GeneralTabView.gd` — `class_name GeneralTabView` extends `VBoxContainer`

`215` lines · [back to the map](../../../CODEBASE_MAP.md)

> The General page of the options window: the interface language and the sample words it draws. View-only, like every other page here: it renders the LanguageSett…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L21 `language_changed(locale: String)` — The player picked a language. `locale` is a locale id from LanguageSettings.ALL_LOCALES.

Constants:
- L26 `TAB_TITLE: String = "General"` — The tab title, and the node name the TabContainer shows as the tab label.
- L27 `LANGUAGE_SECTION: String = "Language"`
- L28 `PREVIEW_SECTION: String = "Script Preview"`
- L29 `PREVIEW_TITLE_SIZE: int = 14`
- L30 `PREVIEW_TEXT_SIZE: int = 12`
- L31 `PREVIEW_PADDING: int = 8`
- L32 `PREVIEW_ROW_SEPARATION: int = 3`
- L33 `PREVIEW_BORDER_WIDTH: int = 1`
- L34 `PREVIEW_BG: Color = Color(0.07, 0.09, 0.12, 1.0)`
- L35 `PREVIEW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER`
- L36 `NOTE_COLOR: Color = Color(0.62, 0.67, 0.75, 0.9)`
- L39 `NOTE_TEXT: String = (` — What the block is for, said on the page: a player who reads Korean and finds English sample words has to know the selector is a preview, not a shipped translati…

State:
- L48 `language_dropdown: CanvasDropdown` — The language selector, exposed so a test or the playtest runner opens the list with a real click instead of reaching into private state.
- L50 `preview_heading: Label` — The three preview controls, exposed so a test can read the words back.
- L51 `preview_tags: Label`
- L52 `preview_body: RichTextLabel`
- L54 `preview_note: Label` — The note under the preview block.
- L60 `_syncing: bool = false`

Public API:
- L72-76 `refresh(settings: LanguageSettings) -> void` — Pushes a record into the controls without emitting any change signal.

Private:
- L64-67 `_init`
- L81-86 `_build_layout`
- L89-99 `_build_language_row`
- L102-118 `_build_preview_block`
- L121-124 `_build_note`
- L127-134 `_apply_preview`
- L143-158 `_apply_face`
- L161-167 `_make_label`
- L173-184 `_make_body`
- L187-197 `_preview_box`
- L200-205 `_sample_text`
- L210-213 `_on_language_selected`

Uses: CanvasDropdown, FontFallbackPlan, HudOptionsChrome, LanguageSettings, SettingsRowChrome
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

