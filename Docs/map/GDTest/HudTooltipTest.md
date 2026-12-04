<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudTooltipTest.gd` — `class_name HudTooltipTest` extends `GdUnitTestSuite`

`546` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the top-bar hover tooltips (HudTooltip) and the slab they are drawn on (the project theme in UiTheme.tres, which also carries the interface's font chain).…

Sections: Keyword stack placement

Constants:
- L15 `SCENE_PATH: String`
- L16 `SCRIPT_PATH: String = "res://Scenes/HUD/HudTooltip.gd"`
- L17 `THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"`
- L19 `THEME_SETTING: String = "gui/theme/custom"` — Project setting that puts the theme in charge of the engine's tooltip popup.
- L21 `TOOLTIP_DELAY_SETTING: String = "gui/timers/tooltip_delay_sec"` — Project setting for how long a hover has to last before the tooltip appears.
- L23 `THEME_TYPE: String = "TooltipPanel"` — Theme type and item the engine's tooltip popup asks for its background.
- L24 `THEME_ITEM: String = "panel"`
- L26 `TOOLTIP_WIDGETS: Array[String] = [` — Top-bar widgets that must show a hover tooltip, in bar order.
- L446 `STACK_CALLOUT: Rect2`
- L447 `STACK_CARDS: Array = [`

Public API:
- L90-113 `test_the_callout_builds_one_slot_per_line_of_text() -> void`
- L119-133 `test_the_callout_body_wraps_its_text_instead_of_scrolling() -> void` — The two rich-text slots have to stay plain wrappers: no scrollbar, a height that follows the text, and the line spacing that keeps an inline keyword icon off th…
- L138-163 `test_an_empty_subtitle_or_footer_collapses_its_slot() -> void` — Empty optional lines collapse instead of leaving a gap or an orphaned rule, which is what makes the same panel serve a skill with and without a footer.
- L166-173 `test_two_lines_become_a_title_and_a_description() -> void`
- L176-180 `test_one_line_is_a_description_only() -> void`
- L185-222 `test_slab_reuses_the_debug_menu_background() -> void` — The requested background: the debug menu's chrome, not Godot's built-in tooltip look. Because the overlay paints its own slab, this is what the player actually…
- L227-236 `test_slab_never_grows_past_its_own_border() -> void` — The leak itself: an expand margin grows the background past the slab's own border, so the slab must never carry one.
- L242-252 `test_project_theme_reaches_the_tooltip_panel() -> void` — Wiring: the overlay reads the slab as the *project* theme (a theme on the scene reaches only Controls below it, and the overlay hangs off a CanvasLayer), so the…
- L257-270 `test_the_overlay_paints_the_project_tooltip_panel() -> void` — The overlay's slab is the project theme's panel, so the chrome these tests measure is also the chrome a hover paints on the board.
- L277-283 `test_the_engine_tooltip_popup_is_parked() -> void` — The engine's own tooltip popup must never be built: it would paint a second, soft slab over the one the board draws. Its timer is parked beyond any session rath…
- L288-292 `test_the_widget_opts_out_of_the_engine_tooltip_popup() -> void` — The opt-out: an empty `_get_tooltip()` is what stops Godot building its own tooltip popup - the embedded Window whose label is the soft one in the report.
- L296-302 `test_tooltip_never_eats_the_hover() -> void` — The tooltip is opened *by* a hover, so neither it nor its children may take that hover.
- L305-327 `test_top_bar_widgets_carry_the_hover_tooltip() -> void`
- L332-354 `test_action_buttons_are_labelless_icons() -> void` — The word moved out of the buttons: they are icon-only squares now that the tooltip names them.
- L359-379 `test_action_buttons_light_up_on_hover() -> void` — Flat icon buttons need another cue that they are clickable: hovering brightens the icon (self_modulate above white) and leaving restores it, like the ultimate o…
- L384-418 `test_the_keyword_stack_builds_one_card_per_entry() -> void` — A chained card draws its own title and body, so the stack reads as a footnote to the callout rather than a second copy of it.
- L423-434 `test_the_keyword_stack_never_takes_the_pointer() -> void` — The stack is opened *by* a hover, so neither it nor its cards may take that hover away from the widget it is describing.
- L438-442 `test_the_keyword_stack_closes_when_there_is_nothing_to_say() -> void` — Nothing to explain closes the stack instead of leaving an empty slab on the board.
- L461-471 `test_the_stack_docks_away_from_the_callout() -> void` — The stack belongs on the far side of the callout from the anchor, so a hover never covers the sentence it is explaining.
- L476-481 `test_the_stack_flips_when_the_window_edge_is_closer_than_a_card() -> void` — A callout against the right edge has no room on its far side, so the stack flips back to the near side rather than running off the window.
- L486-497 `test_the_stack_stays_inside_the_window() -> void` — Wherever the callout sits, the stack stays inside the window with its own margin - the same flip-to-fit rule the callout uses, because the two are read together…
- L502-511 `test_showing_again_replaces_the_old_cards() -> void` — A second hover rebuilds the column instead of appending to the last one, so a skill that names one term cannot leave the previous skill's cards behind.
- L516-535 `test_the_stack_follows_the_high_contrast_palette() -> void` — High-contrast text lifts the card's slate and its ink, so the glossary stays as readable as the rest of the interface for a player who asked for it.

Private:
- L41-44 `_make_content`
- L50-58 `_instantiate_battle_scene`
- L61-67 `_labels`
- L71-76 `_tooltip_slab`
- L84-87 `_make_callout`
- L453-456 `_make_stack`
- L538-543 `_card_box`

Uses: AccessibilityProfile, BattleSpeedProfile, DebugMenuPopup, HudTooltip, HudTooltipOverlay, KeywordTooltipStack, SkillTooltipPopup
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Scenes/HUD/HudTooltip.gd, res://Scenes/HUD/UiTheme.tres

