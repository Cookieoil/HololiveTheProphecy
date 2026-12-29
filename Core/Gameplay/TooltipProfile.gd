class_name TooltipProfile
extends RefCounted
## The tooltip comfort in force, published as static state so the one overlay that draws a
## hover slab can honour it without being handed the record.
##
## AccessibilityProfile's shape: a test sets a stop and resets without booting a battle.
## Scenes/BattleScene/GeneralOptionBinding.gd is the only writer; every default is shipped.
##
## The delay is the whole point of the setting: a slab that opens on the first frame flashes
## every time the pointer crosses the HUD on the way somewhere else, which is the noise the
## delay removes. Minimal mode is the second half - a veteran who knows the labels can keep
## only the tooltips that explain something the screen does not already say.

#region Public Variables
## How long the pointer rests on a control before its hover slab opens, in seconds. Zero
## opens at once, which is how the interface shipped before the setting existed.
static var hover_delay_sec: float = TooltipSettings.DEFAULT_DELAY
## True when non-essential hover hints stay shut. The overlay still opens a tooltip that
## carries hidden state - a status definition, a recipe, a disabled reason.
static var minimal: bool = TooltipSettings.DEFAULT_MINIMAL
## True while the kill switch has turned description-strip routing off, so a settings row
## opens the board's floating slab again as it shipped.
static var strip_help_off: bool
#endregion

#region Public Methods
## Mirrors a record into the static fields. Called after every apply, so a preview and a
## saved change look the same to the overlay.
static func apply(settings: TooltipSettings) -> void:
	set_hover_delay(settings.hover_delay_sec)
	set_minimal(settings.minimal)


## Sets the dwell directly, for the callers that hold a number rather than a record.
static func set_hover_delay(sec: float) -> void:
	hover_delay_sec = TooltipSettings.snap_delay(sec)


## Sets minimal mode directly.
static func set_minimal(value: bool) -> void:
	minimal = value


## Sets the description-strip routing directly.
static func set_strip_help(value: bool) -> void:
	strip_help_off = not value


## True while a settings row's help reads in the description strip instead of a slab.
static func strip_help() -> bool:
	return not strip_help_off


## Puts the comfort back to what shipped.
static func reset() -> void:
	hover_delay_sec = TooltipSettings.DEFAULT_DELAY
	minimal = TooltipSettings.DEFAULT_MINIMAL
	strip_help_off = false
#endregion
