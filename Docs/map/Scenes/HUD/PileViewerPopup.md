<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PileViewerPopup.gd` — `class_name PileViewerPopup` extends `Control`

`765` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Deck / Discard pile viewer, opened from the two top-bar stat widgets. Built in code like the options window and the tester palette, so no `.tscn` has to be…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L28 `closed` — The viewer closed itself (its close button or a click on the backdrop), so the owner can re-label whatever opened it.

Constants:
- L33 `TAB_DECK: String = "deck"` — The two piles the viewer shows, as the stable ids the binding and a test use.
- L34 `TAB_DISCARD: String = "discard"`
- L35 `TAB_INDEX_DECK: int = 0`
- L36 `TAB_INDEX_DISCARD: int = 1`
- L38 `PANEL_WIDTH: float = 760.0`
- L39 `PANEL_HEIGHT: float = 520.0`
- L41 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L42 `PADDING: int = 14`
- L43 `ROW_SEPARATION: int = 8`
- L45 `CORNER_RADIUS: int = 0` — Square corners (0 px): the viewer and the debug palette are one flat surface.
- L47 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L50 `BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)` — A dim over the battlefield: heavy enough that the list reads as the focus, light enough that the board still shows through as context.
- L53 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L54 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L55 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L56 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L57 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L59 `TITLE_FONT_SIZE: int = 14`
- L60 `HINT_FONT_SIZE: int = 12`
- L61 `SUMMARY_FONT_SIZE: int = 12`
- L62 `EMPTY_FONT_SIZE: int = 12`
- L63 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L64 `TAB_FONT_SIZE: int = 12`
- L65 `TAB_PADDING: float = 10.0`
- L69 `GRID_COLUMNS: int = 6` — Six to a row: the width of a card in hand (CardUI.CARD_SIZE) times six plus the grid's own separations still fits inside PANEL_WIDTH, so a 15-card pile is three…
- L72 `GRID_SEPARATION: int = 14` — The gap between two tiles. Wide enough that a hovered tile, lifted by TILE_HOVER_SCALE, never touches the one beside it.
- L75 `GRID_HOVER_PADDING: int = GRID_SEPARATION` — Slack kept between the grid and the scroll container's edge, so the top, bottom and side tiles are not clipped while they are lifted.
- L79 `TILE_HOVER_SCALE: float = CardAnimator.HOVER_SCALE` — A tile answers a hover exactly like a card in hand: it scales about its own centre and draws over its neighbours, then settles back when the pointer leaves.
- L80 `TILE_HOVER_TIME: float = CardAnimator.HOVER_TWEEN_TIME`
- L81 `TILE_HOVER_Z_INDEX: int = CardAnimator.HOVER_Z_INDEX`
- L85 `SORT_FONT_SIZE: int = 11` — The sort bar above each list: one small button per key, the chosen one carrying the accent fill and an arrow saying which end the list reads from.
- L86 `SORT_MIN_HEIGHT: float = 22.0`
- L87 `SORT_SEPARATION: int = 6`
- L88 `SORT_PADDING_H: float = 8.0`
- L89 `SORT_ARROW_UP: String = " ▲"`
- L90 `SORT_ARROW_DOWN: String = " ▼"`
- L91 `SORT_TEXT_ACTIVE: Color = DebugMenuPopup.TITLE_COLOR`
- L92 `SORT_TEXT_IDLE: Color = DebugMenuPopup.SECTION_COLOR`
- L93 `SORT_BG_ACTIVE: Color = HudOptionsChrome.SECTION_BG`
- L94 `SORT_BG_HOVER: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L95 `SORT_BG_IDLE: Color = Color(0.0, 0.0, 0.0, 0.0)`
- L96 `SORT_BORDER_ACTIVE: Color = HudOptionsChrome.ACCENT`
- L98 `FADE_TIME: float = 0.12`
- L102 `KEY_TITLE_DECK: String = "ui.pile_viewer.title.deck"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L103 `SOURCE_TITLE_DECK: String = "DRAW PILE"`
- L104 `KEY_TITLE_DISCARD: String = "ui.pile_viewer.title.discard"`
- L105 `SOURCE_TITLE_DISCARD: String = "DISCARD PILE"`
- L106 `KEY_TAB_DECK: String = "ui.pile_viewer.tab.deck"`
- L107 `SOURCE_TAB_DECK: String = "Deck (%d)"`
- L108 `KEY_TAB_DISCARD: String = "ui.pile_viewer.tab.discard"`
- L109 `SOURCE_TAB_DISCARD: String = "Discard (%d)"`
- L110 `KEY_HINT_DECK: String = "ui.pile_viewer.hint.deck"`
- L111 `SOURCE_HINT_DECK: String`
- L112 `KEY_HINT_DISCARD: String = "ui.pile_viewer.hint.discard"`
- L113 `SOURCE_HINT_DISCARD: String = "Cards played or discarded this cycle."`
- L114 `KEY_EMPTY_DECK: String = "ui.pile_viewer.empty.deck"`
- L115 `SOURCE_EMPTY_DECK: String = "The draw pile is empty."`
- L116 `KEY_EMPTY_DISCARD: String = "ui.pile_viewer.empty.discard"`
- L117 `SOURCE_EMPTY_DISCARD: String = "The discard pile is empty."`
- L118 `KEY_SUMMARY: String = "ui.pile_viewer.summary"`
- L119 `SOURCE_SUMMARY: String = "%d cards   •   %d Odd / %d Even"`
- L120 `KEY_CLOSE: String = "ui.pile_viewer.close"`
- L121 `SOURCE_CLOSE: String = "Close"`
- L122 `KEY_SORT_VALUE: String = "ui.pile_viewer.sort.value"`
- L123 `SOURCE_SORT_VALUE: String = "Value"`
- L124 `KEY_SORT_PARITY: String = "ui.pile_viewer.sort.parity"`
- L125 `SOURCE_SORT_PARITY: String = "Odd / Even"`
- L126 `KEY_SORT_MERGE: String = "ui.pile_viewer.sort.merge"`
- L127 `SOURCE_SORT_MERGE: String = "Merge"`
- L128 `KEY_SORT_RECENT: String = "ui.pile_viewer.sort.recent"`
- L129 `SOURCE_SORT_RECENT: String = "Recent"`

State:
- L135 `title_label: Label` — The window's own controls, exposed so tooling can click a real close button, switch a real tab and read the list back without reaching into private state.
- L136 `hint_label: Label`
- L137 `summary_label: Label`
- L138 `close_button: Button`
- L139 `tabs: TabContainer`
- L140 `deck_grid: GridContainer`
- L141 `discard_grid: GridContainer`
- L142 `deck_empty: Label`
- L143 `discard_empty: Label`
- L146 `deck_scroll: ScrollContainer` — The scroll view a page's grid hangs in. Exposed with the grid: a list's own margins are read from it, and a test needs them without walking up the tree it does…
- L147 `discard_scroll: ScrollContainer`
- L151 `_backdrop: ColorRect`
- L152 `_panel: PanelContainer`
- L153 `_deck_source: Array[Card] = []`
- L154 `_discard_source: Array[Card] = []`
- L155 `_deck_cards: Array[Card] = []`
- L156 `_discard_cards: Array[Card] = []`
- L157 `_sort_keys: Dictionary = {`
- L161 `_sort_directions: Dictionary = {`
- L165 `_sort_rows: Dictionary = {}`
- L166 `_tile_tweens: Dictionary = {}`

Public API:
- L209-214 `open_with(deck: Array[Card], discard: Array[Card]) -> void` — Shows the viewer with the two piles. The cards are copied into the lists it renders, so a later state change only reaches the viewer through a fresh `refresh()`…
- L221-230 `refresh(deck: Array[Card], discard: Array[Card], tab: String = "") -> void` — Redraws both lists and their counters without changing which page is showing.
- L237-246 `sort_buttons_for(tab: String) -> Array[Button]` — The sort buttons of one page, in the order they are drawn, so tooling can click a real one with real pointer input rather than calling the handler.
- L252-254 `sort_key_of(tab: String) -> PileSummary.SortKey` — The key one page is read with.
- L262-268 `sort_button(tab: String, key: PileSummary.SortKey) -> Button` — One page's button for a given sort, so a test can press the real one instead of calling `_on_sort_pressed`.
- L275-277 `sort_is_ascending(tab: String) -> bool` — True while one page reads its key from its low end (lowest value, odd first, unmerged first, or the oldest discard).
- L284-294 `show_tab(tab: String) -> bool` — Selects a pile by its id. Tooling seam: the binding and a test both land here.
- L299-302 `current_tab_key() -> String` — The id of the pile on screen, so the binding can tell a second click on the same stat from a click on the other one.
- L306-307 `is_open() -> bool` — True while the viewer is on screen.
- L311-315 `close_popup() -> void` — Hides the viewer and tells its owner, so the button that opened it can catch up.

Private:
- L173-179 `_init`
- L182-188 `_ready`
- L191-200 `_input`
- L320-348 `_build_layout`
- L351-367 `_build_header`
- L370-373 `_build_hint`
- L376-386 `_build_tabs`
- L389-444 `_build_page`
- L447-457 `_build_sort_bar`
- L461-463 `_build_summary`
- L466-475 `_render_piles`
- L478-486 `_fill_grid`
- L489-499 `_make_card_tile`
- L503-509 `_sort_keys_for`
- L512-520 `_make_sort_button`
- L523-531 `_sort_id`
- L534-542 `_sort_label`
- L545-562 `_sync_sort_buttons`
- L565-579 `_style_sort_button`
- L582-594 `_sort_box`
- L597-602 `_sort_focus_box`
- L605-608 `_cards_of`
- L611-621 `_fade_tile`
- L624-630 `_release_tile_tween`
- L633-639 `_sync_tab_titles`
- L642-652 `_sync_empty_states`
- L655-672 `_apply_copy`
- L675-678 `_animate_in`
- L681-690 `_fit_to_viewport`
- L693-694 `_copy`
- L697-704 `_to_int`
- L707-711 `_tab_title`
- L714-719 `_make_label`
- L722-732 `_panel_box`
- L737-740 `_on_backdrop_gui_input`
- L743-744 `_on_tab_changed`
- L747-748 `_on_tile_mouse_entered`
- L751-752 `_on_tile_mouse_exited`
- L755-762 `_on_sort_pressed`

Uses: AccessibilityProfile, Card, CardAnimator, CardFace, DebugMenuPopup, HudOptionsChrome, PileSummary, TranslationLoader
Used by: GDTest/InventoryModalPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, Scenes/BattleScene/PileViewerBinding.gd, Tools/SnapshotRunner.gd
Loads: —

