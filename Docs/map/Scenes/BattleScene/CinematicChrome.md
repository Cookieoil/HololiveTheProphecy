<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/CinematicChrome.gd` — `class_name CinematicChrome` extends `RefCounted`

`90` lines · [back to the map](../../../CODEBASE_MAP.md)

> The scene's combat chrome - the top bar, the card hand, the Moxie rails, the debug button - stepped back while the cinema frame is closed over the picture, so a…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L19 `FADE_START: float = 0.08` — How far the frame has to close before the chrome begins to step back. Low enough that the first frames of a cut already soften it, high enough that the idle swa…
- L23 `FADE_END: float = 0.55` — The frame depth at which the chrome is gone entirely. Every cut closes well past it - the shallowest is a self-buff at 0.74 - and the follow tier never closes t…

State:
- L28 `_controls: Array[CanvasItem] = []`
- L29 `_alpha: float = 1.0`
- L30 `_enabled: bool = true`

Public API:
- L38-42 `bind(controls: Array[CanvasItem]) -> void` — Binds the controls this fades. A duplicate or a freed node is skipped, so the same scene resolved twice can never double-write.
- L48-51 `apply(frame: float) -> void` — Steps the chrome back by how far the frame is closed. Writes nothing when the value has not changed, so a resting board costs no property set at all.
- L55-56 `is_enabled() -> bool` — Whether the chrome is still fading with the frame.
- L61-66 `set_enabled(enabled: bool) -> void` — Hands the chrome back to whoever owns the screen next, opaque, and stops writing to it.
- L70-71 `restore() -> void` — Puts the chrome back to fully opaque on this frame.
- L75-76 `alpha() -> float` — The alpha the chrome was last given, 1.0 at rest.

Private:
- L82-88 `_write`

Uses: —
Used by: GDTest/CinematicChromeTest.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

