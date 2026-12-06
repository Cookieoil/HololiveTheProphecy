<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneRunner.gd` — `class_name StoneRunner` extends `RefCounted`

`212` lines · [back to the map](../../../CODEBASE_MAP.md)

> Runs a compiled item effect when something happens on the board. The runner knows only the trigger vocabulary `StoneEffect` compiles into: it asks whether an en…

Sections: Constants · Public Methods · Private Methods

Constants:
- L18 `TRIGGER_HOOKS: Dictionary = {` — Which beat of the turn each trigger listens to. The two damage triggers also check who was hit, so they are resolved before this table is consulted.

Public API:
- L32-40 `static run(event: HookEvent, compiled: CompiledItemEffect, host: ItemDefinition, bank: Dictionary) -> void` — Runs every entry of `compiled` that this event is about. A firing that changed anything writes one line, so the log names the item rather than each payload it h…
- L47-57 `static matches(event: HookEvent, entry: Dictionary) -> bool` — True when `entry` is about this event: its trigger names this beat, and for a damage trigger the hit happened to the squad. Both damage triggers read "an ally"…
- L61-71 `static units_on(state: GameState, side: String) -> Array[Unit]` — Every living unit on one side of the board, as the payloads and the wording both count them.

Private:
- L74-75 `_is_ally`
- L78-86 `_fire`
- L89-94 `_roll`
- L97-106 `_apply_payloads`
- L109-126 `_apply`
- L129-133 `_heal`
- L136-140 `_shield`
- L143-147 `_moxie`
- L150-159 `_status`
- L165-181 `_grow`
- L186-195 `_bank`
- L200-208 `_targets`

Uses: CompiledItemEffect, DiceRoller, GameState, HookEvent, ItemDefinition, ModifierKeys, RunRng, StoneEffect, StoneText, Unit
Used by: Core/Hooks/ItemModifier.gd
Loads: —

