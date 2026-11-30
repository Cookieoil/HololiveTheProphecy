extends Node
## This is used as a global signal bus. Add as an Autoload.
## Used for UI logging and passive hooks, not game logic.
## depend on these signals — they are fire-and-forget.

#region Turn / Wave
signal turn_started(turn_number: int)
signal wave_started(wave_index: int)
signal game_over(victory: bool)
#endregion

#region Card Events
signal card_played(card: Card, ally: Unit)
signal card_drawn(card: Card)
signal card_discarded(card: Card)
signal card_value_changed(card: Card, old_value: int, new_value: int)
#endregion

#region Combat Events
signal damage_dealt(source: Unit, target: Unit, amount: int, hp_lost: int)
signal shield_gained(target: Unit, amount: int)
signal shield_reduced(target: Unit, amount: int)
signal unit_healed(target: Unit, amount: int)
signal unit_died(target: Unit)
#endregion

#region Skill Events
signal skill_resolved(caster: Unit, skill_name: String)
#endregion

#region Moxie
signal moxie_changed(unit: Unit, current: int, maximum: int)
signal ultimate_cast(caster: Unit, skill_name: String)
#endregion

#region Status Events
## A unit's buff/debuff list changed (applied, stacked, ticked or expired).
signal unit_statuses_changed(unit: Unit)
#endregion

#region Hover Tooltips
## A top-bar widget's hover began, so `HudTooltipOverlay` can draw its slab on the board's own
## canvas. A `HudTooltip` emits it instead of letting Godot build a tooltip popup, because an
## embedded popup window is resampled onto the board and loses its stems.
signal hud_tooltip_requested(anchor: Control)
## That hover ended, or the widget left the tree while its tooltip was up.
signal hud_tooltip_dismissed(anchor: Control)
#endregion
