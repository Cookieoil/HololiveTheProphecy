<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardSurfaceRig.gd` — `class_name CardSurfaceRig` extends `RefCounted`

`141` lines · [back to the map](../../../CODEBASE_MAP.md)

> The offscreen half of a fake-3D card: a SubViewport holding one card face, and the perspective quad that samples it through res://Shaders/FakeCard3D.gdshader. B…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L21 `CARD_SIZE: Vector2 = Vector2(100, 145)`
- L22 `CARD_PADDING: Vector2 = Vector2(20, 20)`
- L25 `QUAD_SIZE: Vector2 = Vector2(140, 185)` — Padded quad (and matching SubViewport design size) in logical pixels. The padding is what keeps a strongly tilted card's near corners inside the surface instead…
- L26 `CORNER_RADIUS: float = 6.0`
- L30 `DENSITY_MIN: float = 0.5` — Band the surface density is clamped to. Below the floor the face throws away texels the frame cannot get back; above the ceiling one card costs more video memor…
- L31 `DENSITY_MAX: float = 4.0`
- L34 `RESTING_SWEEP: float = -3.0` — The hand-space band value and the gleam value that mean "no light at all": a built card starts dry, and the deal is the only thing that ever lights it.
- L35 `RESTING_SHEEN: float = -1.0`
- L36 `SHADER: Shader`

State:
- L41 `surface: SubViewport` — The offscreen face.
- L44 `quad: TextureRect` — The padded quad that shows the surface through the warp, positioned at -CARD_PADDING so the face lines up with the slot the card is laid out in.
- L46 `material: ShaderMaterial` — The per-card warp material. One per card: a shared one would tilt every card in hand at once.
- L50 `_host: Control`
- L51 `_multiplier: float = 1.0`

Public API:
- L58-105 `build(host: Control, face: Control, draw_back: bool = true) -> void` — Builds the surface, the quad and the material under `host`, and moves `face` into the surface. `draw_back` is false for the merge plates, which fold edge on bef…
- L110-111 `static density_for(oversampling: float) -> float` — The density a card face is rendered at, given the canvas oversampling the window reports.
- L116-118 `set_multiplier(multiplier: float) -> void` — Asks for the surface to be rendered at `multiplier` times the canvas density: 1.0 while the card rests, more only where an animation warps it far enough to need…
- L124-129 `apply_density() -> void` — Re-reads the canvas density and sizes the surface for it. Called by `set_multiplier()` and by the node that owns the rig from the viewport's own `size_changed`,…

Private:
- L133-139 `_oversampling`

Uses: —
Used by: GDTest/CardDrawAnimationTest.gd, Scenes/Cards/CardFace.gd, Scenes/Cards/CardUI.gd, Scenes/Cards/ForgePlate.gd
Loads: res://Shaders/FakeCard3D.gdshader

