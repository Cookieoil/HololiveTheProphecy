<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/FoldSection.gd` — `class_name FoldSection` extends `VBoxContainer`

`142` lines · [back to the map](../../../CODEBASE_MAP.md)

> A headed section a player can fold away: the band is the click and the body is what it hides. The bag window needs three panels of unequal urgency - what the it…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L18 `toggled(open: bool)` — The player folded or unfolded the section. `open` is the state it is in now.

Constants:
- L22 `TITLE_FONT_SIZE: int = 13`
- L23 `TITLE_COLOR: Color = HudOptionsChrome.SECTION_TEXT`
- L24 `ACCENT: Color = HudOptionsChrome.ACCENT`
- L25 `BAND_BG: Color = HudOptionsChrome.SECTION_BG`
- L26 `BORDER_WIDTH: int = 2`
- L27 `BAND_PAD_H: float = 6.0`
- L28 `BAND_PAD_V: float = 3.0`
- L30 `ROW_SEPARATION: int = 6` — The gap between the band and the body under it.
- L31 `GLYPH_FOLDED: String = "▸ "`
- L32 `GLYPH_OPEN: String = "▾ "`

State:
- L37 `header: Button` — The band the player clicks. A button, so a test can press the real one.
- L39 `body: VBoxContainer` — What the section holds. A caller fills this once, after `setup`.
- L43 `_title: String = ""`
- L44 `_open: bool = false`

Public API:
- L74-77 `setup(title: String, open: bool) -> void` — Names the section and sets whether it starts folded away.
- L82-84 `set_title(title: String) -> void` — Retitles the section, keeping its fold state. Used for the stash count, which changes as the bag does.
- L88-89 `title_text() -> String` — The title as written, without the chevron the band wears.
- L93-94 `is_open() -> bool` — True while the body is showing.
- L98-105 `set_open(open: bool) -> void` — Shows or hides the body.
- L109-110 `toggle() -> void` — Folds an open section away and opens a folded one.

Private:
- L48-69 `_init`
- L114-115 `_render`
- L118-135 `_band_box`
- L139-140 `_on_header_pressed`

Uses: HudOptionsChrome
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

