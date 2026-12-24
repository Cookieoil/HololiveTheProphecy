<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardFace.gd` — `class_name CardFace` extends `RefCounted`

`210` lines · [back to the map](../../../CODEBASE_MAP.md)

> The drawn half of a card: one frame, one value line, one star row, one parity word - drawn the same way wherever a card is shown. The face is the `Bounds/HoverV…

Sections: Constants · Public Methods · Private Methods

Constants:
- L19 `SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"` — Where the face comes from, and the nodes inside it. Stable names, so the painter and the scene can never disagree about what a face is made of.
- L20 `FACE_PATH: String = "Bounds/HoverVisual"`
- L21 `HOLDER_PATH: String = "Bounds"`
- L22 `MERGE_GLOW_PATH: String = "MergeGlow"`
- L23 `ICON_ROW_PATH: String = "Margin/VBox/IconRow"`
- L24 `VALUE_LABEL_PATH: String = "Margin/VBox/ValueLabel"`
- L29 `FRAME_BG_COLOR: Color = Color(0.16, 0.18, 0.22, 0.96)` — Every card wears the same frame, whatever it has been through. Merging used to repaint the frame (gilded for a merge, cyan for a free-play card), which made a m…
- L30 `FRAME_BORDER_COLOR: Color = Color(0.75, 0.78, 0.85, 1.0)`
- L31 `FRAME_BORDER_WIDTH: int = 2`
- L32 `FRAME_CORNER_RADIUS: int = 6`
- L35 `VALUE_SUFFIX_PLAIN: String = "V"` — The value line a face draws: the card's value and how far it has been merged.
- L36 `VALUE_SUFFIX_MERGED: String = "MV"`
- L37 `VALUE_SUFFIX_DOUBLE: String = "DMV"`
- L39 `TAG_ODD: String = "ODD"` — The parity word a face draws, in the two colours the board uses for the rule.
- L40 `TAG_EVEN: String = "EVEN"`
- L41 `TAG_ODD_COLOR: Color = Color(0.6, 0.8, 1.0)`
- L42 `TAG_EVEN_COLOR: Color = Color(1.0, 0.6, 0.8)`
- L43 `TAG_FONT_SIZE: int = 11`
- L44 `STAR_TEXT_FILLED: String = "★"`
- L45 `STAR_TEXT_EMPTY: String = "☆"`
- L46 `STAR_COLOR: Color = Color(1.0, 0.85, 0.3)`
- L47 `STAR_FONT_SIZE: int = 12`

Public API:
- L57-71 `static build_face(p_card: Card) -> Control` — A read-only face for `p_card`, exactly as it rests in hand. The subtree is taken from the scene the hand draws, the offscreen rig is left behind, and every chil…
- L77-83 `static paint_face(face: Control, p_card: Card) -> void` — Republishes one face from its model: the value line, the gold stars and the parity word.
- L87-99 `static face_style() -> StyleBoxFlat` — The frame every card face wears, from one set of numbers.
- L103-109 `static value_text(p_card: Card) -> String` — The value line a face draws, e.g. `"6 MV"`.
- L113-119 `static star_text(p_card: Card) -> String` — The star row a face draws: one gold star per merge level out of three.
- L123-124 `static parity_text(p_card: Card) -> String` — The parity word a face draws: the rule the card's value is read against.
- L128-129 `static parity_color(p_card: Card) -> Color` — The colour that parity word is drawn in.
- L135-141 `static set_passthrough(control: Control) -> void` — Makes a control and everything under it blind to the pointer, so a face drawn inside a widget never steals the press from the widget that owns the handler.
- L149-158 `static set_hoverable(control: Control) -> void` — The same face, except the face itself keeps the pointer, so a tile in a list can own a hover of its own. `PASS` rather than `STOP` on purpose: the children igno…
- L164-167 `static centre_pivot(control: Control) -> void` — Puts the transform origin in the middle of the control, so a hover scales a face out from its own centre instead of pushing it up or sideways out of its slot.

Private:
- L173-187 `_detached_face`
- L190-207 `_build_icons`

Uses: Card, CardSurfaceRig
Used by: GDTest/PileViewerPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/PileViewerPopup.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: res://Scenes/Cards/CardUI.tscn

