<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitHealthBarTest.gd` — `class_name UnitHealthBarTest` extends `GdUnitTestSuite`

`491` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the HP / shield bar down before and after it moved out of `UnitUI`: - a hit is withheld until its reaction delay elapses, and lands oldest-first - a heal…

Sections: Damage preview bands · Badge copy · Reaction timing · Helpers

Constants:
- L16 `FRAME: float = 1.0 / 60.0` — One frame at 60 a second: the delta the bar is stepped with in these checks.
- L18 `CANVAS: Vector2 = Vector2(120.0, 12.0)` — A canvas the size the health bar really is on the board.
- L20 `UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"` — The shipped unit scene, so the reaction delays a player actually runs with can be read.
- L22 `SPRITE_PATH: String = "VBox/OvalBody/BodyVBox/CharacterSprite"` — The sprite that owns the hit / death reaction delays inside that scene.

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
- L279-281 `after_test() -> void`
- L286-303 `test_reduced_flashes_skips_the_hit_and_shield_flashes() -> void` — A photosensitive player who asked for fewer flashes still sees the damage land; only the bright hit and shield flashes are skipped.
- L311-318 `test_a_projected_hit_draws_the_drain_over_the_live_bar() -> void` — The projected drain runs from the HP the target would keep up to the HP the bar is still showing. `CombatDamagePreview` already took the damage off `hp`, so sub…
- L321-326 `test_a_lethal_row_draws_the_whole_drain() -> void`
- L331-338 `test_absorbed_shield_draws_above_the_pre_hit_hp() -> void` — Shield that soaked part of the hit sits above the pre-hit HP, so the two losses the player takes are read as one event over the live bar.
- L342-349 `test_true_damage_draws_no_shield_band() -> void` — True damage never claims a shield band: the shield the target keeps is drawn as it is.
- L354-358 `test_a_row_that_takes_nothing_draws_no_band() -> void` — A row that takes nothing is empty, so the bar paints no slab at all instead of a zero-width band sitting on the live segments.
- L363-389 `test_the_projected_band_ends_on_the_model_hp() -> void` — The band a hover paints and the row it came from agree: the drain ends exactly on the model HP the bar holds, because the bar withholds a hit until its flinch c…
- L396-408 `test_the_badge_says_what_the_row_projects() -> void` — The pill a bar wears: the kill it would land, the plain loss it would take, the floor of a skill that still depends on a draw, and nothing at all when the hit t…
- L416-434 `test_the_shipped_unit_scene_reacts_immediately() -> void` — A unit's reaction animation delays are reset to zero in the shipped scene: the bar has to drop on the frame the hit lands, not after a stand-in delay. Reading t…
- L439-449 `test_a_zero_delay_hit_lands_on_the_first_frame() -> void` — With the delays at zero the bar drops its display on the very first frame it is stepped, so a hit is never held behind a delay the scene no longer authors.

Private:
- L25-31 `_unit`
- L35-36 `_delays`
- L39-42 `_run`
- L454-462 `_int_field`
- L465-475 `_float_field`
- L479-488 `_row_of`

Uses: AccessibilityProfile, BattleSpeedProfile, Card, CombatDamagePreview, EffectBlock, GameState, LethalPreviewBadge, SkillData, SkillEffect, Unit, UnitData, UnitHealthBar, UnitStatusStrip, UnitUI
Used by: —
Loads: res://Scenes/BattleUnit/UnitUI.tscn

