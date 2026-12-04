<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/MessageLogTest.gd` — `class_name MessageLogTest` extends `GdUnitTestSuite`

`48` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the battle message log: the game authors it in BBCode (`ColorUtils.colorize` and the HOW TO PLAY block), so it must render rich text instead of leaking `[…

Constants:
- L7 `SCENE_PATH: String`
- L11 `GENERAL_DIR: String = "user://_message_log_general"` — The General page's two records, pointed at a folder this suite never creates: the loader reads a missing file as the shipped defaults, which is what a battle-bo…

Public API:
- L29-36 `test_message_log_is_a_bbcode_rich_text_label() -> void`
- L39-47 `test_coloured_message_renders_as_text_not_tags() -> void`

Private:
- L14-26 `_mount`

Uses: BattleScene, ColorUtils
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

