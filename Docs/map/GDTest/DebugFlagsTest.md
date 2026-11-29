<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DebugFlagsTest.gd` — `class_name DebugFlagsTest` extends `GdUnitTestSuite`

`84` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the debug palette's Flags tab (Scenes/HUD/DebugMenuPopup.gd): it renders one toggle per staged flag from the snapshot, it is gated like every other mutati…

Constants:
- L7 `FLAG_NAME: String = "exp"`

Public API:
- L35-45 `test_the_flags_tab_lists_a_toggle_per_staged_flag() -> void`
- L48-54 `test_an_empty_registry_leaves_the_tab_without_toggles() -> void`
- L57-83 `test_toggling_a_flag_asks_the_turn_loop_to_apply_it() -> void`

Private:
- L10-15 `_snapshot`
- L18-25 `_panel`
- L28-32 `_toggle`

Uses: DebugMenuPopup
Used by: —
Loads: —

