<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudTabsStyleTest.gd` — `class_name HudTabsStyleTest` extends `GdUnitTestSuite`

`124` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks both tab strips to `HudPanelTheme.tres`: the options window's 10 px `HudOptionsTabs` and the tester palette's compact 5 px `HudCompactTabs`, which chains…

Sections: Helpers · Theme variations · Live strips

Constants:
- L10 `HUD_THEME: Theme`
- L11 `TAB_STATES: Array[String] = [`
- L16 `PAGE_BG: Color = Color(0.086, 0.09, 0.102, 1.0)` — The strip's tones, pinned so a theme edit that retunes the tab chrome reads as a deliberate change to this suite instead of a silent repaint of every tabbed win…
- L17 `PAGE_RULE: Color = Color(0.22, 0.27, 0.34, 1.0)`
- L18 `TAB_IDLE_BG: Color = Color(0.03, 0.035, 0.05, 1.0)`
- L19 `TAB_HOVER_BG: Color = Color(0.07, 0.09, 0.13, 1.0)`
- L20 `TAB_DISABLED_BG: Color = Color(0.05, 0.055, 0.07, 1.0)`

Public API:
- L77-87 `test_the_options_strip_matches_the_tab_tokens() -> void` — The options strip is the flat chrome three windows share: no side margin, a square page slab with its 1 px top rule, and four tab boxes of one 10 px / 3 px geom…
- L92-96 `test_the_compact_strip_chains_off_the_options_strip() -> void` — Five headers have to fit the tester palette's 336 px, so the compact strip keeps the options page slab and tones and only trades 12 px text and 5 px tabs for th…
- L101-122 `test_the_debug_palette_strip_wears_the_compact_variation() -> void`

Private:
- L24-31 `_max_radius`
- L34-42 `_find_tab_container`
- L45-69 `_assert_tab_boxes`

Uses: DebugMenuPopup, UiPalette
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres

