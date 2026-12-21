<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitHudReadabilityTest.gd` — `class_name UnitHudReadabilityTest` extends `GdUnitTestSuite`

`472` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks what a unit widget says without a hover: the `current/max` HP reading and the `+N` shield reading above the rail, the signed number a change pops off the…

Constants:
- L10 `UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"`
- L11 `COMBAT_TEXT_LAYER: String = "CombatTextLayer"`

Public API:
- L14-17 `after_test() -> void`
- L110-135 `test_the_widget_prints_the_hp_and_shield_above_the_bar() -> void` — The rail is a strip of pixels with no numbers on it, so the widget has to print the exact HP and shield a player is weighing a card against, and the shield read…
- L141-165 `test_three_digit_readings_stay_inside_the_widget_without_touching() -> void` — The row is a container, so a three-digit unit with a three-digit shield prints both readings inside the widget without one covering the other - the case a full-…
- L170-179 `test_the_rail_has_room_for_the_bezelled_frame() -> void` — The rail is 15px tall so both ink keylines, the bezel band and the fill each keep their pixel, and the reading still sits entirely above it.
- L184-204 `test_the_shield_popup_carries_an_authored_icon() -> void` — The shield popup's glyph is an authored texture the Inspector can swap, never a pixel mask drawn in code: the hand-drawn set (#5) replaces it by pointing this e…
- L209-238 `test_a_shield_popup_prints_the_number_before_its_glyph() -> void` — The reading leads and the glyph trails it - `+6[shield]`, never `[shield]+6`. The row is a plain HBoxContainer, so the child order is the only thing that decide…
- L243-266 `test_a_hp_or_shield_change_pops_a_signed_number() -> void` — A bound unit starts silent - no popup for the numbers it spawned with - and then every change pops one signed number, shield readings carrying the shield glyph…
- L271-287 `test_a_hit_readout_and_popup_wait_for_the_impact_frame() -> void` — A hit is withheld until the sprite's reaction delay elapses, so the readout and the popped number both wait for the impact frame instead of spoiling the hit bef…
- L293-315 `test_a_shield_expiry_stays_silent_while_a_direct_reduction_pops() -> void` — A round-end shield expiry is not a hit: the chip leaves and the bar shrinks with no phantom `-N` number over a unit that was never struck. A card that removes s…
- L320-345 `test_a_burst_of_popups_fans_around_the_portrait_in_bounded_slots() -> void` — A burst of popups fans around the portrait in bounded slots, so five numbers from one turn cannot pile on the same spot or drift onto the next unit.
- L350-371 `test_a_lone_reading_after_a_burst_lands_centred() -> void` — A burst fans out; a lone reading after it lands dead centre again, because the fan restarts once nothing is on screen instead of resuming at the previous burst'…
- L376-386 `test_the_readout_leaves_with_the_bar_on_death() -> void` — The shatter replaces the bar, so the numbers leave with it instead of hanging over an empty frame.
- L391-415 `test_a_heavy_hit_reads_larger_and_reduced_motion_skips_the_punch() -> void` — A hit that takes a quarter of the unit or more reads heavier than a chip, and a reduced-motion player gets the number without the scale punch or the rise.
- L420-448 `test_high_contrast_lifts_the_readout_ink_and_chip() -> void` — High-contrast text reaches a unit that is already on screen: the HP ink lifts to pure white, the outline thickens and the shield reading follows, not only the n…
- L453-471 `test_a_status_badge_explains_the_status_and_its_live_count() -> void` — A badge answers a hover with the glossary name and definition, and with the live count the badge itself caps at "99+" - so a deep stack still reveals its real t…

Private:
- L20-26 `_unit`
- L29-41 `_mount`
- L44-46 `_frames`
- L49-58 `_popups`
- L61-70 `_labels_of`
- L73-78 `_combat_texts`
- L81-86 `_font_size_of`
- L89-93 `_last_popup`
- L96-99 `_readings_overlap`
- L102-104 `_sits_inside`

Uses: AccessibilityProfile, BattleSpeedProfile, FloatingCombatText, Unit, UnitData, UnitHpReadout, UnitStatusStrip, UnitUI
Used by: —
Loads: res://Scenes/BattleUnit/UnitUI.tscn, res://

