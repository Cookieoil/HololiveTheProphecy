<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GameplaySettingsTest.gd` — `class_name GameplaySettingsTest` extends `GdUnitTestSuite`

`173` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the gameplay record and the pacing it publishes: Core/Gameplay/GameplaySettings.gd and Core/Gameplay/BattleSpeedProfile.gd. The failure this exists for is…

Constants:
- L13 `SHIPPED_FEATURES: String = "res://Data/json/features.json"`
- L14 `STORAGE_PATH: String = "user://_gameplay_settings_test.json"`
- L17 `FULL_SECONDS: float = 0.4` — Something a reduced-motion player watches, long enough that a halved copy is still a duration a test can read.

Public API:
- L20-24 `after_test() -> void`
- L29-35 `test_a_new_record_asks_for_the_shipped_pacing() -> void` — A fresh record asks for the shipped pacing, and so does the static profile a widget reads before anything has applied one.
- L40-50 `test_only_a_boolean_moves_the_switch() -> void` — The switch is a boolean or it is the shipped value: a hand-edited file cannot put the record into a state the page has no widget for.
- L55-82 `test_the_switch_round_trips_through_its_file() -> void` — Apply writes the switch and the next launch reads it back; a corrupt or unreadable file leaves the shipped pacing in place instead of taking the record down wit…
- L87-101 `test_fast_mode_shortens_a_duration_without_reaching_zero() -> void` — Off is the identity and on divides by FAST_SCALE, and neither end reaches zero: a tween given zero never completes, which would strand every caller waiting on i…
- L107-121 `test_reduced_motion_outranks_fast_mode() -> void` — The two preferences compose instead of multiplying: a reduced-motion player gets the near-instant duration it asks for whatever Fast Mode says, and a Fast Mode…
- L128-151 `test_the_shipped_flag_reaches_every_run() -> void` — The switch is a preference the player owns, not an experiment a cohort decides, so it ships to every run. Staging it is what hid the checkbox from three players…

Private:
- L156-164 `_int_of`
- L167-172 `_bool_of`

Uses: AccessibilityProfile, BattleSpeedProfile, FeatureFlags, GameplaySettings
Used by: —
Loads: res://Data/json/features.json

