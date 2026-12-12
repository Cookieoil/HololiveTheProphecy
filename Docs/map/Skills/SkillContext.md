<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillContext.gd` — `class_name SkillContext` extends `RefCounted`

`66` lines · [back to the map](../../CODEBASE_MAP.md)

> Runtime context passed to every EffectBlock.execute(). Three inter-block communication channels: card_value     – mutable skill value (bonus damage adds here) t…

State:
- L10 `caster: Unit`
- L11 `targets: Array[Unit] = []`
- L13 `card: Card ## Null for enemy skills (they use dices)`
- L14 `is_merged: bool = false`
- L15 `game_state: GameState`
- L17 `card_value: int = 0`
- L18 `stored_value: int = 0`
- L21 `pick_n_target: Callable = Callable()` — Async: `func(count: int, filter: Callable) -> Array[Unit]`. Asks the player to pick.
- L23 `pick_n_card: Callable = Callable()` — Async: `func(count: int, filter: Callable) -> Array[Card]`. Asks the player to pick.
- L26 `flash_cards: Callable = Callable()` — Async: `func(cards: Array[Card]) -> void`. Presentation cue for cards the game selected automatically, so the player can see them even though no prompt was show…
- L28 `log_message: Callable = Callable()` — Sync: `func(message: String) -> void`.

Public API:
- L41-43 `log(msg: String) -> void`
- L52-55 `modified(kind: StringName, base: int, target: Unit = null) -> int` — One combat number resolved through the run's modifier pipeline, with this skill's own caster, target and card already attached. A context with no run behind it…
- L61-65 `note_hook(event: HookEvent) -> void` — Runs one lifecycle hook for the run this skill is resolving in, and writes whatever its observers produced to the battle log. `HookEvent` says what each hook me…

Private:
- L30-39 `_init`

Uses: Card, GameState, HookEvent, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/HookPipelineTest.gd, GDTest/SkillContextFactoryTest.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Skills/EffectBlock.gd, Skills/SkillEffect.gd
Loads: —

