<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/CompiledItemEffect.gd` — `class_name CompiledItemEffect` extends `RefCounted`

`72` lines · [back to the map](../../../CODEBASE_MAP.md)

> One bag item folded into what it actually does: the numbers it adds to every combat query, and the triggers its socketed stones authored, in socket order. This…

Sections: Public Variables · Public Methods

State:
- L17 `passive: Dictionary = {}` — The always-on numbers, keyed by the vocabulary of `Core/Hooks/ModifierKeys.gd`.
- L20 `effects: Array[Dictionary] = []` — What the item does when something happens, in the order the socket row built them. Each entry is `{id, trigger, chance, echo_chance, payloads}`; `StoneEffect` d…

Public API:
- L25-26 `add_modifier(key: String, amount: float) -> void` — Adds `amount` to one always-on modifier, creating the key when it is new.
- L30-33 `scale_modifiers(factor: float) -> void` — Grows every always-on number by `factor`. A support stone that says "stronger" lands here.
- L38-46 `boost_modifiers(amount: float) -> void` — Steps every always-on number by `amount`, each key keeping its own sign: an item's bonus grows and a negative the item carries deepens, so the stone never pulls…
- L50-51 `is_empty() -> bool` — True when the item changes nothing at all.
- L56-60 `static scaled(amount: float, factor: float) -> float` — `amount` grown by `factor` and rounded away from zero, so 3 turned by 1.5 is 5 rather than 4: an operator that promises a stronger item must never deliver a wea…
- L65-70 `static payloads_of(effect: Dictionary) -> Array` — The payload dictionaries of one trigger entry. A caller that wants to change them in place gets the array itself rather than a copy, because the compiled effect…

Uses: ModifierKeys, StoneEffect
Used by: Core/Hooks/ItemModifier.gd, Core/Inventory/StoneEffect.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, GDTest/ItemSocketTest.gd
Loads: —

