<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleSceneStyleTest.gd` — `class_name BattleSceneStyleTest` extends `GdUnitTestSuite`

`163` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the battle scene's furniture to its scene and the shared HUD theme: the top bar, the hand bar and the message log wear `HudPanelTheme.tres`, the four `Hud…

Sections: Helpers · Theme variations · Theme numbers · Scene furniture · Bindings

Constants:
- L8 `HUD_THEME: Theme`
- L9 `SCENE_PATH: String`
- L10 `GENERAL_DIR: String = "user://_battle_scene_style"`
- L12 `STAT_VALUES: Array[String] = [`

Public API:
- L41-50 `test_the_hud_roots_wear_the_shared_theme() -> void` — The three HUD roots wear the shared theme, so a descendant resolves a variation through it.
- L54-74 `test_the_chrome_variations_sit_on_the_hud_nodes() -> void` — Every inline chrome override became a variation on the node it used to sit on.
- L80-88 `test_the_theme_carries_the_retired_override_values() -> void` — The theme carries the exact numbers the scene used to override inline.
- L92-96 `test_the_icon_button_styles_are_all_empty() -> void` — The icon button still draws no button chrome on any of its four states.
- L104-121 `test_the_scene_owns_the_settings_and_result_layers() -> void` — The settings layer and the result cutscene layer are scene nodes, at the layers `UiLayers` documents.
- L128-161 `test_every_bound_node_is_a_unique_name() -> void` — Every `%Name` the script reads resolves to a node the scene marks unique, so a rename cannot leave the scene holding a null handle.

Private:
- L23-35 `_mount`

Uses: BattleScene, UiLayers
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres, res://Scenes/BattleScene/BattleScene.tscn

