<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GameplaySettingsTest.gd` — `class_name GameplaySettingsTest` extends `GdUnitTestSuite`

`207` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the gameplay record and the pace it publishes: Core/Gameplay/GameplaySettings.gd and Core/Gameplay/BattleSpeedProfile.gd. The failure this exists for is q…

Constants:
- L14 `SHIPPED_FEATURES: String = "res://Data/json/features.json"`
- L15 `STORAGE_PATH: String = "user://_gameplay_settings_test.json"`
- L18 `FULL_SECONDS: float = 0.4` — Something a player watches, long enough that the shortened copies are still durations a test can tell apart.

Public API:
- L21-25 `after_test() -> void`
- L30-37 `test_a_new_record_asks_for_the_shipped_pace() -> void` — A fresh record asks for the shipped pace, and so does the static profile a widget reads before anything has applied one.
- L43-56 `test_the_gauge_only_lands_on_a_shipped_stop() -> void` — The gauge lands on a shipped stop or it lands on none: every stop is reachable, a number between two of them snaps to the nearer one, and a number off the scale…
- L61-68 `test_every_stop_writes_its_own_label() -> void` — The label a player reads and the pace the battle plays come from the same number, so a stop cannot be drawn as one thing and played as another.
- L73-87 `test_a_hand_edited_file_cannot_leave_the_gauge_unlit() -> void` — A hand-edited file is read conservatively: only a shipped stop survives, and a file written while the option was a switch still plays the pace that switch meant…
- L92-119 `test_the_speed_round_trips_through_its_file() -> void` — Apply writes the speed and the next launch reads it back; a corrupt or unreadable file leaves the shipped pace in place instead of taking the record down with i…
- L124-139 `test_every_stop_shortens_a_duration_without_reaching_zero() -> void` — The shipped pace is the identity and every stop above it divides, and none of them reaches zero: a tween given zero never completes, which would strand every ca…
- L145-155 `test_reduced_motion_outranks_battle_speed() -> void` — The two preferences compose instead of multiplying: a reduced-motion player gets the near-instant duration it asks for whatever the gauge says, and a player who…
- L162-185 `test_the_shipped_flag_reaches_every_run() -> void` — The gauge is a preference the player owns, not an experiment a cohort decides, so it ships to every run. Staging it is what hid the control from three players i…

Private:
- L190-198 `_int_of`
- L201-206 `_bool_of`

Uses: AccessibilityProfile, BattleSpeedProfile, FeatureFlags, GameplaySettings
Used by: —
Loads: res://Data/json/features.json

