<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/ModifierQuery.gd` — `class_name ModifierQuery` extends `RefCounted`

`121` lines · [back to the map](../../../CODEBASE_MAP.md)

> One combat number on its way through the modifier pipeline. `HookPipeline.evaluate()` fills it in three passes - flat additions, then multipliers, then floors a…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods

Constants:
- L17 `DAMAGE: StringName = &"damage"` — What the number is for.
- L18 `TRUE_DAMAGE: StringName = &"true_damage"`
- L19 `SHIELD: StringName = &"shield"`
- L20 `HEAL: StringName = &"heal"`
- L21 `CARD_VALUE: StringName = &"card_value"`
- L22 `DICE_VALUE: StringName = &"dice_value"`
- L23 `MOXIE: StringName = &"moxie"`
- L24 `DRAW_COUNT: StringName = &"draw_count"`
- L26 `STAGE_FLAT: String = "flat"` — The stage a trace entry was recorded in, in pipeline order.
- L27 `STAGE_MULTIPLIER: String = "multiplier"`
- L28 `STAGE_FLOOR: String = "floor"`
- L29 `STAGE_CAP: String = "cap"`

State:
- L33 `kind: StringName`
- L36 `state: GameState = null` — The board the number is being resolved against, and who is on each end of it. A modifier decides whether it applies by comparing these with its own owner.
- L37 `source: Unit = null`
- L38 `target: Unit = null`
- L39 `card: Card = null`
- L41 `base_value: int = 0` — The number the effect asked for, before anything modified it.
- L42 `flat_bonus: int = 0`
- L43 `multiplier: float = 1.0`
- L44 `floor_value: int = 0`
- L46 `cap_value: int = -1` — -1 means "no cap", because 0 is a legitimate cap (damage cannot be reduced below it).
- L48 `final_value: int = 0` — What every modifier turned the number into, once `resolve()` ran.
- L51 `trace: Array[Dictionary] = []` — What each modifier did, in the order it happened: `{"source": String, "stage": String, "value": float}`. The pipeline's own explanation of a number, for a test…

Public API:
- L65-68 `static default_floor(kind_name: StringName) -> int` — The floor a kind resolves to even when nothing modified it: a card's value and a die roll are never 0 in this game, so a modifier can lower one without zeroing…
- L72-76 `add_flat(source_id: String, amount: int) -> void` — Pass 1: a flat addition or subtraction.
- L80-84 `add_multiplier(source_id: String, factor: float) -> void` — Pass 2: a ratio. Two modifiers stack by multiplying, so 1.5 then 0.75 is 1.125.
- L88-92 `apply_floor(source_id: String, value: int) -> void` — Pass 3: raise the floor the result may not go under.
- L96-102 `apply_cap(source_id: String, value: int) -> void` — Pass 3: lower the ceiling the result may not go over.
- L107-113 `resolve() -> int` — The number the effect should use. Rounding is explicit and rounds down, so a fractional multiplier on odd damage cannot drift by a point between platforms.
- L118-119 `changed() -> bool` — True when something actually changed the number - what a preview colours and a test asserts on, without having to know which modifier did it.

Private:
- L55-59 `_init`

Uses: Card, GameState, Unit
Used by: Core/EnemyIntent.gd, Core/GameState.gd, Core/Hooks/CombatModifier.gd, Core/Hooks/HookPipeline.gd, Core/Hooks/ItemModifier.gd, Core/Hooks/ModifierKeys.gd, Core/Hooks/StatusModifierAdapter.gd, Core/Hooks/UnitValueModifier.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineTest.gd, GDTest/ItemStoneSocketTest.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Skills/EffectBlock.gd, Skills/SkillPreviewFormatter.gd
Loads: —

