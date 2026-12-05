<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudTooltipTest.gd` — `class_name HudTooltipTest` extends `GdUnitTestSuite`

`628` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the top-bar hover tooltips (HudTooltip) and the slab they are drawn on (the project theme in UiTheme.tres, which also carries the interface's font chain).…

Sections: Keyword stack placement

Constants:
- L15 `SCENE_PATH: String`
- L16 `SCRIPT_PATH: String = "res://Scenes/HUD/HudTooltip.gd"`
- L17 `THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"`
- L21 `GENERAL_DIR: String = "user://_hud_tooltip_general"` — The General page's two records, pointed at a folder this suite never creates: the loader reads a missing file as the shipped defaults, so the pace or language s…
- L23 `THEME_SETTING: String = "gui/theme/custom"` — Project setting that puts the theme in charge of the engine's tooltip popup.
- L25 `TOOLTIP_DELAY_SETTING: String = "gui/timers/tooltip_delay_sec"` — Project setting for how long a hover has to last before the tooltip appears.
- L27 `THEME_TYPE: String = "TooltipPanel"` — Theme type and item the engine's tooltip popup asks for its background.
- L28 `THEME_ITEM: String = "panel"`
- L30 `TOOLTIP_WIDGETS: Array[String] = [` — Top-bar widgets that must show a hover tooltip, in bar order.
- L43 `ICON_BUTTONS: Array[String] = [` — The bar's icon-only action buttons, in bar order. The inventory is built by `Scenes/BattleScene/InventoryBinding.gd` rather than the scene, and it wears the sam…
- L488 `STACK_CALLOUT: Rect2`
- L489 `STACK_CARDS: Array = [`

Public API:
- L103-126 `test_the_callout_builds_one_slot_per_line_of_text() -> void`
- L132-146 `test_the_callout_body_wraps_its_text_instead_of_scrolling() -> void` — The two rich-text slots have to stay plain wrappers: no scrollbar, a height that follows the text, and the line spacing that keeps an inline keyword icon off th…
- L151-176 `test_an_empty_subtitle_or_footer_collapses_its_slot() -> void` — Empty optional lines collapse instead of leaving a gap or an orphaned rule, which is what makes the same panel serve a skill with and without a footer.
- L179-186 `test_two_lines_become_a_title_and_a_description() -> void`
- L189-193 `test_one_line_is_a_description_only() -> void`
- L198-235 `test_slab_reuses_the_debug_menu_background() -> void` — The requested background: the debug menu's chrome, not Godot's built-in tooltip look. Because the overlay paints its own slab, this is what the player actually…
- L240-249 `test_slab_never_grows_past_its_own_border() -> void` — The leak itself: an expand margin grows the background past the slab's own border, so the slab must never carry one.
- L255-265 `test_project_theme_reaches_the_tooltip_panel() -> void` — Wiring: the overlay reads the slab as the *project* theme (a theme on the scene reaches only Controls below it, and the overlay hangs off a CanvasLayer), so the…
- L270-283 `test_the_overlay_paints_the_project_tooltip_panel() -> void` — The overlay's slab is the project theme's panel, so the chrome these tests measure is also the chrome a hover paints on the board.
- L290-296 `test_the_engine_tooltip_popup_is_parked() -> void` — The engine's own tooltip popup must never be built: it would paint a second, soft slab over the one the board draws. Its timer is parked beyond any session rath…
- L301-305 `test_the_widget_opts_out_of_the_engine_tooltip_popup() -> void` — The opt-out: an empty `_get_tooltip()` is what stops Godot building its own tooltip popup - the embedded Window whose label is the soft one in the report.
- L309-315 `test_tooltip_never_eats_the_hover() -> void` — The tooltip is opened *by* a hover, so neither it nor its children may take that hover.
- L318-340 `test_top_bar_widgets_carry_the_hover_tooltip() -> void`
- L345-367 `test_action_buttons_are_labelless_icons() -> void` — The word moved out of the buttons: they are icon-only squares now that the tooltip names them.
- L372-392 `test_action_buttons_light_up_on_hover() -> void` — Flat icon buttons need another cue that they are clickable: hovering brightens the icon (self_modulate above white) and leaving restores it, like the ultimate o…
- L397-431 `test_the_keyword_stack_builds_one_card_per_entry() -> void` — A chained card draws its own title and body, so the stack reads as a footnote to the callout rather than a second copy of it.
- L438-463 `test_the_keyword_stack_never_takes_the_pointer_it_was_opened_by() -> void` — The stack is opened *by* a hover, so its own surface and the empty space between its cards may never take that hover away from the widget it is describing. Only…
- L468-476 `test_the_callout_takes_the_pointer_only_while_it_is_interactive() -> void` — The card body is the only surface that carries links, so it is the only one that ever asks for the pointer - and the callout hides that ask again the moment it…
- L480-484 `test_the_keyword_stack_closes_when_there_is_nothing_to_say() -> void` — Nothing to explain closes the stack instead of leaving an empty slab on the board.
- L503-513 `test_the_stack_docks_away_from_the_callout() -> void` — The stack belongs on the far side of the callout from the anchor, so a hover never covers the sentence it is explaining.
- L519-532 `test_the_callout_reports_the_rect_it_settles_on() -> void` — The callout slides its last 7 px into place *after* it reports its geometry, and the stack docks on that same opening frame. A rect read live would be the pre-s…
- L538-553 `test_the_stack_keeps_its_gap_from_a_settled_callout() -> void` — The gap the stack keeps from a real callout, measured against the rect the callout settles on. Both slabs carry a border, so a hairline between them reads as on…
- L558-563 `test_the_stack_flips_when_the_window_edge_is_closer_than_a_card() -> void` — A callout against the right edge has no room on its far side, so the stack flips back to the near side rather than running off the window.
- L568-579 `test_the_stack_stays_inside_the_window() -> void` — Wherever the callout sits, the stack stays inside the window with its own margin - the same flip-to-fit rule the callout uses, because the two are read together…
- L584-593 `test_showing_again_replaces_the_old_cards() -> void` — A second hover rebuilds the column instead of appending to the last one, so a skill that names one term cannot leave the previous skill's cards behind.
- L598-617 `test_the_stack_follows_the_high_contrast_palette() -> void` — High-contrast text lifts the card's slate and its ink, so the glossary stays as readable as the rest of the interface for a player who asked for it.

Private:
- L50-53 `_make_content`
- L59-71 `_instantiate_battle_scene`
- L74-80 `_labels`
- L84-89 `_tooltip_slab`
- L97-100 `_make_callout`
- L495-498 `_make_stack`
- L620-625 `_card_box`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, DebugMenuPopup, HudTooltip, HudTooltipOverlay, InventoryBinding, KeywordTooltipStack, SkillTooltipPopup
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Scenes/HUD/HudTooltip.gd, res://Scenes/HUD/UiTheme.tres

