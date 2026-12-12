<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/CameraChoreography.gd` — `class_name CameraChoreography` extends `RefCounted`

`281` lines · [back to the map](../../../CODEBASE_MAP.md)

> The camera's script: which move each kind of skill earns, and how many beats that move has. One table here is what keeps every cut in the game deliberate, so no…

Sections: Constants · Public Methods · Private Methods

Constants:
- L24 `FOLLOW_RANK: int = 1` — The rank at which an incantation stops playing on the board and earns a camera follow, and the rank at which it earns the signature cut. The ranks are the game'…
- L25 `SIGNATURE_RANK: int = 2`
- L29 `NONE: StringName = &"none"` — No move at all: the camera holds the board still and the action plays on the unit itself. A plain incantation earns this, because the card a player throws two o…
- L33 `FOLLOW_STRIKE_SINGLE: StringName = &"follow_strike_single"` — A gentle follow on a merged incantation: the picture leans toward the action and comes back, with the frame open and the HUD in place. Enough to feel the upgrad…
- L34 `FOLLOW_STRIKE_AOE: StringName = &"follow_strike_aoe"`
- L35 `FOLLOW_SUPPORT_ALLY: StringName = &"follow_support_ally"`
- L36 `FOLLOW_SUPPORT_SELF: StringName = &"follow_support_self"`
- L39 `STRIKE_SINGLE: StringName = &"strike_single"` — The signature cut a double-merged incantation earns: the frame closes and the chrome steps off, because a double merge is the one card in a turn the player buil…
- L40 `STRIKE_AOE: StringName = &"strike_aoe"`
- L41 `SUPPORT_ALLY: StringName = &"support_ally"`
- L42 `SUPPORT_SELF: StringName = &"support_self"`
- L44 `ULT_STRIKE: StringName = &"ult_strike"` — The full frame: a deeper, dimmed cut on the caster, a long hold, then the strike.
- L45 `ULT_STRIKE_AOE: StringName = &"ult_strike_aoe"`
- L47 `ULT_SUPPORT: StringName = &"ult_support"` — A support Ultimate: it holds the caster, then opens onto the whole row.
- L50 `KNOWN_PRESETS: PackedStringArray = [` — Every preset this build knows, which is also what data validation checks against. Written in tier order, so the list reads as the ladder a card climbs.

Public API:
- L60-61 `static is_known(preset: StringName) -> bool` — Whether `preset` is one of the moves above.
- L71-83 `static cues(preset: StringName) -> Array[CameraCue]` — The beats of one preset, in play order. The last beat is always the ease home, so a shot never needs a separate release to finish and can never leave the pictur…
- L92-113 `static resolve_preset(skill: SkillData, is_ultimate: bool, is_merged: bool, rank: int = 0) -> StringName` — Which move a skill earns. An explicit `camera_preset` wins; otherwise the skill's own effects decide its shape and the rank it was played at decides whether it…

Private:
- L119-149 `_follow_beats`
- L154-184 `_cut_beats`
- L189-213 `_ult_beats`
- L216-225 `_beat`
- L230-231 `_home`
- L234-238 `_effects`
- L243-252 `_is_offensive`
- L256-265 `_is_wide`
- L270-278 `_reaches_allies`

Uses: CameraCue, EffectBlock, SkillData, SkillEffect
Used by: GDTest/BattleStagePlaytestTest.gd, GDTest/CameraChoreographyTest.gd, GDTest/CinematicChromeTest.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Tools/GameDataValidator.gd
Loads: —

