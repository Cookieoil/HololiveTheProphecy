<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HoverPopCurve.gd` — `class_name HoverPopCurve` extends `RefCounted`

`82` lines · [back to the map](../../../CODEBASE_MAP.md)

> The one hover pop the Moxie orb and the clickable top-bar items share: the first phase snaps most of the growth in a few frames, the second glides the rest of t…

Sections: Constants · Public Methods

Constants:
- L13 `SNAP_DURATION: float = 0.045` — Phase 1 covers SNAP_SHARE of the growth in SNAP_DURATION seconds.
- L14 `SNAP_SHARE: float = 0.75`
- L16 `SETTLE_DURATION: float = 0.22` — Phase 2 glides the remaining share over SETTLE_DURATION seconds.
- L18 `EXIT_DURATION: float = 0.14` — A pointer leaving eases the whole growth away over EXIT_DURATION seconds.
- L20 `PRESS_DURATION: float = 0.06` — The orb's press dip and its ease back are timed here so the orb's hover is one clock.
- L22 `ICON_HOVER_SCALE: float = 1.10` — The scale a hovered top-bar widget wears; the orb's own scales live in MoxieOrbUI.

Public API:
- L31-41 `static sample(t: float) -> float` — Growth fraction, 0..1, `t` seconds into a hover: a fast snap to SNAP_SHARE, then a slow glide to 1.0.
- L51-80 `static tween_control(target: Control, lit: bool, hover_scale: float, hover_tint: Color, tint_property: String, existing: Tween, instant: bool = false) -> Tween` — Pops a widget up and tints it (`hover_tint` on `tint_property`), or settles it back down and clears the tint, replacing `existing`; `instant` and reduced motion…

Uses: AccessibilityProfile
Used by: GDTest/TopBarHoverPopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/HUD/MoxieOrbUI.gd
Loads: —

