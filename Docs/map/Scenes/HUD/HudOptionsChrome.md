<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudOptionsChrome.gd` — `class_name HudOptionsChrome` extends `RefCounted`

`183` lines · [back to the map](../../../CODEBASE_MAP.md)

> The chrome the options surfaces share: the tab strip above a page and the handle on a slider. The heading band that opens a group of rows is the theme's - `HudS…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L20 `ACCENT_BRIGHT: Color = UiPalette.KEYCAP_ACTIVE_BORDER`
- L21 `CLEAR: Color = Color(0.0, 0.0, 0.0, 0.0)`
- L27 `SECTION_GAP: int = 4` — Vertical space above a heading that does not open the page. A VBoxContainer has one separation for every child, so the wider gap between groups is its own node…
- L29 `PAGE_SEPARATION: int = 4` — The gap between the bands, rows and switches on one options page.
- L33 `TAB_STATES: Array[String]` — The tab strip. Every state shares one geometry, because a strip that changes shape as the player clicks through it makes the line under it look like it moved.
- L34 `TAB_PADDING: float = 10.0`
- L35 `TAB_PAD_V: float = 3.0`
- L36 `TAB_ACCENT_WIDTH: int = 2`
- L37 `TAB_BG: Color = Color(0.03, 0.035, 0.05, 1.0)`
- L38 `TAB_HOVER_BG: Color = Color(0.07, 0.09, 0.13, 1.0)`
- L39 `TAB_DISABLED_BG: Color = Color(0.05, 0.055, 0.07, 1.0)`
- L42 `PAGE_BG: Color = Color(0.086, 0.09, 0.102, 1.0)` — The surface behind the pages: the selected tab wears this fill too, so it joins the page it opened instead of floating above it.
- L43 `TAB_SEPARATOR: Color = Color(0.22, 0.27, 0.34, 1.0)`
- L44 `TAB_SEPARATOR_WIDTH: int = 1`
- L47 `TAB_GAP: float = 8.0` — The gap between the strip and the page's first heading, and the inset that keeps a row off the surface's own edge.
- L48 `TAB_INSET: float = 8.0`
- L49 `TAB_PAD_BOTTOM: float = 4.0`
- L54 `GRABBER_RADIUS: float = 6.5` — The slider handle. A disc drawn at full alpha: the engine's own grabber art is semi-transparent, so the handle sat on the track like a smudge with the panel sho…
- L55 `GRABBER_COLOR: Color = UiPalette.READOUT_COLOR`
- L56 `GRABBER_HIGHLIGHT: Color = Color(1.0, 1.0, 1.0)`
- L57 `GRABBER_DISABLED: Color = Color(0.42, 0.47, 0.54)`
- L58 `GRABBER_RIM: Color = Color(0.05, 0.07, 0.10)`

State:
- L62 `_grabber_textures: Dictionary = {}`

Public API:
- L69-83 `static add_section(page: VBoxContainer, title: String) -> Label` — Opens a group under a highlighted heading band on `page`, and returns the band's label so a caller can retitle it later.
- L87-92 `static make_gap() -> Control` — The gap that separates one group from the group above it.
- L96-97 `static node_suffix(title: String) -> String` — A stable node suffix for a heading, so tooling can name the group a row sits in.
- L106-110 `static style_tabs(tabs: TabContainer, tab_padding: float = TAB_PADDING) -> void` — Gives a TabContainer the window's flat chrome: square tab boxes of one fixed size, a single separator line under the strip that is the full width of the contain…
- L115-118 `static style_slider(slider: HSlider) -> void` — Swaps a slider's grabber for a fully opaque disc, and pairs it with a hover and a disabled disc drawn by the same routine so the handle keeps one size as the po…
- L123-143 `static grabber_texture(color: Color) -> ImageTexture` — A filled disc for a slider handle, cached so every slider in the window shares one upload per tone. The edge is anti-aliased and the interior is fully opaque.

Private:
- L147-157 `_page_box`
- L160-171 `_tab_box`
- L174-181 `_tab_fill`

Uses: UiPalette
Used by: GDTest/PileViewerStyleTest.gd, GDTest/SettingsChromePlaytestTest.gd, Scenes/HUD/AccessibilityTabView.gd, Scenes/HUD/ControllerTabView.gd, Scenes/HUD/DebugMenuPopup.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/HotkeysTabView.gd, Scenes/HUD/SettingsRowChrome.gd, Scenes/HUD/SoundTabView.gd
Loads: —

