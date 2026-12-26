<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitInspectorPlaytestTest.gd` — `class_name UnitInspectorPlaytestTest` extends `GdUnitTestSuite`

`637` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route into the unit inspector: mount the shipped scene, then click a live unit with real pointer input and read the docked panel back. No…

Constants:
- L15 `SCENE_PATH: String`
- L17 `SEED: int = 424242` — A fixed seed, so the dealt hand and both rows are the same on every run.
- L18 `MAX_WAIT_FRAMES: int = 900`
- L19 `SETTLE_FRAMES: int = 24`
- L21 `TIME_SCALE: float = 8.0` — A headless run has no vsync, so a tween needs game time rather than frames.
- L22 `CONSENT_PATH: String`
- L23 `AUDIO_PATH: String = "user://_inspector_playtest_audio.json"`
- L24 `HOTKEY_PATH: String`
- L25 `CONTROLLER_PATH: String`
- L26 `LANGUAGE_PATH: String`
- L27 `DISPLAY_DIR: String = "user://_inspector_playtest_display"`
- L29 `GLOSSARY_TERM: String = "shield"` — A term the shipped glossary already explains, so the card stack has one to open.

State:
- L31 `_scene: BattleScene`
- L32 `_driver: UiInteractionDriver`

Public API:
- L35-37 `before_test() -> void`
- L40-47 `after_test() -> void`
- L148-168 `test_a_click_on_an_ally_opens_the_whole_kit() -> void` — A click on an ally opens the frame on that ally with every skill of its kit already readable, beside the unit and never over it, sitting under the top bar and o…
- L173-191 `test_the_hand_cursor_stops_at_the_face() -> void` — The hand marks what a click means, so it stops where the face stops: the badge strip, the HP row and the empty column above them keep the arrow, because a click…
- L197-219 `test_the_frame_opens_beside_the_unit_and_never_over_it() -> void` — The frame follows the unit instead of a fixed dock: the squad sits on the right, so its frame opens on the left, the wave sits on the left, so its frame opens o…
- L224-238 `test_a_board_click_switches_the_unit_and_moves_the_gold_ring() -> void` — A click on another unit switches the frame in place and moves the board's gold ring with it, so three identical allies never leave the numbers ambiguous.
- L242-250 `test_switching_units_does_not_fade_the_frame_again() -> void` — Switching units repaints in place: the frame does not fade itself back in on every click.
- L255-269 `test_every_skill_is_readable_at_once() -> void` — An ally's kit reads in one pass: every slot's prose is on screen at once, so the surface never hides two of three skills behind a tab and leaves its bottom half…
- L274-289 `test_the_intended_skill_is_tagged_with_its_resolved_value() -> void` — The enemy's rolled skill is the card the frame marks this turn, and it names its resolved value instead of printing a token the player has to compute.
- L294-306 `test_a_bonus_line_never_repeats_its_own_label() -> void` — A bonus line names its own rule once: the card strips the label the source text already opens with, so a player never reads "Merged" stacked directly over "Merg…
- L312-334 `test_a_linked_term_opens_its_card_beside_the_term() -> void` — A linked term docks its card on the far side of the frame and level with the line it explains: the definition never lands on the face the frame is describing, a…
- L339-350 `test_the_ultimate_row_wears_its_own_badge() -> void` — The third slot wears a badge in the same rhythm as the hand's ODD and EVEN, so the Ultimate is not the one row a player has to pick out by reading.
- L356-376 `test_the_rails_name_themselves() -> void` — A beginner reads which rail is which from the frame itself: both are named, and the two carrying hidden mechanics explain themselves on hover. HP is the one wor…
- L381-404 `test_the_header_is_one_grid() -> void` — The frame is one grid: both captions start on the name's left edge, both rails begin and end on one column each, and the numbers end where the close glyph does.
- L409-421 `test_the_frame_ends_on_its_last_line() -> void` — The frame ends on its last line instead of on a dead strip: the gap under the Ultimate is the frame's own padding, the same one it leaves above the unit's name.
- L425-446 `test_escape_and_a_blank_click_close_it_without_playing_a_card() -> void` — Escape and a click on the dimmed backdrop both close it, and neither spends an action.
- L450-455 `test_a_target_prompt_leaves_the_panel_closed() -> void` — A board waiting for a skill target keeps the click: no panel may cover the units it names.
- L459-472 `test_the_flag_off_route_keeps_the_callout_and_leaves_enemies_inert() -> void` — With the flag off the shipped ally-kit callout is the route, and an enemy click is inert.
- L476-499 `test_the_shield_and_status_readouts_only_exist_when_they_carry_something() -> void` — The shield pill only exists above zero, and a status only draws a chip when there is one: a readout of nothing is the "No statuses" clutter this frame was rebui…
- L504-517 `test_a_dismiss_click_never_presses_end_turn() -> void` — A dismiss click is spent on the frame: it never presses End Turn behind it, and no action is paid for closing a panel.
- L522-536 `test_a_widget_freed_before_the_deferred_open_leaves_nothing_open() -> void` — A widget freed between the click and the deferred open leaves nothing open and no ring behind: a wave that clears in that same frame is the case this invariant…
- L542-567 `test_a_click_above_the_face_closes_the_frame() -> void` — The frame closes from anywhere that is not the unit's face: the health rail, the badge strip and the empty column above the art belong to the board, so a click…
- L572-598 `test_a_hovered_term_peeks_its_card_and_a_click_pins_it() -> void` — Pointing at a linked term peeks its card without a click, and the click is what keeps it: a moved pointer drops a peek, while a pinned card stays for reading an…

Private:
- L50-58 `_remove_tree`
- L61-86 `_open`
- L89-93 `_dismiss_consent`
- L96-98 `_frames`
- L101-106 `_wait_for_player_action`
- L109-110 `_inspector`
- L113-114 `_panel`
- L117-118 `_living_ally`
- L121-122 `_living_enemy`
- L125-133 `_click_unit`
- L137-143 `_off_face_point`
- L601-602 `_allies`
- L605-606 `_enemies`
- L609-615 `_units`
- L618-621 `_unit_rect`
- L624-629 `_horizontal_gap`
- L634-635 `_copy`

Uses: AccessibilityProfile, AllyKitHitTest, BattleScene, BattleSpeedProfile, CardFace, GameState, HudTooltipOverlay, KeywordTooltipStack, SkillTooltipPopup, TelemetryConsent, TranslationLoader, UiInteractionDriver, Unit, UnitInspectorBinding, UnitInspectorChrome, UnitInspectorPanel, UnitInspectorVitals, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

