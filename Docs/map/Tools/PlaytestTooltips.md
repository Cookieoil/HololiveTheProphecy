<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestTooltips.gd` — `class_name PlaytestTooltips` extends `RefCounted`

`51` lines · [back to the map](../../CODEBASE_MAP.md)

> Reads the hover slab the board draws, for the playtest steps that assert on a tooltip. Extracted from `Tools/PlaytestRunner.gd`: the board paints tooltips in it…

Sections: Public Methods · Private Methods

Public API:
- L12-16 `static overlay(root: Node) -> HudTooltipOverlay` — The board's own tooltip overlay, or null when the scene has none.
- L21-28 `static title(shown: HudTooltipOverlay) -> String` — The first label of the open slab: the title the player just hovered into view, or a phrase that says which part is missing instead of an empty string a caller c…
- L33-37 `static visible_popup(root: Node) -> Window` — An engine popup that is visible right now - the shape a tooltip must NOT take, because a native popup is painted over the board rather than on it.

Private:
- L41-49 `_hud_nodes`

Uses: HudTooltipOverlay
Used by: Tools/PlaytestRunner.gd
Loads: —

