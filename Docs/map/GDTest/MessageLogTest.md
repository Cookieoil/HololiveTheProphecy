<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/MessageLogTest.gd` — `class_name MessageLogTest` extends `GdUnitTestSuite`

`43` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the battle message log: the game authors it in BBCode (`ColorUtils.colorize` and the HOW TO PLAY block), so it must render rich text instead of leaking `[…

Constants:
- L7 `SCENE_PATH: String`

Public API:
- L24-31 `test_message_log_is_a_bbcode_rich_text_label() -> void`
- L34-42 `test_coloured_message_renders_as_text_not_tags() -> void`

Private:
- L10-21 `_mount`

Uses: BattleScene, ColorUtils
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

