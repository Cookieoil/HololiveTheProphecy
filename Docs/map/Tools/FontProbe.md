<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/FontProbe.gd` extends `Node`

`478` lines · [back to the map](../../CODEBASE_MAP.md)

> Measures how sharp the project's UI text is at each canvas scale, and prints the factors that decide it. The portrait-monitor complaint this exists for is not l…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods · Measurement
- L108 `class ProbeRow extends RefCounted` (members are not indexed)

Constants:
- L40 `OUTPUT_DIR: String = "res://reports/font-probe"`
- L41 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L42 `ARG_VARIANT: String = "--variant"`
- L43 `ARG_WINDOW: String = "--window"`
- L46 `ARG_GATE: String = "--gate"` — Runs the two-case regression check instead of the whole matrix: the engine's automatic density against the shipped policy on the shape that reported the blur. C…
- L48 `DESIGN_WIDTH: float = 1280.0` — The design frame, in canvas pixels: a window or monitor this wide draws the canvas at 1:1.
- L51 `CANVAS_SCALES: Array[float] = [0.8, 0.9375, 1.0, 1.5]` — The scales a player lands on. 0.9375 is the 1200 px vertical panel this exists for, 0.8 is the coarse 1024 px one, 1.0 is the design frame and 1.5 is a 1920 px…
- L52 `GATE_SCALE: float = 0.9375`
- L57 `GATE_RATIO: float = 1.5` — How much crisper than the engine's automatic density the shipped policy has to measure at `GATE_SCALE`. Measured 2.09x on Windows and 2.23x measured again on th…
- L61 `LINE_SIZES: Array[int] = [11, 12, 14, 16, 20]` — The type sizes the game actually draws: a 12 px caption and a 12 px value in the options window, a 14 px board label and a 16 px title. Anything above this is l…
- L62 `SAMPLE_TEXT: String = "Wave 2 - Deal 6 Damage 0123456789"`
- L63 `COLUMN_WIDTH: float = 460.0`
- L64 `ORIGIN: Vector2 = Vector2(24.0, 96.0)`
- L65 `LINE_SEPARATION: int = 4`
- L66 `PANEL_SIZE: Vector2 = Vector2(520.0, 300.0)`
- L67 `BG_COLOR: Color = Color(0.07, 0.08, 0.11, 1.0)`
- L69 `PANEL_TOLERANCE: float = 0.02` — How close a pixel has to be to `BG_COLOR` to be the probe panel rather than the frame.
- L70 `TEXT_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L72 `STRONG_STEP: float = 0.35` — A neighbour step above this is an edge that survived rasterisation and drawing.
- L74 `SOFT_STEP: float = 0.12` — A neighbour step in this band is what a crisp edge turns into when it is resampled.
- L76 `INK_LEVEL: float = 0.5` — Luminance a pixel needs before it counts as part of a glyph.
- L79 `BRIGHT_LEVEL: float = 0.85` — Luminance of a glyph's interior. Blur moves interior pixels below this, so the fraction of ink that stays bright is the size-independent sharpness reading.
- L80 `LUM_R: float = 0.2126`
- L81 `LUM_G: float = 0.7152`
- L82 `LUM_B: float = 0.0722`
- L84 `SETTLE_FRAMES: int = 12` — Frames to let a scale change or a font-cache rebuild land before the pixels are read.
- L87 `CROP_ZOOM: int = 3` — How much bigger the saved crop is than the rendered pixels: nearest-neighbour, so a soft glyph stays visibly soft instead of being blurred further by the enlarg…
- L88 `MIN_INK: int = 40`
- L91 `SUPERSAMPLE: float = 2.0` — The supersample factor a text atlas wants on top of the canvas scale: two source pixels per physical pixel is what a 2:1 box downsample needs to keep an edge wh…
- L92 `VARIANT_NAMES: Array[String]`

State:
- L96 `_output_abs: String = ""`
- L97 `_panel: ColorRect`
- L98 `_theme: Theme = Theme.new()`
- L99 `_rows: Array[ProbeRow] = []`
- L100 `_failures: PackedStringArray = PackedStringArray()`
- L102 `_base_scale: float = 1.0`

Private:
- L128-135 `_ready`
- L139-144 `_arg`
- L147-148 `_has_arg`
- L151-158 `_scales`
- L161-165 `_variants`
- L168-188 `_build_sample`
- L191-202 `_run`
- L205-216 `_run_gate`
- L219-224 `_gate_ratio`
- L227-237 `_apply_variant`
- L242-252 `_override_for`
- L255-265 `_msdf_font`
- L269-304 `_measure_case`
- L309-313 `_panel_rect`
- L316-339 `_scan_panel`
- L342-347 `_is_panel_color`
- L350-368 `_fill_metric`
- L371-381 `_visit`
- L384-389 `_tally`
- L392-393 `_luminance`
- L396-407 `_save_crop`
- L410-420 `_line`
- L423-424 `_size_text`
- L427-428 `_scale_text`
- L431-447 `_report`
- L450-451 `_auto_at`
- L454-455 `_policy_at`
- L458-462 `_row_at`
- L465-467 `_settle`
- L470-472 `_fail`
- L475-476 `_finish`

Uses: FontOversampling, ReportsDir
Used by: —
Loads: res://reports/font-probe

