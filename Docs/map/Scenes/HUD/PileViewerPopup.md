<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PileViewerPopup.gd` — `class_name PileViewerPopup` extends `Control`

`606` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Deck / Discard pile viewer, opened from the two top-bar stat widgets. The furniture is `Scenes/HUD/PileViewerPopup.tscn` on `HudPanelTheme.tres`; this scrip…

Sections: Signals · Constants · Public Variables · Private Variables · Onready Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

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
- L43 `CORNER_RADIUS: int = 0` — Square corners (0 px): the viewer and the debug palette are one flat surface.
- L45 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L49 `GRID_HOVER_PADDING: int = 14` — Slack kept between the grid and the scroll container's edge, so the top, bottom and side tiles are not clipped while they are lifted.
- L53 `TILE_HOVER_SCALE: float = CardAnimator.HOVER_SCALE` — A tile answers a hover exactly like a card in hand: it scales about its own centre and draws over its neighbours, then settles back when the pointer leaves.
- L54 `TILE_HOVER_TIME: float = CardAnimator.HOVER_TWEEN_TIME`
- L55 `TILE_HOVER_Z_INDEX: int = CardAnimator.HOVER_Z_INDEX`
- L59 `SORT_FONT_SIZE: int = 11` — The sort bar above each list: one small button per key, the chosen one carrying the accent fill and an arrow saying which end the list reads from.
- L60 `SORT_MIN_HEIGHT: float = 22.0`
- L61 `SORT_PADDING_H: float = 8.0`
- L62 `SORT_ARROW_UP: String = " ▲"`
- L63 `SORT_ARROW_DOWN: String = " ▼"`
- L64 `SORT_TEXT_ACTIVE: Color = UiPalette.TITLE_COLOR`
- L65 `SORT_TEXT_IDLE: Color = UiPalette.SECTION_COLOR`
- L66 `SORT_BG_ACTIVE: Color = UiPalette.SECTION_BG`
- L67 `SORT_BG_HOVER: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L68 `SORT_BG_IDLE: Color = Color(0.0, 0.0, 0.0, 0.0)`
- L69 `SORT_BORDER_ACTIVE: Color = UiPalette.KEYCAP_BORDER`
- L71 `FADE_TIME: float = 0.12`
- L75 `KEY_TITLE_DECK: String = "ui.pile_viewer.title.deck"` — Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until a translator fills the catalog in.
- L76 `SOURCE_TITLE_DECK: String = "DRAW PILE"`
- L77 `KEY_TITLE_DISCARD: String = "ui.pile_viewer.title.discard"`
- L78 `SOURCE_TITLE_DISCARD: String = "DISCARD PILE"`
- L79 `KEY_TAB_DECK: String = "ui.pile_viewer.tab.deck"`
- L80 `SOURCE_TAB_DECK: String = "Deck (%d)"`
- L81 `KEY_TAB_DISCARD: String = "ui.pile_viewer.tab.discard"`
- L82 `SOURCE_TAB_DISCARD: String = "Discard (%d)"`
- L83 `KEY_HINT_DECK: String = "ui.pile_viewer.hint.deck"`
- L84 `SOURCE_HINT_DECK: String`
- L85 `KEY_HINT_DISCARD: String = "ui.pile_viewer.hint.discard"`
- L86 `SOURCE_HINT_DISCARD: String = "Cards played or discarded this cycle."`
- L87 `KEY_EMPTY_DECK: String = "ui.pile_viewer.empty.deck"`
- L88 `SOURCE_EMPTY_DECK: String = "The draw pile is empty."`
- L89 `KEY_EMPTY_DISCARD: String = "ui.pile_viewer.empty.discard"`
- L90 `SOURCE_EMPTY_DISCARD: String = "The discard pile is empty."`
- L91 `KEY_SUMMARY: String = "ui.pile_viewer.summary"`
- L92 `SOURCE_SUMMARY: String = "%d cards   •   %d Odd / %d Even"`
- L93 `KEY_CLOSE: String = "ui.pile_viewer.close"`
- L94 `SOURCE_CLOSE: String = "Close"`
- L95 `KEY_SORT_VALUE: String = "ui.pile_viewer.sort.value"`
- L96 `SOURCE_SORT_VALUE: String = "Value"`
- L97 `KEY_SORT_PARITY: String = "ui.pile_viewer.sort.parity"`
- L98 `SOURCE_SORT_PARITY: String = "Odd / Even"`
- L99 `KEY_SORT_MERGE: String = "ui.pile_viewer.sort.merge"`
- L100 `SOURCE_SORT_MERGE: String = "Merge"`
- L101 `KEY_SORT_RECENT: String = "ui.pile_viewer.sort.recent"`
- L102 `SOURCE_SORT_RECENT: String = "Recent"`

Onready:
- L141 `_backdrop: ColorRect`
- L142 `_panel: PanelContainer`

State:
- L108 `title_label: Label` — The window's own controls, exposed so tooling can click a real close button, switch a real tab and read the list back without reaching into private state.
- L109 `hint_label: Label`
- L110 `summary_label: Label`
- L111 `close_button: Button`
- L112 `tabs: TabContainer`
- L113 `deck_grid: GridContainer`
- L114 `discard_grid: GridContainer`
- L115 `deck_empty: Label`
- L116 `discard_empty: Label`
- L119 `deck_scroll: ScrollContainer` — The scroll view a page's grid hangs in. Exposed with the grid: a list's own margins are read from it, and a test needs them without walking up the tree it does…
- L120 `discard_scroll: ScrollContainer`
- L124 `_deck_source: Array[Card] = []`
- L125 `_discard_source: Array[Card] = []`
- L126 `_deck_cards: Array[Card] = []`
- L127 `_discard_cards: Array[Card] = []`
- L128 `_sort_keys: Dictionary = {`
- L132 `_sort_directions: Dictionary = {`
- L136 `_sort_rows: Dictionary = {}`
- L137 `_tile_tweens: Dictionary = {}`

Public API:
- L175-180 `open_with(deck: Array[Card], discard: Array[Card]) -> void` — Shows the viewer with the two piles. The cards are copied into the lists it renders, so a later state change only reaches the viewer through a fresh `refresh()`…
- L187-196 `refresh(deck: Array[Card], discard: Array[Card], tab: String = "") -> void` — Redraws both lists and their counters without changing which page is showing.
- L203-212 `sort_buttons_for(tab: String) -> Array[Button]` — The sort buttons of one page, in the order they are drawn, so tooling can click a real one with real pointer input rather than calling the handler.
- L218-220 `sort_key_of(tab: String) -> PileSummary.SortKey` — The key one page is read with.
- L228-234 `sort_button(tab: String, key: PileSummary.SortKey) -> Button` — One page's button for a given sort, so a test can press the real one instead of calling `_on_sort_pressed`.
- L241-243 `sort_is_ascending(tab: String) -> bool` — True while one page reads its key from its low end (lowest value, odd first, unmerged first, or the oldest discard).
- L250-260 `show_tab(tab: String) -> bool` — Selects a pile by its id. Tooling seam: the binding and a test both land here.
- L265-268 `current_tab_key() -> String` — The id of the pile on screen, so the binding can tell a second click on the same stat from a click on the other one.
- L272-273 `is_open() -> bool` — True while the viewer is on screen.
- L277-281 `close_popup() -> void` — Hides the viewer and tells its owner, so the button that opened it can catch up.

Private:
- L147-154 `_ready`
- L157-166 `_input`
- L286-289 `_wire_layout`
- L292-305 `_bind_scene_nodes`
- L308-310 `_build_sort_rows`
- L313-319 `_build_sort_row`
- L322-325 `_connect_layout`
- L328-337 `_render_piles`
- L340-348 `_fill_grid`
- L351-361 `_make_card_tile`
- L365-371 `_sort_keys_for`
- L374-382 `_make_sort_button`
- L385-393 `_sort_id`
- L396-404 `_sort_label`
- L407-424 `_sync_sort_buttons`
- L427-441 `_style_sort_button`
- L444-456 `_sort_box`
- L459-464 `_sort_focus_box`
- L467-470 `_cards_of`
- L473-483 `_fade_tile`
- L486-492 `_release_tile_tween`
- L495-501 `_sync_tab_titles`
- L504-514 `_sync_empty_states`
- L517-534 `_apply_copy`
- L537-540 `_animate_in`
- L543-552 `_fit_to_viewport`
- L555-556 `_copy`
- L559-566 `_to_int`
- L569-573 `_tab_title`
- L578-581 `_on_backdrop_gui_input`
- L584-585 `_on_tab_changed`
- L588-589 `_on_tile_mouse_entered`
- L592-593 `_on_tile_mouse_exited`
- L596-603 `_on_sort_pressed`

Uses: AccessibilityProfile, Card, CardAnimator, CardFace, PileSummary, TranslationLoader, UiPalette
Used by: GDTest/InventoryModalPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/PileViewerStyleTest.gd, Scenes/BattleScene/PileViewerBinding.gd, Tools/SnapshotRunner.gd
Loads: —

