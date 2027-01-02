<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/ItemShape.gd` — `class_name ItemShape` extends `RefCounted`

`121` lines · [back to the map](../../../CODEBASE_MAP.md)

> The cells of the inventory grid an item occupies, as offsets from its top-left cell. A shape is normalised: the cells always start at (0, 0), are deduplicated a…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L12 `FILLED: String = "X"` — The character that marks an occupied cell in an authored row. Anything else is a gap.
- L14 `EMPTY: String = "."` — The character a normalised row prints for a gap.

State:
- L19 `cells: Array[Vector2i] = []` — The occupied cells, normalised to start at (0, 0) and sorted top-left first.

Public API:
- L29-36 `static from_rows(rows: Array) -> ItemShape` — Builds a shape from authored rows: `["XX", ".X"]` is an L of three cells.
- L40-45 `static from_rect(shape_width: int, shape_height: int) -> ItemShape` — A full rectangle, for a shape declared as two numbers.
- L49-63 `static normalize(source: Array[Vector2i]) -> Array[Vector2i]` — Shifts, deduplicates and sorts a cell list, so every shape is stored the one same way.
- L67-73 `bounds() -> Vector2i` — How wide and how tall the shape is, in cells.
- L77-78 `area() -> int` — How many cells the shape covers.
- L83-90 `rotated(turns: int) -> ItemShape` — The same shape turned `turns` quarter turns clockwise. A negative count turns anticlockwise, so a left-rotate is one anticlockwise turn rather than three clockw…
- L94-95 `has_cell(cell: Vector2i) -> bool` — True when `cell` is part of the shape.
- L99-107 `to_rows() -> PackedStringArray` — The authored form: one string per row, `X` for a cell and `.` for a gap.
- L111-112 `is_valid() -> bool` — True when the shape covers at least one cell. A shape with none can never be placed.

Private:
- L23-24 `_init`
- L116-119 `_sorts_before`

Uses: —
Used by: Core/Inventory/ItemDefinition.gd, Core/Inventory/PlacedItem.gd, GDTest/GridInventoryTest.gd, GDTest/ItemShapeIconTest.gd, Tools/ItemRules.gd
Loads: —

