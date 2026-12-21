<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitHealthBarTest.gd` — `class_name UnitHealthBarTest` extends `GdUnitTestSuite`

`707` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the HP / shield bar down before and after it moved out of `UnitUI`: - a hit is withheld until its reaction delay elapses, and lands oldest-first - a heal…

Sections: Reaction timing · Frame states · Redraw budget · Helpers

Constants:
- L16 `FRAME: float = 1.0 / 60.0` — One frame at 60 a second: the delta the bar is stepped with in these checks.
- L18 `CANVAS: Vector2 = Vector2(120.0, 12.0)` — A canvas the size the health bar really is on the board.
- L20 `UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"` — The shipped unit scene, so the reaction delays a player actually runs with can be read.
- L22 `SPRITE_PATH: String = "VBox/OvalBody/BodyVBox/CharacterSprite"` — The sprite that owns the hit / death reaction delays inside that scene.

Public API:
- L46-64 `test_a_hit_is_withheld_until_its_delay_elapses() -> void` — A hit is held back until its reaction delay is up, so the bar keeps showing the value the player last saw while the flinch plays.
- L69-86 `test_hits_land_oldest_first_and_the_withheld_sums_zero_out() -> void` — Several hits can be in flight at once; they land in the order they were taken, and the withheld sums go to exactly zero rather than drifting.
- L91-105 `test_a_heal_fills_up_while_a_hit_is_still_withheld() -> void` — A heal is not withheld: it lands inside the value the bar is holding, so a hit and a heal in the same beat read as a fill rather than as a snap.
- L108-125 `test_a_shield_gain_flashes_and_an_expiry_never_arms_a_chip() -> void`
- L130-142 `test_the_bar_rescales_for_shield_and_chip_and_back() -> void` — The bar rescales to whichever is widest, and back down again, so a shield or a lingering chip is never drawn outside the frame.
- L145-152 `test_tick_spacing_steps_with_the_bar_width() -> void`
- L157-169 `test_a_segment_rect_stays_inside_the_bar() -> void` — A segment rect is clamped to the bar, so a shield or a chip wider than the frame can never draw outside it, and an inverted range is empty rather than negative.
- L174-186 `test_the_shatter_is_seeded_and_identical_every_time() -> void` — The shatter is view state, but it must not make a run unreproducible: the same seed and the same canvas always cut the same shards, however many times it is tri…
- L189-208 `test_a_revival_clears_the_shards_and_refills_from_empty() -> void`
- L212-227 `test_the_death_visual_waits_for_the_sprite_delay() -> void` — The death visual waits out the sprite's death animation before the shatter starts.
- L231-242 `test_a_damage_record_after_death_is_ignored() -> void` — A hit on a unit that is already showing its death visual is not a hit any more.
- L245-250 `test_a_unit_name_normalises_to_its_asset_key() -> void`
- L255-264 `test_a_deep_status_stack_is_shown_as_99_plus() -> void` — The badge counter is clamped, so a deep stack reads as "99+" instead of overflowing the tile. This is the branch the unit-bar snapshot shot exercises.
- L267-269 `after_test() -> void`
- L274-291 `test_reduced_flashes_skips_the_hit_and_shield_flashes() -> void` — A photosensitive player who asked for fewer flashes still sees the damage land; only the bright hit and shield flashes are skipped.
- L298-316 `test_the_shipped_unit_scene_reacts_immediately() -> void` — A unit's reaction animation delays are reset to zero in the shipped scene: the bar has to drop on the frame the hit lands, not after a stand-in delay. Reading t…
- L321-330 `test_a_zero_delay_hit_lands_on_the_first_frame() -> void` — With the delays at zero the bar drops its display on the very first frame it is stepped, so a hit is never held behind a delay the scene no longer authors.
- L337-345 `test_a_boss_template_wears_the_boss_frame() -> void` — The boss bezel follows the template's own flag, not the unit id: `boss_enemy` in a wave is an hp/name override, so the frame has to be told apart from the id by…
- L350-366 `test_a_pinned_frame_state_repaints_and_releases() -> void` — A pinned state is what a future ward or execute skill sets: it outlives the unit's own look, repaints the bar it was pinned on, and releases back to the unit's…
- L371-388 `test_the_execute_notch_and_shield_family_repaint_on_change() -> void` — The execute notch and the shield family are bar state too: both repaint on the change and hold what they were given.
- L393-404 `test_the_shield_families_stay_apart() -> void` — The three shield families stay apart at a glance: silver for a normal shield, warm amber for a physical one and violet for a magic one - the League shield famil…
- L409-426 `test_ticks_span_the_shield_and_stop_at_the_filled_edge() -> void` — Ticks measure the whole filled rail - HP and the shield stacked over it - so a shield is countable in HP units, and none is drawn over the empty trough past the…
- L431-468 `test_a_tick_lands_on_whole_pixels_inside_the_rail() -> void` — A tick is a whole-pixel rect on a whole-pixel edge, never an antialiased stroke straddling two columns: a fractional x under a fractional width read as a blurre…
- L474-507 `test_a_tick_keeps_one_device_width_under_a_fractional_zoom() -> void` — A camera pose hands the unit overlay a fractional zoom, so a tick counted in local pixels covers two device columns beside a one-column neighbour - the blurred…
- L512-531 `test_a_shield_absorbed_hit_arms_no_hp_chip() -> void` — A hit the shield ate is shield loss, never health loss: no chunk may appear behind a shield that still stands, which is what drew a red trail over an untouched…
- L536-551 `test_a_shield_break_hit_chips_only_the_hp_lost() -> void` — A hit that breaks the shield and eats HP chips only the HP it took: the shield the hit absorbed is not drawn as health, so the trail is as wide as the damage th…
- L556-573 `test_a_shield_ignoring_hit_chips_from_the_hp_edge() -> void` — A hit that ignores the shield takes health while the shield stands, so the trail starts at the HP edge and the shield is drawn over it - never past the shield t…
- L576-594 `test_the_damage_trail_drains_without_a_snap() -> void` — The trail drains on a fixed eased clock, so it leaves and arrives at rest: an exponential chase jumped the whole lag into the first frame, which is what read as…
- L599-610 `test_reset_clears_the_pinned_frame_shield_family_and_notch() -> void` — A rebind hands the widget a fresh life: a frame, a shield family or an execute notch pinned by the previous unit cannot leak onto the next one.
- L615-618 `test_the_damage_trail_separates_from_the_trough_and_the_enemy_fill() -> void` — The trail is a slight red that still separates from the near-black trough and from the enemy fill it is drawn against once the health behind it is gone.
- L623-654 `test_the_shipped_boss_template_and_its_wave_variant_carry_the_boss_flag() -> void` — The shipped boss carries the flag and the wave that overrides its hp and name keeps it, so the gold rail is a data fact a new boss copies rather than a string t…
- L661-669 `test_an_idle_bar_asks_for_no_redraw() -> void` — The bar repaints only when a pixel of it moved: an idle board must not queue a redraw for every unit on every frame, which is what a hardcoded `needs_redraw = t…
- L675-689 `test_a_max_hp_change_redraws_until_the_scale_settles() -> void` — A max-HP change moves the rail's scale and nothing else, so the scale is the only value that can keep the bar repainting: left out of the dirty set it grew on s…

Private:
- L25-31 `_unit`
- L34-35 `_delays`
- L38-41 `_run`
- L694-704 `_float_field`

Uses: AccessibilityProfile, BattleSpeedProfile, DataLoader, GameDatabase, Unit, UnitData, UnitHealthBar, UnitStatusStrip, UnitUI
Used by: —
Loads: res://Scenes/BattleUnit/UnitUI.tscn

