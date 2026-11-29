<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitHealthBarTest.gd` — `class_name UnitHealthBarTest` extends `GdUnitTestSuite`

`278` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the HP / shield bar down before and after it moved out of `UnitUI`: - a hit is withheld until its reaction delay elapses, and lands oldest-first - a heal…

Constants:
- L19 `FRAME: float = 1.0 / 60.0` — One frame at 60 a second: the delta the bar is stepped with in these checks.
- L21 `CANVAS: Vector2 = Vector2(120.0, 12.0)` — A canvas the size the health bar really is on the board.

Public API:
- L47-67 `test_a_hit_is_withheld_until_its_delay_elapses() -> void` — A hit is held back until its reaction delay is up, so the bar keeps showing the value the player last saw while the flinch plays.
- L72-89 `test_hits_land_oldest_first_and_the_withheld_sums_zero_out() -> void` — Several hits can be in flight at once; they land in the order they were taken, and the withheld sums go to exactly zero rather than drifting.
- L94-110 `test_a_heal_fills_up_while_a_hit_is_still_withheld() -> void` — A heal is not withheld: it lands inside the value the bar is holding, so a hit and a heal in the same beat read as a fill rather than as a snap.
- L113-132 `test_a_shield_gain_flashes_and_an_expiry_never_arms_a_chip() -> void`
- L137-149 `test_the_bar_rescales_for_shield_and_chip_and_back() -> void` — The bar rescales to whichever is widest, and back down again, so a shield or a lingering chip is never drawn outside the frame.
- L152-159 `test_tick_spacing_steps_with_the_bar_width() -> void`
- L164-176 `test_a_segment_rect_stays_inside_the_bar() -> void` — A segment rect is clamped to the bar, so a shield or a chip wider than the frame can never draw outside it, and an inverted range is empty rather than negative.
- L181-195 `test_the_shatter_is_seeded_and_identical_every_time() -> void` — The shatter is view state, but it must not make a run unreproducible: the same seed and the same canvas always cut the same shards, however many times it is tri…
- L198-218 `test_a_revival_clears_the_shards_and_refills_from_empty() -> void`
- L222-238 `test_the_death_visual_waits_for_the_sprite_delay() -> void` — The death visual waits out the sprite's death animation before the shatter starts.
- L242-254 `test_a_damage_record_after_death_is_ignored() -> void` — A hit on a unit that is already showing its death visual is not a hit any more.
- L257-262 `test_a_unit_name_normalises_to_its_asset_key() -> void`
- L267-276 `test_a_deep_status_stack_is_shown_as_99_plus() -> void` — The badge counter is clamped, so a deep stack reads as "99+" instead of overflowing the tile. This is the branch the unit-bar snapshot shot exercises.

Private:
- L24-30 `_unit`
- L34-35 `_delays`
- L39-42 `_run`

Uses: Unit, UnitData, UnitHealthBar, UnitStatusStrip, UnitUI
Used by: —
Loads: —

