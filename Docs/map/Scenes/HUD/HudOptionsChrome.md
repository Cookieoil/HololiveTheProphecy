<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudOptionsChrome.gd` — `class_name HudOptionsChrome` extends `RefCounted`

`208` lines · [back to the map](../../../CODEBASE_MAP.md)

> The chrome the options surfaces share: the heading band above a group of rows, the tab strip above a page, and the handle on a slider. Self-contained on purpose…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L20 `ACCENT: Color = Color(0.34, 0.62, 0.80, 0.9)`
- L21 `ACCENT_BRIGHT: Color = Color(0.62, 0.88, 1.0)`
- L22 `CLEAR: Color = Color(0.0, 0.0, 0.0, 0.0)`
- L26 `SECTION_FONT_SIZE: int = 13` — The heading band. Its fill is a step above the panel and its underline is the accent, so a heading is a different kind of thing from the rows under it rather th…
- L27 `SECTION_TEXT: Color = Color(0.74, 0.86, 0.97)`
- L28 `SECTION_BG: Color = Color(0.13, 0.19, 0.26, 1.0)`
- L29 `SECTION_ACCENT_WIDTH: int = 2`
- L34 `SECTION_GAP: int = 4` — Vertical space above a heading that does not open the page. A VBoxContainer has one separation for every child, so the wider gap between groups is its own node…
- L36 `PAGE_SEPARATION: int = 4` — The gap between the bands, rows and switches on one options page.
- L37 `SECTION_PAD_H: float = 6.0`
- L38 `SECTION_PAD_V: float = 2.0`
- L42 `TAB_STATES: Array[String]` — The tab strip. Every state shares one geometry, because a strip that changes shape as the player clicks through it makes the line under it look like it moved.
- L43 `TAB_PADDING: float = 10.0`
- L44 `TAB_PAD_V: float = 3.0`
- L45 `TAB_ACCENT_WIDTH: int = 2`
- L46 `TAB_BG: Color = Color(0.03, 0.035, 0.05, 1.0)`
- L47 `TAB_HOVER_BG: Color = Color(0.07, 0.09, 0.13, 1.0)`
- L48 `TAB_DISABLED_BG: Color = Color(0.05, 0.055, 0.07, 1.0)`
- L51 `PAGE_BG: Color = Color(0.086, 0.09, 0.102, 1.0)` — The surface behind the pages: the selected tab wears this fill too, so it joins the page it opened instead of floating above it.
- L52 `TAB_SEPARATOR: Color = Color(0.22, 0.27, 0.34, 1.0)`
- L53 `TAB_SEPARATOR_WIDTH: int = 1`
- L56 `TAB_GAP: float = 8.0` — The gap between the strip and the page's first heading, and the inset that keeps a row off the surface's own edge.
- L57 `TAB_INSET: float = 8.0`
- L58 `TAB_PAD_BOTTOM: float = 4.0`
- L63 `GRABBER_RADIUS: float = 6.5` — The slider handle. A disc drawn at full alpha: the engine's own grabber art is semi-transparent, so the handle sat on the track like a smudge with the panel sho…
- L64 `GRABBER_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L65 `GRABBER_HIGHLIGHT: Color = Color(1.0, 1.0, 1.0)`
- L66 `GRABBER_DISABLED: Color = Color(0.42, 0.47, 0.54)`
- L67 `GRABBER_RIM: Color = Color(0.05, 0.07, 0.10)`

State:
- L71 `_grabber_textures: Dictionary = {}`

Public API:
- L78-93 `static add_section(page: VBoxContainer, title: String) -> Label` — Opens a group under a heading band on `page`, and returns the band's label so a caller can retitle it later.
- L97-102 `static make_gap() -> Control` — The gap that separates one group from the group above it.
- L106-107 `static node_suffix(title: String) -> String` — A stable node suffix for a heading, so tooling can name the group a row sits in.
- L116-120 `static style_tabs(tabs: TabContainer, tab_padding: float = TAB_PADDING) -> void` — Gives a TabContainer the window's flat chrome: square tab boxes of one fixed size, a single separator line under the strip that is the full width of the contain…
- L125-128 `static style_slider(slider: HSlider) -> void` — Swaps a slider's grabber for a fully opaque disc, and pairs it with a hover and a disabled disc drawn by the same routine so the handle keeps one size as the po…
- L133-153 `static grabber_texture(color: Color) -> ImageTexture` — A filled disc for a slider handle, cached so every slider in the window shares one upload per tone. The edge is anti-aliased and the interior is fully opaque.

Private:
- L157-167 `_section_box`
- L170-180 `_page_box`
- L183-196 `_tab_box`
- L199-206 `_tab_fill`

Uses: —
Used by: GDTest/SettingsChromePlaytestTest.gd, Scenes/HUD/AccessibilityTabView.gd, Scenes/HUD/ControllerTabView.gd, Scenes/HUD/DebugMenuPopup.gd, Scenes/HUD/FoldSection.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/HotkeysTabView.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/PileViewerPopup.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd, Scenes/HUD/SoundTabView.gd
Loads: —

