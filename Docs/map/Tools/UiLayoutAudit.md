<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/UiLayoutAudit.gd` — `class_name UiLayoutAudit` extends `RefCounted`

`135` lines · [back to the map](../../CODEBASE_MAP.md)

> Headless layout invariants for a screen at more than one viewport: a button clipped off the screen, two sibling buttons drawn on top of each other, or a label w…

Sections: Public Methods · Private Methods

Constants:
- L11 `TOLERANCE: float = 1.0`
- L12 `MIN_OVERLAP_AREA: float = 4.0`

Public API:
- L16-19 `static clipped_buttons(root: Node, bounds: Rect2) -> PackedStringArray` — Visible buttons whose global rect is not enclosed by `bounds`.
- L23-26 `static overlapping_buttons(root: Node) -> PackedStringArray` — Visible sibling buttons whose global rects overlap.
- L30-33 `static overflowing_labels(root: Node) -> PackedStringArray` — Visible labels that extend past the panel holding them and are neither clipped nor wrapped.

Private:
- L37-50 `_clip_walk`
- L53-68 `_overlap_walk`
- L71-79 `_label_walk`
- L82-92 `_check_label`
- L95-98 `_panel_for`
- L101-108 `_is_shown`
- L111-118 `_skips_wrap_or_clip`
- L121-124 `_is_layout_box`
- L127-128 `_path`
- L131-133 `_rect_text`

Uses: —
Used by: GDTest/UiLayoutResolutionTest.gd
Loads: —

