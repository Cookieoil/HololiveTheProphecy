<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitUIStyleTest.gd` — `class_name UnitUIStyleTest` extends `GdUnitTestSuite`

`177` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the unit widget's furniture to its scene and the shared HUD theme: the oval body, the hover glow and the intent badge are `HudUnit*` variations on `HudPan…

Sections: Helpers · Theme variations · Scene furniture · Bindings

Constants:
- L11 `HUD_THEME: Theme`
- L12 `UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"`
- L13 `SPRITE_PATH: String = "VBox/OvalBody/BodyVBox/CharacterSprite"`

Public API:
- L49-59 `test_the_unit_body_box_is_empty() -> void` — The oval body still paints nothing: `_ready` used to hand it an empty box.
- L64-84 `test_the_hover_glow_matches_the_retired_factory() -> void` — The glow keeps the numbers `_setup_glow_style` wrote while it lived in the script, margins included.
- L89-92 `test_the_intent_badge_box_is_empty() -> void` — The badge box is empty too; its ink and outline stay in code because they follow the accessibility profile and the ult-warning flag.
- L98-113 `test_the_scene_wears_the_unit_variations() -> void` — The mounted widget wears the shared theme and the three variations.
- L117-123 `test_the_scene_keeps_the_sprite_path() -> void` — The sprite path another suite pins by string survives the `%Name` conversion.
- L128-138 `test_every_descendant_ignores_the_mouse_except_the_badge() -> void` — Every descendant already ignores the mouse in the scene, so the deleted tree walk leaves the badge as the one control a pointer can reach.
- L145-175 `test_every_bound_node_is_a_unique_name() -> void` — Every `%Name` the script reads resolves to a node the scene marks unique, so a rename cannot leave the widget holding a null handle.

Private:
- L17-29 `_retired_glow_style`
- L32-43 `_mount`

Uses: UnitUI
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres, res://Scenes/BattleUnit/UnitUI.tscn

