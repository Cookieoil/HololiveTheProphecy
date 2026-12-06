<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/StoneRunner.gd` — `class_name StoneRunner` extends `RefCounted`

`206` lines · [back to the map](../../../CODEBASE_MAP.md)

> Runs a compiled item effect when something happens on the board. The runner knows only the trigger vocabulary `StoneEffect` compiles into: it asks whether an en…

Sections: Constants · Public Methods · Private Methods

Constants:
- L18 `TRIGGER_HOOKS: Dictionary = {` — Which beat of the turn each trigger listens to. The two damage triggers also check who was hit, so they are resolved before this table is consulted.

Public API:
- L32-40 `static run(event: HookEvent, compiled: CompiledItemEffect, host: ItemDefinition, bank: Dictionary) -> void` — Runs every entry of `compiled` that this event is about. A firing that changed anything writes one line, so the log names the item rather than each payload it h…
- L45-55 `static matches(event: HookEvent, entry: Dictionary, host: ItemDefinition) -> bool` — True when `entry` is about this event: its trigger names this beat, and for a damage trigger the hit landed on the side the item speaks for.
- L59-69 `static units_on(state: GameState, side: String) -> Array[Unit]` — Every living unit on one side of the board, as the payloads and the wording both count them.

Private:
- L72-80 `_fire`
- L83-88 `_roll`
- L91-100 `_apply_payloads`
- L103-120 `_apply`
- L123-127 `_heal`
- L130-134 `_shield`
- L137-141 `_moxie`
- L144-153 `_status`
- L159-175 `_grow`
- L180-189 `_bank`
- L194-202 `_targets`

Uses: CompiledItemEffect, DiceRoller, GameState, HookEvent, ItemDefinition, ModifierKeys, RunRng, StoneEffect, StoneText, Unit
Used by: Core/Hooks/ItemModifier.gd
Loads: —

