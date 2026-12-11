<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/CombatModifier.gd` — `class_name CombatModifier` extends `RefCounted`

`104` lines · [back to the map](../../../CODEBASE_MAP.md)

> Base class for anything that changes how a combat number resolves, or reacts to a combat event: a status, a unit passive, a turn buff, an inventory item, a card…

Sections: Enums · Constants · Public Variables · Public Methods
- L24-30 `enum SourceKind` = STATUS, PASSIVE, TURN_BUFF, ITEM, CARD

Constants:
- L35 `LAYER_CARD: int = 0` — Resolution layers, lowest runs first.
- L36 `LAYER_STATUS: int = 1`
- L37 `LAYER_PASSIVE: int = 2`
- L38 `LAYER_TURN_BUFF: int = 3`
- L39 `LAYER_ITEM: int = 4`
- L41 `OWNERLESS_SLOT: int = 20` — The owner slot a run-level modifier sorts under: allies are 0-2, enemies 10-12.

State:
- L47 `source_id: String = ""` — A stable name for the log and the trace - a status id, an item id, a card id. Never the display name, which localization rewrites.
- L48 `source_kind: int = SourceKind.PASSIVE`
- L50 `owner: Unit = null` — The unit this modifier rides on, or null for one that belongs to the run.
- L53 `priority: int = 0` — Deliberate tie-break inside one layer. Lower runs first; 0 unless a modifier says otherwise.
- L56 `order: int = 0` — Position in the list the pipeline collected for one evaluation. It is the last sort key, which makes the order total: `Array.sort_custom` is not stable.

Public API:
- L62-63 `layer() -> int` — The resolution layer. Defaults to the passive band; a status adapter or an item says otherwise.
- L68-71 `owner_slot() -> int` — Where the owner sits on the board, so the order does not depend on which array a unit happens to live in.
- L75-82 `sorts_before(other: CombatModifier) -> bool` — The total order the pipeline sorts by.
- L86-87 `modify_flat(_query: ModifierQuery) -> void` — Pass 1: add to or subtract from the number. Must not mutate the board.
- L91-92 `modify_multiplier(_query: ModifierQuery) -> void` — Pass 2: scale the number. Must not mutate the board.
- L96-97 `modify_final(_query: ModifierQuery) -> void` — Pass 3: floor or cap the result. Must not mutate the board.
- L101-102 `on_hook(_event: HookEvent) -> void` — The reactive half. Write log lines with `event.note()`; the caller prints them.

Uses: HookEvent, ModifierQuery, Unit
Used by: Core/GameState.gd, Core/Hooks/HookPipeline.gd, Core/Hooks/InventoryLoadout.gd, Core/Hooks/ItemModifier.gd, Core/Hooks/StatusModifierAdapter.gd, Core/Hooks/UnitValueModifier.gd, GDTest/HookPipelineTest.gd, GDTest/ItemSocketTest.gd
Loads: —

