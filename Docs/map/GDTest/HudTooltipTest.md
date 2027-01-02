<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudTooltipTest.gd` — `class_name HudTooltipTest` extends `GdUnitTestSuite`

`868` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the top-bar hover tooltips (HudTooltip) and the slab they are drawn on (the project theme in UiTheme.tres, which also carries the interface's font chain).…

Sections: Keyword stack placement

Constants:
- L15 `SCENE_PATH: String`
- L16 `POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"`
- L17 `SCRIPT_PATH: String = "res://Scenes/HUD/HudTooltip.gd"`
- L18 `THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"`
- L22 `GENERAL_DIR: String = "user://_hud_tooltip_general"` — The General page's two records, pointed at a folder this suite never creates: the loader reads a missing file as the shipped defaults, so the pace or language s…
- L24 `THEME_SETTING: String = "gui/theme/custom"` — Project setting that puts the theme in charge of the engine's tooltip popup.
- L26 `TOOLTIP_DELAY_SETTING: String = "gui/timers/tooltip_delay_sec"` — Project setting for how long a hover has to last before the tooltip appears.
- L28 `THEME_TYPE: String = "TooltipPanel"` — Theme type and item the engine's tooltip popup asks for its background.
- L29 `THEME_ITEM: String = "panel"`
- L32 `TOOLTIP_LINE_MAX_CHARS: int = 48` — Most characters one line of a hover tooltip may hold: a 48-char line is about as wide as the slab draws at the body font size before `HudTooltip` wraps it.
- L34 `TOOLTIP_BODY_MAX_CHARS: int = 120` — Most characters a whole tooltip body may hold, so a hover cannot become a paragraph.
- L38 `WIDE_LINE: String` — One body the interface font draws past `HudTooltip.MAX_LINE_WIDTH`, and one it draws well under it while running past the 48-character budget. A character count…
- L39 `NARROW_LINE: String`
- L42 `SLAB_CHROME_LIMIT: float = 24.0` — The slab's own chrome - a 10 px content margin and a 2 px border on each side - so a wrapped slab is checked against the width it wraps at.
- L46 `BUDGET_ROOTS: Array[String] = [` — The microcopy surfaces the budget governs. A definition card (a status badge, the skill callout, the glossary stack) and the F1 tester palette are prose surface…
- L55 `TOOLTIP_WIDGETS: Array[String] = [` — Top-bar widgets that must show a hover tooltip, in bar order. The turn's two leaves left the bar for the hand's corner (`Scenes/HUD/EndTurnButton.gd`, `Scenes/H…
- L66 `ICON_BUTTONS: Array[String] = [` — The bar's icon-only action buttons, in bar order. The inventory is built by `Scenes/BattleScene/InventoryBinding.gd` rather than the scene, and it wears the sam…
- L728 `STACK_CALLOUT: Rect2`
- L729 `STACK_CARDS: Array = [`

Public API:
- L71-72 `before_test() -> void`
- L75-76 `after_test() -> void`
- L81-99 `test_only_hidden_state_tooltips_survive_minimal_mode() -> void` — Minimal mode keeps only the tooltips that carry hidden state a player cannot read off the screen; a status definition and a recipe survive, a plain HUD label do…
- L146-166 `test_the_callout_builds_one_slot_per_line_of_text() -> void`
- L172-185 `test_the_callout_body_wraps_its_text_instead_of_scrolling() -> void` — The two rich-text slots have to stay plain wrappers: no scrollbar, a height that follows the text, and the line spacing that keeps an inline keyword icon off th…
- L190-215 `test_an_empty_subtitle_or_footer_collapses_its_slot() -> void` — Empty optional lines collapse instead of leaving a gap or an orphaned rule, which is what makes the same panel serve a skill with and without a footer.
- L218-225 `test_two_lines_become_a_title_and_a_description() -> void`
- L228-232 `test_one_line_is_a_description_only() -> void`
- L237-267 `test_slab_reuses_the_debug_menu_background() -> void` — The requested background: the debug menu's chrome, not Godot's built-in tooltip look. Because the overlay paints its own slab, this is what the player actually…
- L272-281 `test_slab_never_grows_past_its_own_border() -> void` — The leak itself: an expand margin grows the background past the slab's own border, so the slab must never carry one.
- L287-297 `test_project_theme_reaches_the_tooltip_panel() -> void` — Wiring: the overlay reads the slab as the *project* theme (a theme on the scene reaches only Controls below it, and the overlay hangs off a CanvasLayer), so the…
- L302-316 `test_the_overlay_paints_the_project_tooltip_panel() -> void` — The overlay's slab is the project theme's panel, so the chrome these tests measure is also the chrome a hover paints on the board.
- L321-338 `test_the_slab_edges_snap_to_physical_pixels() -> void` — PIXEL: every slab edge must land on a whole physical pixel at any viewport stretch scale, so the 2 px outline rasterizes at one thickness on all four sides acro…
- L345-351 `test_the_engine_tooltip_popup_is_parked() -> void` — The engine's own tooltip popup must never be built: it would paint a second, soft slab over the one the board draws. Its timer is parked beyond any session rath…
- L356-360 `test_the_widget_opts_out_of_the_engine_tooltip_popup() -> void` — The opt-out: an empty `_get_tooltip()` is what stops Godot building its own tooltip popup - the embedded Window whose label is the soft one in the report.
- L364-370 `test_tooltip_never_eats_the_hover() -> void` — The tooltip is opened *by* a hover, so neither it nor its children may take that hover.
- L373-393 `test_top_bar_widgets_carry_the_hover_tooltip() -> void`
- L426-444 `test_a_wide_line_wraps_instead_of_widening_the_slab() -> void` — A short description hugs its text; a wide one - a translation, or a definition the copy cannot shorten - wraps inside the slab instead of stretching it into a b…
- L451-488 `test_a_wrapped_body_fits_the_slab_and_stays_on_screen() -> void` — A wrapped body has to make the slab *taller*, not just narrower: an autowrapping Label reports a one-line minimum height, so a slab sized from it would draw the…
- L543-583 `test_every_microcopy_tooltip_fits_the_written_budget() -> void` — Every tooltip the player meets on the top bar, the options window and the display dialog has to fit the written budget: a scannable line, and a body short enoug…
- L588-607 `test_action_buttons_are_labelless_icons() -> void` — The word moved out of the buttons: they are icon-only squares now that the tooltip names them.
- L612-632 `test_action_buttons_light_up_on_hover() -> void` — Flat icon buttons need another cue that they are clickable: hovering brightens the icon (self_modulate above white) and leaving restores it, like the ultimate o…
- L637-671 `test_the_keyword_stack_builds_one_card_per_entry() -> void` — A chained card draws its own title and body, so the stack reads as a footnote to the callout rather than a second copy of it.
- L678-703 `test_the_keyword_stack_never_takes_the_pointer_it_was_opened_by() -> void` — The stack is opened *by* a hover, so its own surface and the empty space between its cards may never take that hover away from the widget it is describing. Only…
- L708-716 `test_the_callout_takes_the_pointer_only_while_it_is_interactive() -> void` — The card body is the only surface that carries links, so it is the only one that ever asks for the pointer - and the callout hides that ask again the moment it…
- L720-724 `test_the_keyword_stack_closes_when_there_is_nothing_to_say() -> void` — Nothing to explain closes the stack instead of leaving an empty slab on the board.
- L743-753 `test_the_stack_docks_away_from_the_callout() -> void` — The stack belongs on the far side of the callout from the anchor, so a hover never covers the sentence it is explaining.
- L759-772 `test_the_callout_reports_the_rect_it_settles_on() -> void` — The callout slides its last 7 px into place *after* it reports its geometry, and the stack docks on that same opening frame. A rect read live would be the pre-s…
- L778-793 `test_the_stack_keeps_its_gap_from_a_settled_callout() -> void` — The gap the stack keeps from a real callout, measured against the rect the callout settles on. Both slabs carry a border, so a hairline between them reads as on…
- L798-803 `test_the_stack_flips_when_the_window_edge_is_closer_than_a_card() -> void` — A callout against the right edge has no room on its far side, so the stack flips back to the near side rather than running off the window.
- L808-819 `test_the_stack_stays_inside_the_window() -> void` — Wherever the callout sits, the stack stays inside the window with its own margin - the same flip-to-fit rule the callout uses, because the two are read together…
- L824-833 `test_showing_again_replaces_the_old_cards() -> void` — A second hover rebuilds the column instead of appending to the last one, so a skill that names one term cannot leave the previous skill's cards behind.
- L838-857 `test_the_stack_follows_the_high_contrast_palette() -> void` — High-contrast text lifts the card's slate and its ink, so the glossary stays as readable as the rest of the interface for a player who asked for it.

Private:
- L102-105 `_make_content`
- L108-120 `_instantiate_battle_scene`
- L123-129 `_labels`
- L132-137 `_tooltip_slab`
- L140-143 `_make_callout`
- L396-405 `_collect_payloads`
- L408-420 `_budget_violations`
- L491-506 `_sweep_controller_states`
- L510-526 `_inventory_payloads`
- L529-533 `_payload_text`
- L735-738 `_make_stack`
- L860-865 `_card_box`

Uses: AccessibilityProfile, AccessibilitySettings, AudioSettings, BattleScene, BattleSpeedProfile, ControllerSettings, ControllerTabView, DebugMenuPopup, DisplayRevertDialog, GraphicsSettings, HotkeySettings, HudTooltip, HudTooltipOverlay, InventoryBinding, InventoryItemVisuals, InventoryPopup, KeywordTooltipStack, SettingsPopup, SkillTooltipPopup, SteamInputDetector, TooltipProfile, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Scenes/HUD/SettingsPopup.tscn, res://Scenes/HUD/HudTooltip.gd, res://Scenes/HUD/UiTheme.tres

