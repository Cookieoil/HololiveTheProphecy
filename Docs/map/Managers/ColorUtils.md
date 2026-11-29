<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/ColorUtils.gd` — `class_name ColorUtils` extends `RefCounted`

`36` lines · [back to the map](../../CODEBASE_MAP.md)

> Color definitions for BBCode

Sections: Constants · Public Methods

Constants:
- L7 `COLOR_ALLY = "#00FF00"`
- L8 `COLOR_ENEMY = "#FF4444"`
- L9 `COLOR_HP = "#FFA500"`
- L10 `COLOR_SHIELD = "#00BFFF"`
- L11 `COLOR_CARD = "#FFFF00"`
- L12 `COLOR_DEAD = "#7A7A7A"`
- L13 `COLOR_HEADER = "#FFFFFF"`

Public API:
- L19-20 `static colorize(text: String, color: String) -> String` — Wrap text in a BBCode color tag.
- L23-24 `static unit_name(display_name: String, is_ally: bool) -> String` — Wrap a unit's display name in its side's colour: allies green, enemies red.
- L28-29 `static stat_value(value: int, kind: String = "hp") -> String` — Wrap a stat number in its colour: "hp" orange, anything else (shield) blue.
- L33-34 `static card_value(value: int) -> String` — Wrap a card's effective value in the card colour.

Uses: —
Used by: Core/Card.gd, GDTest/ColorUtilsTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/MessageLogTest.gd, Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Skills/EffectBlock.gd
Loads: —

