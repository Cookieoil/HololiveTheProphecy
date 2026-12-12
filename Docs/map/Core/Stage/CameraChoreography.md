<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/CameraChoreography.gd` — `class_name CameraChoreography` extends `RefCounted`

`197` lines · [back to the map](../../../CODEBASE_MAP.md)

> The camera's script: which move each kind of skill earns, and how many beats that move has. One table here is what keeps every cut in the game deliberate, so no…

Sections: Constants · Public Methods · Private Methods

Constants:
- L22 `STRIKE_SINGLE: StringName = &"strike_single"` — A single-target attack: wind up on the caster, then follow the strike to its target.
- L24 `STRIKE_AOE: StringName = &"strike_aoe"` — An attack that lands on a whole row: wind up, then widen onto that row.
- L26 `SUPPORT_ALLY: StringName = &"support_ally"` — A heal, shield or buff that lands on the caster's own side.
- L28 `SUPPORT_SELF: StringName = &"support_self"` — A self-buff, a card draw or a hand edit: only the caster is framed, the board holds still.
- L30 `ULT_STRIKE: StringName = &"ult_strike"` — The signature beat: a deeper, dimmed cut on the caster, then the strike.
- L31 `ULT_STRIKE_AOE: StringName = &"ult_strike_aoe"`
- L33 `ULT_SUPPORT: StringName = &"ult_support"` — A support Ultimate: it holds the caster, then opens onto the whole row.
- L35 `KNOWN_PRESETS: PackedStringArray = [` — Every preset this build knows, which is also what data validation checks against.

Public API:
- L43-44 `static is_known(preset: StringName) -> bool` — Whether `preset` is one of the moves above.
- L51-108 `static cues(preset: StringName) -> Array[CameraCue]` — The beats of one preset, in play order. The last beat is always the ease home, so a shot never needs a separate release to finish and can never leave the pictur…
- L116-129 `static resolve_preset(skill: SkillData, is_ultimate: bool, is_merged: bool) -> StringName` — Which move a skill earns. An explicit `camera_preset` wins; otherwise the skill's own effects decide, so a skill the data has never named still gets a deliberat…

Private:
- L133-142 `_beat`
- L146-147 `_home`
- L150-154 `_effects`
- L159-168 `_is_offensive`
- L172-181 `_is_wide`
- L186-194 `_reaches_allies`

Uses: CameraCue, EffectBlock, SkillData, SkillEffect
Used by: GDTest/CameraChoreographyTest.gd, GDTest/CinematicChromeTest.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Tools/GameDataValidator.gd
Loads: —

