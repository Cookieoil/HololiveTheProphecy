<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/TooltipInspectionState.gd` — `class_name TooltipInspectionState` extends `RefCounted`

`256` lines · [back to the map](../../../CODEBASE_MAP.md)

> What an open skill callout is doing, and when it belongs off screen. The callout is opened by a hover, but it has to survive the pointer travelling from the thi…

Sections: Enums · Constants · Public Variables · Private Variables · Public Methods · Private Methods
- L20-25 `enum Phase` = CLOSED, PREVIEWING, INSPECTING, LOCKED

Constants:
- L33 `HOVER_GRACE_SEC: float = 0.22` — How long the callout outlives the pointer leaving every surface it owns. This is the corridor between the anchor and the callout, and between the callout and a…
- L36 `LONG_PRESS_SEC: float = 0.45` — How long a finger has to rest on an anchor before the callout pins itself. A touch has no hover, so this is the only way to reach a keyword without the panel di…

State:
- L40 `phase: Phase = Phase.CLOSED`
- L44 `is_drag: bool = false` — True when the callout belongs to a card being dragged rather than to a resting pointer. A drag holds the mouse button down, so the pointer can never reach the c…
- L46 `keyword_id: String = ""` — The term whose card is on screen, or "" when no keyword is being read.
- L48 `keyword_depth: int = 0` — How many definition hops from the hovered skill that term sits at.
- L52 `_anchor: bool = false`
- L53 `_callout: bool = false`
- L54 `_body: bool = false`
- L55 `_sub_tooltip: bool = false`
- L56 `_keyword: bool = false`
- L57 `_keyword_pinned: bool = false`
- L58 `_grace: float = 0.0`
- L59 `_keyword_grace: float = 0.0`
- L60 `_hold: float = 0.0`

Public API:
- L70-83 `open_preview(drag: bool) -> void` — A hover opened the callout. `drag` marks the card-drag preview, which never freezes. The grace window starts full: a callout that opens with nothing under the p…
- L87-88 `set_anchor_hovered(value: bool) -> void` — The pointer is on (or off) the widget that opened the callout.
- L92-93 `set_callout_hovered(value: bool) -> void` — The pointer is on (or off) the callout panel itself.
- L98-99 `set_body_hovered(value: bool) -> void` — The pointer is on (or off) the text the callout draws. A linked term is only reachable inside those words, so a pointer that is anywhere else is not reading one…
- L103-104 `set_sub_tooltip_hovered(value: bool) -> void` — The pointer is on (or off) the keyword card the callout chained.
- L109-110 `inspect_keyword(id: String, depth: int) -> void` — The pointer landed on `id`, a term linked in a body at `depth` hops from the skill. Its card follows the pointer: it is only being read while the pointer is on…
- L115-116 `pin_keyword(id: String, depth: int) -> void` — The player tapped `id`: its card is pinned like the callout, because a finger has no hover to hold it open and a tap is the only thing a touchscreen can say.
- L121-122 `release_keyword() -> void` — The pointer left the linked term. The card stays for the grace window, so travelling from the word into the card does not close the card on the way.
- L127-134 `lock() -> void` — Pins the callout until the player dismisses it, which is what a touch or a pad needs: neither can hold a pointer on the anchor while reading the panel.
- L138-141 `begin_hold() -> void` — A finger went down on an anchor: start counting toward the pin.
- L145-146 `cancel_hold() -> void` — The finger lifted before the pin matured, so the callout stays a plain preview.
- L151-154 `hold_progress() -> float` — 0..1 through the long press, so a view can show the pin arriving. Nothing is being held before the press and nothing is left to count once it matured, so both r…
- L158-177 `step(delta: float) -> bool` — One frame of pointer bookkeeping. Returns true while the callout belongs on screen.
- L181-194 `dismiss() -> void` — Drops everything: the callout, the chained card and the pin.
- L198-199 `is_open() -> bool` — Whether a callout is on screen right now.
- L203-204 `is_locked() -> bool` — Whether the player pinned the callout, so it ignores the pointer leaving.
- L209-210 `wants_interaction() -> bool` — Whether the panels should take the pointer at all. A card drag holds the button down and is aimed at a drop target, so nothing may swallow that click.

Private:
- L215-223 `_begin_keyword`
- L226-227 `_any_surface_hovered`
- L234-246 `_step_keyword`
- L249-254 `_step_hold`

Uses: —
Used by: GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TooltipInspectionStateTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

