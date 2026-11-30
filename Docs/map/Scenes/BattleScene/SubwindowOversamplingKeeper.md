<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/SubwindowOversamplingKeeper.gd` — `class_name SubwindowOversamplingKeeper` extends `Node`

`118` lines · [back to the map](../../../CODEBASE_MAP.md)

> Holds the engine's own subwindows - a hover tooltip, a dropdown menu - at the same glyph density as the window they are drawn inside. None of them is drawn on t…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L32 `HELD_META: String = "subwindow_oversampling_kept"` — Marks a subwindow this keeper has already connected to. Metadata is the one thing that cannot outlive the window it is set on, so a popup freed on hover-out lea…

State:
- L37 `host: Window` — The window whose canvas the subwindows are drawn in. Nothing else is touched.
- L43 `_density: float = 0.0`

Public API:
- L54-55 `held_density() -> float` — The density being held, in atlas pixels per canvas pixel.
- L62-65 `apply(window: Window, density: float) -> void` — Holds every embedded subwindow drawn on `window` at `density` atlas pixels per canvas pixel, including the ones the engine creates later. Re-applying a density…

Private:
- L47-48 `_ready`
- L70-77 `_hold_all`
- L83-91 `_hold`
- L96-101 `_set_density`
- L106-110 `_on_node_added`
- L115-116 `_on_subwindow_size_changed`

Uses: —
Used by: GDTest/DisplayOptionBindingTest.gd, GDTest/SubwindowOversamplingKeeperTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

