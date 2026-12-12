<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillContext.gd` — `class_name SkillContext` extends `RefCounted`

`80` lines · [back to the map](../../CODEBASE_MAP.md)

> Runtime context passed to every EffectBlock.execute(). Three inter-block communication channels: card_value     – mutable skill value (bonus damage adds here) t…

State:
- L12 `caster: Unit`
- L13 `targets: Array[Unit] = []`
- L17 `camera_targets: Array[Unit] = []` — The last set of units this skill picked or reached, kept for the camera cue that frames the action. Untouched by a `caster`/`none` block, so a shield gained aft…
- L19 `card: Card ## Null for enemy skills (they use dices)`
- L20 `is_merged: bool = false`
- L21 `game_state: GameState`
- L23 `card_value: int = 0`
- L24 `stored_value: int = 0`
- L27 `pick_n_target: Callable = Callable()` — Async: `func(count: int, filter: Callable) -> Array[Unit]`. Asks the player to pick.
- L29 `pick_n_card: Callable = Callable()` — Async: `func(count: int, filter: Callable) -> Array[Card]`. Asks the player to pick.
- L32 `flash_cards: Callable = Callable()` — Async: `func(cards: Array[Card]) -> void`. Presentation cue for cards the game selected automatically, so the player can see them even though no prompt was show…
- L34 `log_message: Callable = Callable()` — Sync: `func(message: String) -> void`.

Public API:
- L47-49 `log(msg: String) -> void`
- L54-57 `camera_focus() -> Array[Unit]` — The units a camera cue should frame: what this skill reached, falling back to the target cache for a skill whose only targeting block was one of the cached mode…
- L66-69 `modified(kind: StringName, base: int, target: Unit = null) -> int` — One combat number resolved through the run's modifier pipeline, with this skill's own caster, target and card already attached. A context with no run behind it…
- L75-79 `note_hook(event: HookEvent) -> void` — Runs one lifecycle hook for the run this skill is resolving in, and writes whatever its observers produced to the battle log. `HookEvent` says what each hook me…

Private:
- L36-45 `_init`

Uses: Card, GameState, HookEvent, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/HookPipelineTest.gd, GDTest/SkillCameraTargetsTest.gd, GDTest/SkillContextFactoryTest.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Skills/EffectBlock.gd, Skills/SkillEffect.gd
Loads: —

