<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/ForgePlate.gd` — `class_name ForgePlate` extends `Control`

`109` lines · [back to the map](../../../CODEBASE_MAP.md)

> One of the two cards in a merge, drawn as a real fake-3D quad. A merge has to show two cards banking and folding into each other, so a flat copy of a card face…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Signal Handlers

Constants:
- L18 `CARD_SIZE: Vector2 = CardSurfaceRig.CARD_SIZE` — The face's layout, borrowed from the rig that composites it (Scenes/Cards/CardSurfaceRig.gd).
- L19 `CARD_PADDING: Vector2 = CardSurfaceRig.CARD_PADDING`
- L20 `QUAD_SIZE: Vector2 = CardSurfaceRig.QUAD_SIZE`

State:
- L24 `_rig: CardSurfaceRig`

Public API:
- L61-68 `setup(face: Control) -> void` — Builds the warp around a flat copy of one card's face. The face is reparented into the offscreen surface, so the caller must not keep using the node it passes i…
- L73-74 `set_centre(target_centre: Vector2) -> void` — Puts this card's centre at `target_centre` in viewport coordinates, whatever size the card is currently drawn at.
- L80-81 `centre() -> Vector2` — Where this card's centre is on screen, whatever size it is drawn at. With no pivot the card is scaled about its drawn corner, so the centre sits half a card awa…
- L85-89 `set_tilt(yaw: float, pitch: float) -> void` — Banks and folds the card in fake 3D, the same way a card being dealt does.
- L93-100 `tilt() -> Vector2` — How far the card is banked and folded right now, in degrees.

Private:
- L28-37 `_init`
- L40-46 `_ready`
- L49-51 `_exit_tree`
- L105-107 `_on_viewport_resized`

Uses: CardSurfaceRig
Used by: GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, Scenes/Cards/CardAnimator.gd, Scenes/Cards/CardUI.gd, Scenes/Cards/HandBar.gd
Loads: —

