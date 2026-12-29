<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitPortraitResolver.gd` — `class_name UnitPortraitResolver` extends `RefCounted`

`120` lines · [back to the map](../../../CODEBASE_MAP.md)

> Finds the portrait a Moxie orb (or a rail badge) shows for one unit. Split out of `Scenes/HUD/BattleOverlayController.gd`: reading a portrait is a lookup over t…

Sections: Constants · Public Methods · Private Methods

Constants:
- L12 `DATA_PROPS: Array[String]` — Properties a unit's data may carry the portrait under, most specific first.
- L14 `UI_PROPS: Array[String] = ["portrait", "portrait_texture"]` — Properties the `UnitUI` node itself may expose it under.
- L16 `CHROME_HINTS: Array[String] = ["intent", "shield", "status", "icon"]` — A chrome node's name says it is not the character: an intent, a shield, a status, an icon.
- L18 `MIN_TEXTURE_EDGE: float = 32.0` — A texture smaller than this is a badge, not the character's art.

Public API:
- L24-38 `static for_unit(unit: Unit, uui: UnitUI) -> Texture2D` — The portrait for `unit`, or null when neither the model, the node nor its art carries one.
- L43-46 `static from_node(root: Node) -> Texture2D` — The portrait under `root`, walked node by node. Public so a test can pin the walk - which sprite counts, which chrome node is skipped - without mounting a battl…

Private:
- L51-61 `_find_in_node`
- L65-70 `_is_chrome_node`
- L73-80 `_texture_of`
- L83-96 `_animation_frame`
- L99-112 `_sprite_texture`
- L115-118 `_rect_texture`

Uses: Unit, UnitUI
Used by: GDTest/BattleOverlayControllerTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

