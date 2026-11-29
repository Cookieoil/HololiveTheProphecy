<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EffectBlockMessageTest.gd` — `class_name EffectBlockMessageTest` extends `GdUnitTestSuite`

`117` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the colours of the battle-log lines EffectBlock writes. Every number in a message wears the colour of the stat it belongs to, and those colours belong to…

Sections: Helpers · The palette the messages are built from · Damage · Shield and heal

Constants:
- L12 `HP_TAG: String` — The tags the messages must carry, pinned as literals on purpose: moving a battle-log colour is a deliberate act, and this is the check that notices it.
- L13 `SHIELD_TAG: String`
- L14 `ENEMY_TAG: String`
- L15 `CLOSE_TAG: String = "[/color]"`

Public API:
- L56-59 `test_the_pinned_tags_are_the_colour_utils_palette() -> void`
- L64-76 `test_damage_line_colours_every_hp_number_and_the_unit_it_hit() -> void`
- L79-89 `test_absorbed_damage_still_names_the_attempted_number_in_hp_colour() -> void`
- L94-103 `test_shield_gain_colours_the_gained_and_the_total_in_shield_colour() -> void`
- L106-115 `test_heal_line_colours_the_restored_and_the_total_in_hp_colour() -> void`

Private:
- L19-25 `_make_unit`
- L30-36 `_make_block`
- L39-43 `_make_context`
- L46-51 `_run`

Uses: ColorUtils, DataLoader, EffectBlock, GameState, SkillContext, Unit, UnitData
Used by: —
Loads: —

