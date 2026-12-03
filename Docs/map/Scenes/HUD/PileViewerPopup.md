<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PileViewerPopup.gd` — `class_name PileViewerPopup` extends `Control`

`474` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Deck / Discard pile viewer, opened from the two top-bar stat widgets. Built in code like the options window and the tester palette, so no `.tscn` has to be…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L22 `closed` — The viewer closed itself (its close button or a click on the backdrop), so the owner can re-label whatever opened it.

Constants:
- L27 `TAB_DECK: String = "deck"` — The two piles the viewer shows, as the stable ids the binding and a test use.
- L28 `TAB_DISCARD: String = "discard"`
- L29 `TAB_INDEX_DECK: int = 0`
- L30 `TAB_INDEX_DISCARD: int = 1`
- L32 `PANEL_WIDTH: float = 760.0`
- L33 `PANEL_HEIGHT: float = 520.0`
- L35 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L36 `PADDING: int = 14`
- L37 `ROW_SEPARATION: int = 8`
- L39 `CORNER_RADIUS: int = 0` — Square corners (0 px): the viewer and the debug palette are one flat surface.
- L41 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L44 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)` — A dim over the battlefield: heavy enough that the list reads as the focus, light enough that the board still shows through as context.
- L47 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L48 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L49 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L50 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L51 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L53 `TITLE_FONT_SIZE: int = 14`
- L54 `HINT_FONT_SIZE: int = 12`
- L55 `SUMMARY_FONT_SIZE: int = 12`
- L56 `EMPTY_FONT_SIZE: int = 12`
- L57 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L58 `TAB_FONT_SIZE: int = 12`
- L59 `TAB_PADDING: float = 10.0`
- L63 `GRID_COLUMNS: int = 6` — Six to a row: the width of a card in hand (CardUI.CARD_SIZE) times six plus its separations still fits inside PANEL_WIDTH, so a 15-card pile is three rows inste…
- L64 `FADE_TIME: float = 0.12`
- L68 `KEY_TITLE_DECK: String = "ui.pile_viewer.title.deck"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L69 `SOURCE_TITLE_DECK: String = "DRAW PILE"`
- L70 `KEY_TITLE_DISCARD: String = "ui.pile_viewer.title.discard"`
- L71 `SOURCE_TITLE_DISCARD: String = "DISCARD PILE"`
- L72 `KEY_TAB_DECK: String = "ui.pile_viewer.tab.deck"`
- L73 `SOURCE_TAB_DECK: String = "Deck (%d)"`
- L74 `KEY_TAB_DISCARD: String = "ui.pile_viewer.tab.discard"`
- L75 `SOURCE_TAB_DISCARD: String = "Discard (%d)"`
- L76 `KEY_HINT_DECK: String = "ui.pile_viewer.hint.deck"`
- L77 `SOURCE_HINT_DECK: String`
- L78 `KEY_HINT_DISCARD: String = "ui.pile_viewer.hint.discard"`
- L79 `SOURCE_HINT_DISCARD: String`
- L80 `KEY_EMPTY_DECK: String = "ui.pile_viewer.empty.deck"`
- L81 `SOURCE_EMPTY_DECK: String = "The draw pile is empty."`
- L82 `KEY_EMPTY_DISCARD: String = "ui.pile_viewer.empty.discard"`
- L83 `SOURCE_EMPTY_DISCARD: String = "The discard pile is empty."`
- L84 `KEY_SUMMARY: String = "ui.pile_viewer.summary"`
- L85 `SOURCE_SUMMARY: String = "%d cards   •   %d Odd / %d Even"`
- L86 `KEY_CLOSE: String = "ui.pile_viewer.close"`
- L87 `SOURCE_CLOSE: String = "Close"`

State:
- L93 `title_label: Label` — The window's own controls, exposed so tooling can click a real close button, switch a real tab and read the list back without reaching into private state.
- L94 `hint_label: Label`
- L95 `summary_label: Label`
- L96 `close_button: Button`
- L97 `tabs: TabContainer`
- L98 `deck_grid: GridContainer`
- L99 `discard_grid: GridContainer`
- L100 `deck_empty: Label`
- L101 `discard_empty: Label`
- L105 `_backdrop: ColorRect`
- L106 `_panel: PanelContainer`
- L107 `_deck_scroll: ScrollContainer`
- L108 `_discard_scroll: ScrollContainer`
- L109 `_deck_cards: Array[Card] = []`
- L110 `_discard_cards: Array[Card] = []`

Public API:
- L157-162 `open_with(deck: Array[Card], discard: Array[Card]) -> void` — Shows the viewer with the two piles. The cards are copied into the lists it renders, so a later state change only reaches the viewer through a fresh `refresh()`…
- L169-179 `refresh(deck: Array[Card], discard: Array[Card], tab: String = "") -> void` — Redraws both lists and their counters without changing which page is showing.
- L185-195 `show_tab(tab: String) -> bool` — Selects a pile by its id. Tooling seam: the binding and a test both land here.
- L200-203 `current_tab_key() -> String` — The id of the pile on screen, so the binding can tell a second click on the same stat from a click on the other one.
- L207-208 `is_open() -> bool` — True while the viewer is on screen.
- L212-216 `close_popup() -> void` — Hides the viewer and tells its owner, so the button that opened it can catch up.

Private:
- L115-121 `_init`
- L124-134 `_ready`
- L139-148 `_input`
- L221-250 `_build_layout`
- L253-269 `_build_header`
- L272-275 `_build_hint`
- L278-288 `_build_tabs`
- L291-327 `_build_page`
- L330-332 `_build_summary`
- L335-342 `_fill_grid`
- L348-357 `_make_card_tile`
- L360-366 `_sync_tab_titles`
- L369-379 `_sync_empty_states`
- L382-399 `_apply_copy`
- L402-405 `_animate_in`
- L408-417 `_fit_to_viewport`
- L420-421 `_copy`
- L424-431 `_to_int`
- L434-438 `_tab_title`
- L441-446 `_make_label`
- L449-459 `_panel_box`
- L464-467 `_on_backdrop_gui_input`
- L470-471 `_on_tab_changed`

Uses: AccessibilityProfile, Card, CardFace, DebugMenuPopup, HudOptionsChrome, PileSummary, TranslationLoader
Used by: GDTest/PileViewerPlaytestTest.gd, Scenes/BattleScene/PileViewerBinding.gd, Tools/SnapshotRunner.gd
Loads: —

