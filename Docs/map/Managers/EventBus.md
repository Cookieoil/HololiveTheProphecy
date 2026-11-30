<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/EventBus.gd` extends `Node`

`49` lines · [back to the map](../../CODEBASE_MAP.md)

> This is used as a global signal bus. Add as an Autoload. Used for UI logging and passive hooks, not game logic. depend on these signals — they are fire-and-forg…

Sections: Turn / Wave · Card Events · Combat Events · Skill Events · Moxie · Status Events · Hover Tooltips

Signals:
- L7 `turn_started(turn_number: int)`
- L8 `wave_started(wave_index: int)`
- L9 `game_over(victory: bool)`
- L13 `card_played(card: Card, ally: Unit)`
- L14 `card_drawn(card: Card)`
- L15 `card_discarded(card: Card)`
- L16 `card_value_changed(card: Card, old_value: int, new_value: int)`
- L20 `damage_dealt(source: Unit, target: Unit, amount: int, hp_lost: int)`
- L21 `shield_gained(target: Unit, amount: int)`
- L22 `shield_reduced(target: Unit, amount: int)`
- L23 `unit_healed(target: Unit, amount: int)`
- L24 `unit_died(target: Unit)`
- L28 `skill_resolved(caster: Unit, skill_name: String)`
- L32 `moxie_changed(unit: Unit, current: int, maximum: int)`
- L33 `ultimate_cast(caster: Unit, skill_name: String)`
- L38 `unit_statuses_changed(unit: Unit)` — A unit's buff/debuff list changed (applied, stacked, ticked or expired).
- L45 `hud_tooltip_requested(anchor: Control)` — A top-bar widget's hover began, so `HudTooltipOverlay` can draw its slab on the board's own canvas. A `HudTooltip` emits it instead of letting Godot build a too…
- L47 `hud_tooltip_dismissed(anchor: Control)` — That hover ended, or the widget left the tree while its tooltip was up.

Uses: Card, Unit
Used by: —
Loads: —

