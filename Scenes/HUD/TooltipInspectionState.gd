class_name TooltipInspectionState
extends RefCounted
## What an open skill callout is doing, and when it belongs off screen.
##
## The callout is opened by a hover, but it has to survive the pointer travelling from the
## thing it describes into the callout itself - otherwise a keyword could never be read,
## because leaving the orb would dismiss the panel that explains it. So this is an explicit
## phase machine with one grace window rather than a boolean:
##
##   CLOSED      nothing on screen
##   PREVIEWING  a hover opened the callout; the pointer is still on its anchor
##   INSPECTING  the pointer reached the callout or a keyword card, so it is frozen there
##   LOCKED      the player pinned it - a tap, a long press, or a pad's inspect button
##
## Pure: no nodes, no input devices, no timers. `step(delta)` is driven from the owner's
## `_process`, which is what makes a mouse, a finger and a pad behave the same way, and is
## what makes the whole interaction testable headlessly (GDTest/TooltipInspectionStateTest.gd).

#region Enums
enum Phase {
	CLOSED,
	PREVIEWING,
	INSPECTING,
	LOCKED,
}
#endregion

#region Constants
## How long the callout outlives the pointer leaving every surface it owns. This is the
## corridor between the anchor and the callout, and between the callout and a keyword card:
## wide enough to cross at a normal reading pace, short enough that a pointer which really
## left does not leave a panel behind.
const HOVER_GRACE_SEC: float = 0.22
## How long a finger has to rest on an anchor before the callout pins itself. A touch has no
## hover, so this is the only way to reach a keyword without the panel dismissing.
const LONG_PRESS_SEC: float = 0.45
#endregion

#region Public Variables
var phase: Phase = Phase.CLOSED
## True when the callout belongs to a card being dragged rather than to a resting pointer.
## A drag holds the mouse button down, so the pointer can never reach the callout: the panel
## must not freeze, and must not take clicks away from the drop target.
var is_drag: bool = false
## The term whose card is on screen, or "" when no keyword is being read.
var keyword_id: String = ""
## How many definition hops from the hovered skill that term sits at.
var keyword_depth: int = 0
#endregion

#region Private Variables
var _anchor: bool = false
var _callout: bool = false
var _body: bool = false
var _sub_tooltip: bool = false
var _keyword: bool = false
var _keyword_pinned: bool = false
var _grace: float = 0.0
var _keyword_grace: float = 0.0
var _hold: float = 0.0
#endregion


#region Public Methods
## A hover opened the callout. `drag` marks the card-drag preview, which never freezes.
##
## The grace window starts full: a callout that opens with nothing under the pointer any more -
## a drag that ended on the frame it opened, a pointer that left as the panel appeared - still
## gets the same corridor to be reached through.
func open_preview(drag: bool) -> void:
	phase = Phase.PREVIEWING
	is_drag = drag
	_anchor = true
	_callout = false
	_body = false
	_sub_tooltip = false
	_keyword = false
	_keyword_pinned = false
	keyword_id = ""
	keyword_depth = 0
	_grace = HOVER_GRACE_SEC
	_keyword_grace = 0.0
	_hold = 0.0


## The pointer is on (or off) the widget that opened the callout.
func set_anchor_hovered(value: bool) -> void:
	_anchor = value


## The pointer is on (or off) the callout panel itself.
func set_callout_hovered(value: bool) -> void:
	_callout = value


## The pointer is on (or off) the text the callout draws. A linked term is only reachable inside
## those words, so a pointer that is anywhere else is not reading one.
func set_body_hovered(value: bool) -> void:
	_body = value


## Whether the pointer is on those words, as the last report left it. The release path reads the
## same flag, so a test can prove the pointer's own report arrived.
func is_body_hovered() -> bool:
	return _body


## The pointer is on (or off) the keyword card the callout chained.
func set_sub_tooltip_hovered(value: bool) -> void:
	_sub_tooltip = value


## The pointer landed on `id`, a term linked in a body at `depth` hops from the skill. Its card
## follows the pointer: it is only being read while the pointer is on the words that carry it.
func inspect_keyword(id: String, depth: int) -> void:
	_begin_keyword(id, depth, false)


## The player tapped `id`: its card is pinned like the callout, because a finger has no hover to
## hold it open and a tap is the only thing a touchscreen can say.
func pin_keyword(id: String, depth: int) -> void:
	_begin_keyword(id, depth, true)


## The pointer left the linked term. The card stays for the grace window, so travelling
## from the word into the card does not close the card on the way.
func release_keyword() -> void:
	_keyword = false


## Pins the callout until the player dismisses it, which is what a touch or a pad needs:
## neither can hold a pointer on the anchor while reading the panel.
func lock() -> void:
	if phase == Phase.CLOSED:
		return
	phase = Phase.LOCKED
	_anchor = false
	_callout = false
	_sub_tooltip = false
	_hold = 0.0


## A finger went down on an anchor: start counting toward the pin.
func begin_hold() -> void:
	if phase == Phase.CLOSED:
		return
	_hold = LONG_PRESS_SEC


## The finger lifted before the pin matured, so the callout stays a plain preview.
func cancel_hold() -> void:
	_hold = 0.0


## 0..1 through the long press, so a view can show the pin arriving. Nothing is being held
## before the press and nothing is left to count once it matured, so both read as zero.
func hold_progress() -> float:
	if _hold <= 0.0 or LONG_PRESS_SEC <= 0.0:
		return 0.0
	return clampf(1.0 - _hold / LONG_PRESS_SEC, 0.0, 1.0)


## One frame of pointer bookkeeping. Returns true while the callout belongs on screen.
func step(delta: float) -> bool:
	_step_hold(delta)
	if phase == Phase.CLOSED:
		return false
	if phase == Phase.LOCKED:
		_step_keyword(delta)
		return true

	var hovered: bool = _any_surface_hovered()
	if hovered:
		_grace = HOVER_GRACE_SEC
		if _callout or _sub_tooltip:
			phase = Phase.INSPECTING
	else:
		_grace = maxf(0.0, _grace - delta)
		if _grace <= 0.0:
			dismiss()
			return false
	_step_keyword(delta)
	return true


## Drops everything: the callout, the chained card and the pin.
func dismiss() -> void:
	phase = Phase.CLOSED
	is_drag = false
	keyword_id = ""
	keyword_depth = 0
	_anchor = false
	_callout = false
	_body = false
	_sub_tooltip = false
	_keyword = false
	_keyword_pinned = false
	_grace = 0.0
	_keyword_grace = 0.0
	_hold = 0.0


## Whether a callout is on screen right now.
func is_open() -> bool:
	return phase != Phase.CLOSED


## Whether the player pinned the callout, so it ignores the pointer leaving.
func is_locked() -> bool:
	return phase == Phase.LOCKED


## Whether the panels should take the pointer at all. A card drag holds the button down and
## is aimed at a drop target, so nothing may swallow that click.
func wants_interaction() -> bool:
	return phase != Phase.CLOSED and not is_drag
#endregion


#region Private Methods
func _begin_keyword(id: String, depth: int, pinned: bool) -> void:
	var key: String = id.strip_edges()
	if key.is_empty():
		return
	keyword_id = key
	keyword_depth = maxi(0, depth)
	_keyword = true
	_keyword_pinned = pinned
	_keyword_grace = HOVER_GRACE_SEC


func _any_surface_hovered() -> bool:
	return _anchor or _callout or _sub_tooltip or _keyword or _hold > 0.0


# A term's card leaves the moment nothing is holding it: not the word, not the card, and not the
# grace window that covers the walk between the two. The word's own `meta_hover_ended` cannot be
# the only authority - a pointer that leaves the label owes us no event - so the body's own hover
# has the last word, and a tapped card is the one case that outlives both.
func _step_keyword(delta: float) -> void:
	if _keyword_pinned:
		_keyword_grace = HOVER_GRACE_SEC
		return
	if _keyword and not _body and not _sub_tooltip:
		_keyword = false
	if _keyword or _sub_tooltip:
		_keyword_grace = HOVER_GRACE_SEC
		return
	_keyword_grace = maxf(0.0, _keyword_grace - delta)
	if _keyword_grace <= 0.0:
		keyword_id = ""
		keyword_depth = 0


func _step_hold(delta: float) -> void:
	if _hold <= 0.0:
		return
	_hold = maxf(0.0, _hold - delta)
	if _hold <= 0.0 and phase != Phase.CLOSED:
		lock()
#endregion
