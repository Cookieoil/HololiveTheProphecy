<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleOverlayControllerTest.gd` — `class_name BattleOverlayControllerTest` extends `GdUnitTestSuite`

`171` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks how the overlay finds the scene it belongs to. `BattleOverlay` is a node in BattleScene.tscn, so the scene root owns it and the entity rows (`EntityOverla…

Constants:
- L12 `OVERLAY_SCENE_PATH: String`

Public API:
- L55-84 `test_the_portrait_lookup_understands_every_row_shape() -> void` — The orb rails borrow the portrait the battle row already draws, because the unit list carries no art of its own. Whatever the row holds, this is what it can fin…
- L87-114 `test_the_portrait_lookup_ignores_the_intent_and_status_chrome() -> void`
- L117-125 `test_injected_scene_root_binds_both_entity_rows() -> void`
- L131-139 `test_an_unowned_parent_does_not_supply_the_rows() -> void` — The rows sit one node up in this tree - exactly where the removed upward walk used to look - and they are still not taken: row binding comes from an owned scene…
- L144-170 `test_the_scene_owns_both_rails_and_the_tooltip_widgets() -> void` — The rails, both orb rails and the tooltip widgets are the overlay scene, so the rail geometry and the `%` bindings cannot drift back into code.

Private:
- L15-25 `_make_scene_root`
- L28-30 `_instantiate_controller`
- L33-36 `_make_controller`
- L39-42 `_texture`
- L45-48 `_row_holder`

Uses: BattleOverlayController, MoxieOrbUI, UnitPortraitResolver
Used by: —
Loads: res://Scenes/HUD/BattleOverlayController.tscn

