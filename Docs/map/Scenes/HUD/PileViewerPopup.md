<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PileViewerPopup.gd` — `class_name PileViewerPopup` extends `Control`

`530` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L53 `VALUE_COLOR: Color = Color(0.96, 0.86, 0.53, 1.0)` — The value a card plays with, in the card colour rather than the readout's grey.
- L55 `VALUE_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)` — The same two for a high-contrast reader: both lines are lifted to near-white.
- L56 `SECTION_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L58 `TITLE_FONT_SIZE: int = 14`
- L59 `HINT_FONT_SIZE: int = 12`
- L60 `SUMMARY_FONT_SIZE: int = 12`
- L61 `EMPTY_FONT_SIZE: int = 12`
- L62 `CARD_VALUE_FONT_SIZE: int = 26`
- L63 `CARD_TAG_FONT_SIZE: int = 11`
- L64 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L65 `TAB_FONT_SIZE: int = 12`
- L66 `TAB_PADDING: float = 10.0`
- L69 `GRID_COLUMNS: int = 5` — Five tiles to a row: wide enough to read a value at a glance, narrow enough that a 15-card pile is three rows instead of a wall.
- L70 `CARD_SIZE: Vector2 = Vector2(112.0, 148.0)`
- L71 `CARD_BORDER_WIDTH: int = 2`
- L72 `CARD_BOX_RADIUS: int = 6`
- L73 `CARD_PADDING: int = 6`
- L74 `FADE_TIME: float = 0.12`
- L78 `KEY_TITLE_DECK: String = "ui.pile_viewer.title.deck"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L79 `SOURCE_TITLE_DECK: String = "DRAW PILE"`
- L80 `KEY_TITLE_DISCARD: String = "ui.pile_viewer.title.discard"`
- L81 `SOURCE_TITLE_DISCARD: String = "DISCARD PILE"`
- L82 `KEY_TAB_DECK: String = "ui.pile_viewer.tab.deck"`
- L83 `SOURCE_TAB_DECK: String = "Deck (%d)"`
- L84 `KEY_TAB_DISCARD: String = "ui.pile_viewer.tab.discard"`
- L85 `SOURCE_TAB_DISCARD: String = "Discard (%d)"`
- L86 `KEY_HINT_DECK: String = "ui.pile_viewer.hint.deck"`
- L87 `SOURCE_HINT_DECK: String`
- L88 `KEY_HINT_DISCARD: String = "ui.pile_viewer.hint.discard"`
- L89 `SOURCE_HINT_DISCARD: String`
- L90 `KEY_EMPTY_DECK: String = "ui.pile_viewer.empty.deck"`
- L91 `SOURCE_EMPTY_DECK: String = "The draw pile is empty."`
- L92 `KEY_EMPTY_DISCARD: String = "ui.pile_viewer.empty.discard"`
- L93 `SOURCE_EMPTY_DISCARD: String = "The discard pile is empty."`
- L94 `KEY_SUMMARY: String = "ui.pile_viewer.summary"`
- L95 `SOURCE_SUMMARY: String = "%d cards   •   %d Odd / %d Even"`
- L96 `KEY_TAG_ODD: String = "ui.pile_viewer.tag.odd"`
- L97 `SOURCE_TAG_ODD: String = "Odd"`
- L98 `KEY_TAG_EVEN: String = "ui.pile_viewer.tag.even"`
- L99 `SOURCE_TAG_EVEN: String = "Even"`
- L100 `KEY_CLOSE: String = "ui.pile_viewer.close"`
- L101 `SOURCE_CLOSE: String = "Close"`

State:
- L107 `title_label: Label` — The window's own controls, exposed so tooling can click a real close button, switch a real tab and read the list back without reaching into private state.
- L108 `hint_label: Label`
- L109 `summary_label: Label`
- L110 `close_button: Button`
- L111 `tabs: TabContainer`
- L112 `deck_grid: GridContainer`
- L113 `discard_grid: GridContainer`
- L114 `deck_empty: Label`
- L115 `discard_empty: Label`
- L119 `_backdrop: ColorRect`
- L120 `_panel: PanelContainer`
- L121 `_deck_scroll: ScrollContainer`
- L122 `_discard_scroll: ScrollContainer`
- L123 `_deck_cards: Array[Card] = []`
- L124 `_discard_cards: Array[Card] = []`

Public API:
- L171-176 `open_with(deck: Array[Card], discard: Array[Card]) -> void` — Shows the viewer with the two piles. The cards are copied into the lists it renders, so a later state change only reaches the viewer through a fresh `refresh()`…
- L183-193 `refresh(deck: Array[Card], discard: Array[Card], tab: String = "") -> void` — Redraws both lists and their counters without changing which page is showing.
- L199-209 `show_tab(tab: String) -> bool` — Selects a pile by its id. Tooling seam: the binding and a test both land here.
- L214-217 `current_tab_key() -> String` — The id of the pile on screen, so the binding can tell a second click on the same stat from a click on the other one.
- L221-222 `is_open() -> bool` — True while the viewer is on screen.
- L226-230 `close_popup() -> void` — Hides the viewer and tells its owner, so the button that opened it can catch up.

Private:
- L129-135 `_init`
- L138-148 `_ready`
- L153-162 `_input`
- L235-264 `_build_layout`
- L267-283 `_build_header`
- L286-289 `_build_hint`
- L292-302 `_build_tabs`
- L305-341 `_build_page`
- L344-346 `_build_summary`
- L349-356 `_fill_grid`
- L359-386 `_make_card_tile`
- L389-395 `_sync_tab_titles`
- L398-408 `_sync_empty_states`
- L411-428 `_apply_copy`
- L431-434 `_animate_in`
- L437-446 `_fit_to_viewport`
- L449-450 `_rank_text`
- L453-455 `_parity_text`
- L458-459 `_copy`
- L462-469 `_to_int`
- L472-476 `_tab_title`
- L479-484 `_make_label`
- L487-488 `_value_color`
- L491-492 `_section_color`
- L495-505 `_panel_box`
- L508-515 `_card_box`
- L520-523 `_on_backdrop_gui_input`
- L526-527 `_on_tab_changed`

Uses: AccessibilityProfile, Card, CardUI, DebugMenuPopup, HudOptionsChrome, PileSummary, TranslationLoader
Used by: GDTest/PileViewerPlaytestTest.gd, Scenes/BattleScene/PileViewerBinding.gd
Loads: —

