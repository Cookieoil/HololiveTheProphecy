<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleOverlayControllerTest.gd` — `class_name BattleOverlayControllerTest` extends `GdUnitTestSuite`

`143` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks how the overlay finds the scene it belongs to. `BattleOverlay` is a node in BattleScene.tscn, so the scene root owns it and the entity rows (`EntityOverla…

Public API:
- L51-82 `test_the_portrait_lookup_understands_every_row_shape() -> void` — The orb rails borrow the portrait the battle row already draws, because the unit list carries no art of its own. Whatever the row holds, this is what it can fin…
- L85-117 `test_the_portrait_lookup_ignores_the_intent_and_status_chrome() -> void`
- L120-128 `test_injected_scene_root_binds_both_entity_rows() -> void`
- L134-142 `test_an_unowned_parent_does_not_supply_the_rows() -> void` — The rows sit one node up in this tree - exactly where the removed upward walk used to look - and they are still not taken: row binding comes from an owned scene…

Private:
- L13-23 `_make_scene_root`
- L26-29 `_make_controller`
- L33-36 `_texture`
- L41-44 `_row_holder`

Uses: BattleOverlayController
Used by: —
Loads: —

