extends Node
## Measures how sharp the project's UI text is at each canvas scale, and prints the factors
## that decide it.
##
## The portrait-monitor complaint this exists for is not layout: a 1280x720 design frame on a
## 1200 px wide panel is drawn at 0.9375, and Godot 4.7's automatic font oversampling follows
## that canvas scale down, so a 12 px caption is rasterised at 11.25 px and its stems fall below
## one physical pixel. A headless gate cannot see that and a whole-screen snapshot buries it, so
## this mounts a known block of 11-20 px text, draws it at each canvas scale, and reports the
## engine's own `get_oversampling()` next to a metric read off the rendered pixels.
##
## The scale is forced with `Window.content_scale_factor` rather than by resizing the window: a
## window manager is free to ignore a resize request (the CI runner's xvfb does), and the scale
## is the whole point of the measurement. The factor needed is `target / base`, where `base` is
## the scale the window produces on its own, measured once at start-up.
##
## The metric is bright pixels per ink pixel: a glyph's interior stays at full luminance when it
## was rasterised at its own size, and drops into the dark when every stem is anti-aliased
## against the background. `strong/ink` and `soft/ink` say the same thing from the other side
## (an edge either survives as a step above `STRONG_STEP` or dissolves into the `SOFT_STEP`
## band), and `extent` is there to prove the variant did not move the glyph layout.
##
## Every table row is read against the `auto` row of the same scale, so the comparison is always
## two atlases on one surface.
##
## Usage (real renderer, off-screen, deterministic frames):
##   godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . \
##     res://Tools/font_probe.tscn
##
## Add `-- --variant policy` (or `auto`, `x2`, `ovr1`, `ovr2`, `snap`, `msdf`) to measure one
## configuration instead of all of them, `-- --output-dir <path>` to write the crops elsewhere,
## and `-- --window 1200x675` for a single shape (its width over the design width is the scale).
##
## `-- --gate` runs the two-case regression check the CI `project` job runs: the engine's
## automatic density against FontOversampling's on the shape that reported the blur, failing
## unless the policy is clearly crisper. Exit code 0 = every case rendered, produced ink and
## passed the gate; 1 otherwise.

#region Constants
const OUTPUT_DIR: String = "res://reports/font-probe"
const ARG_OUTPUT_DIR: String = "--output-dir"
const ARG_VARIANT: String = "--variant"
const ARG_WINDOW: String = "--window"
## Runs the two-case regression check instead of the whole matrix: the engine's automatic
## density against the shipped policy on the shape that reported the blur. CI runs this one.
const ARG_GATE: String = "--gate"
## The design frame, in canvas pixels: a window or monitor this wide draws the canvas at 1:1.
const DESIGN_WIDTH: float = 1280.0
## The scales a player lands on. 0.9375 is the 1200 px vertical panel this exists for, 0.8 is
## the coarse 1024 px one, 1.0 is the design frame and 1.5 is a 1920 px window.
const CANVAS_SCALES: Array[float] = [0.8, 0.9375, 1.0, 1.5]
const GATE_SCALE: float = 0.9375
## How much crisper than the engine's automatic density the shipped policy has to measure at
## `GATE_SCALE`. Measured 2.09x on Windows and 2.23x measured again on the policy; the floor
## leaves room for a driver that rounds differently while still failing if the policy is
## dropped, capped away or inverted.
const GATE_RATIO: float = 1.5
## The type sizes the game actually draws: a 12 px caption and a 12 px value in the options
## window, a 14 px board label and a 16 px title. Anything above this is large enough that
## resampling hides in the thickness of the stroke.
const LINE_SIZES: Array[int] = [11, 12, 14, 16, 20]
const SAMPLE_TEXT: String = "Wave 2 - Deal 6 Damage 0123456789"
const COLUMN_WIDTH: float = 460.0
const ORIGIN: Vector2 = Vector2(24.0, 96.0)
const LINE_SEPARATION: int = 4
const PANEL_SIZE: Vector2 = Vector2(520.0, 300.0)
const BG_COLOR: Color = Color(0.07, 0.08, 0.11, 1.0)
## How close a pixel has to be to `BG_COLOR` to be the probe panel rather than the frame.
const PANEL_TOLERANCE: float = 0.02
const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)
## A neighbour step above this is an edge that survived rasterisation and drawing.
const STRONG_STEP: float = 0.35
## A neighbour step in this band is what a crisp edge turns into when it is resampled.
const SOFT_STEP: float = 0.12
## Luminance a pixel needs before it counts as part of a glyph.
const INK_LEVEL: float = 0.5
## Luminance of a glyph's interior. Blur moves interior pixels below this, so the fraction of
## ink that stays bright is the size-independent sharpness reading.
const BRIGHT_LEVEL: float = 0.85
const LUM_R: float = 0.2126
const LUM_G: float = 0.7152
const LUM_B: float = 0.0722
## Frames to let a scale change or a font-cache rebuild land before the pixels are read.
const SETTLE_FRAMES: int = 12
## How much bigger the saved crop is than the rendered pixels: nearest-neighbour, so a soft
## glyph stays visibly soft instead of being blurred further by the enlargement.
const CROP_ZOOM: int = 3
const MIN_INK: int = 40
## The supersample factor a text atlas wants on top of the canvas scale: two source pixels per
## physical pixel is what a 2:1 box downsample needs to keep an edge where it was.
const SUPERSAMPLE: float = 2.0
const VARIANT_NAMES: Array[String] = ["auto", "policy", "x2", "ovr2", "ovr1", "snap", "msdf"]
#endregion

#region Private Variables
var _output_abs: String = ""
var _panel: ColorRect
var _theme: Theme = Theme.new()
var _rows: Array[ProbeRow] = []
var _failures: PackedStringArray = PackedStringArray()
# The scale the window draws at with no `content_scale_factor`, measured once in `_ready`.
var _base_scale: float = 1.0
#endregion


## One measured case: the scale that was asked for, what the engine did, and what the pixels
## show.
class ProbeRow extends RefCounted:
	var variant: String = ""
	var target: float = 1.0
	var scale: float = 1.0
	var frame: Vector2i = Vector2i.ZERO
	var oversampling: float = 1.0
	var ink: int = 0
	var bright: int = 0
	var strong: int = 0
	var soft: int = 0
	var peak: float = 0.0
	var strong_per_ink: float = 0.0
	var soft_per_ink: float = 0.0
	var bright_per_ink: float = 0.0
	## Physical size of the ink's bounding box. Glyph layout is what must not move, so this is
	## the number a variant has to match the baseline on before its sharpness counts.
	var extent: Vector2i = Vector2i.ZERO
	var file: String = ""

#region Lifecycle Methods
func _ready() -> void:
	_output_abs = ProjectSettings.globalize_path(_arg(ARG_OUTPUT_DIR, OUTPUT_DIR))
	var err: Error = DirAccess.make_dir_recursive_absolute(_output_abs)
	if err != OK:
		push_error("[font-probe] cannot create %s (%s)" % [_output_abs, error_string(err)])
		get_tree().quit(1)
		return
	_build_sample()
	_base_scale = get_window().get_final_transform().get_scale().x
	await _run()
#endregion

#region Private Methods
func _arg(flag_name: String, fallback: String) -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in range(args.size()):
		if args[i] == flag_name and i + 1 < args.size():
			return args[i + 1]
	return fallback


func _has_arg(flag_name: String) -> bool:
	return OS.get_cmdline_user_args().has(flag_name)


func _scales() -> Array[float]:
	var wanted: String = _arg(ARG_WINDOW, "")
	if wanted.is_empty():
		return CANVAS_SCALES
	var parts: PackedStringArray = wanted.split("x")
	if parts.size() != 2:
		return CANVAS_SCALES
	return [maxf(parts[0].to_float() / DESIGN_WIDTH, 0.05)]


func _variants() -> Array[String]:
	var wanted: String = _arg(ARG_VARIANT, "")
	if wanted.is_empty():
		return VARIANT_NAMES
	return [wanted]


func _build_sample() -> void:
	_panel = ColorRect.new()
	_panel.color = BG_COLOR
	_panel.position = ORIGIN
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.theme = _theme
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", LINE_SEPARATION)
	column.position = Vector2(12.0, 12.0)
	column.custom_minimum_size = Vector2(COLUMN_WIDTH, 0.0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	for size: int in LINE_SIZES:
		var label := Label.new()
		label.text = "%d px  %s" % [size, SAMPLE_TEXT]
		label.add_theme_font_size_override("font_size", size)
		label.add_theme_color_override("font_color", TEXT_COLOR)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)


func _run() -> void:
	if _has_arg(ARG_GATE):
		await _run_gate()
		return
	for variant: String in _variants():
		_apply_variant(variant)
		for scale: float in _scales():
			var row: ProbeRow = await _measure_case(variant, scale)
			if row != null:
				_rows.append(row)
	_report()
	_finish()


func _run_gate() -> void:
	for variant: String in ["auto", "policy"]:
		_apply_variant(variant)
		var row: ProbeRow = await _measure_case(variant, GATE_SCALE)
		if row != null:
			_rows.append(row)
	if _gate_ratio() < GATE_RATIO:
		_fail("policy is only %.3fx the automatic density at scale %.4f (floor %.2fx)" % [
			_gate_ratio(), GATE_SCALE, GATE_RATIO
		])
	_report()
	_finish()


func _gate_ratio() -> float:
	var automatic: ProbeRow = _auto_at(GATE_SCALE)
	var policy: ProbeRow = _policy_at(GATE_SCALE)
	if automatic == null or policy == null or automatic.bright_per_ink <= 0.0:
		return 0.0
	return policy.bright_per_ink / automatic.bright_per_ink


func _apply_variant(variant: String) -> void:
	var root: Window = get_window()
	root.snap_2d_transforms_to_pixel = false
	root.snap_2d_vertices_to_pixel = false
	_theme.default_font = null
	match variant:
		"snap":
			root.snap_2d_transforms_to_pixel = true
			root.snap_2d_vertices_to_pixel = true
		"msdf":
			_theme.default_font = _msdf_font()


# The oversampling a variant asks for, given the scale the canvas is really drawn at. Zero
# hands the choice back to the engine, which is the `auto` baseline.
func _override_for(variant: String, scale: float) -> float:
	match variant:
		"policy":
			return FontOversampling.for_scale(scale)
		"x2":
			return clampf(scale * SUPERSAMPLE, 1.0, 8.0)
		"ovr1":
			return 1.0
		"ovr2":
			return 2.0
	return 0.0


func _msdf_font() -> Font:
	var base: Font = ThemeDB.fallback_font
	if base == null:
		return null
	var copy: FontFile = base.duplicate() as FontFile
	if copy == null:
		return base
	copy.multichannel_signed_distance_field = true
	copy.msdf_pixel_range = 8
	copy.msdf_size = 48
	return copy
#endregion

#region Measurement
func _measure_case(variant: String, target: float) -> ProbeRow:
	var window: Window = get_window()
	window.content_scale_factor = clampf(target / maxf(_base_scale, 0.05), 0.05, 8.0)
	window.oversampling_override = 0.0
	await _settle()
	var scale: float = window.get_final_transform().get_scale().x
	window.oversampling_override = _override_for(variant, scale)
	await _settle()
	scale = window.get_final_transform().get_scale().x
	if absf(scale - target) > 0.02 * target:
		_fail("%s: asked for scale %.4f, the window drew at %.4f" % [variant, target, scale])
		return null
	var image: Image = window.get_texture().get_image()
	if image == null:
		_fail("%s @ %.4f: no image" % [variant, scale])
		return null
	var crop: Rect2i = _panel_rect(image)
	if crop.size.x < 8 or crop.size.y < 8:
		_fail("%s @ %.4f: the panel is not in the frame" % [variant, scale])
		return null
	var region: Image = image.get_region(crop)
	var row := ProbeRow.new()
	row.variant = variant
	row.target = target
	row.scale = scale
	row.frame = image.get_size()
	row.oversampling = window.get_oversampling()
	_fill_metric(region, row)
	if row.ink < MIN_INK:
		_fail("%s @ %.4f: only %d ink pixels (frame %s, crop %s)" % [
			variant, scale, row.ink, _size_text(row.frame), _size_text(crop.size)
		])
		return null
	row.file = _save_crop(region, variant, target)
	print(_line(row))
	return row


# The panel is a known flat colour and nothing else in the probe frame uses it, so the pixels
# themselves say where it landed - including inside the letterbox a sub-1.0 canvas leaves.
func _panel_rect(image: Image) -> Rect2i:
	var bounds: Rect2i = _scan_panel(image, 4)
	if bounds.size.x < 8 or bounds.size.y < 8:
		return Rect2i()
	return _scan_panel(image, 1, bounds.grow(4))


func _scan_panel(image: Image, step: int, within: Rect2i = Rect2i()) -> Rect2i:
	var area: Rect2i = Rect2i(Vector2i.ZERO, image.get_size())
	if within.size.x > 0 and within.size.y > 0:
		area = within.intersection(area)
	var found: bool = false
	var min_x: int = image.get_width()
	var min_y: int = image.get_height()
	var max_x: int = -1
	var max_y: int = -1
	var y: int = area.position.y
	while y < area.end.y:
		var x: int = area.position.x
		while x < area.end.x:
			if _is_panel_color(image.get_pixel(x, y)):
				found = true
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
			x += step
		y += step
	if not found:
		return Rect2i()
	return Rect2i(Vector2i(min_x, min_y), Vector2i(max_x - min_x + 1, max_y - min_y + 1))


func _is_panel_color(color: Color) -> bool:
	return (
		absf(color.r - BG_COLOR.r) < PANEL_TOLERANCE
		and absf(color.g - BG_COLOR.g) < PANEL_TOLERANCE
		and absf(color.b - BG_COLOR.b) < PANEL_TOLERANCE
	)


func _fill_metric(image: Image, row: ProbeRow) -> void:
	var min_x: int = image.get_width()
	var min_y: int = image.get_height()
	var max_x: int = -1
	var max_y: int = -1
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			var lum: float = _visit(image, x, y, row)
			if lum <= INK_LEVEL:
				continue
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
	row.extent = Vector2i(maxi(max_x - min_x + 1, 0), maxi(max_y - min_y + 1, 0))
	var ink: float = maxf(float(row.ink), 1.0)
	row.strong_per_ink = snappedf(float(row.strong) / ink, 0.0001)
	row.soft_per_ink = snappedf(float(row.soft) / ink, 0.0001)
	row.bright_per_ink = snappedf(float(row.bright) / ink, 0.0001)


func _visit(image: Image, x: int, y: int, row: ProbeRow) -> float:
	var lum: float = _luminance(image.get_pixel(x, y))
	if lum > INK_LEVEL:
		row.ink += 1
	if lum > BRIGHT_LEVEL:
		row.bright += 1
	if x + 1 < image.get_width():
		_tally(absf(lum - _luminance(image.get_pixel(x + 1, y))), row)
	if y + 1 < image.get_height():
		_tally(absf(lum - _luminance(image.get_pixel(x, y + 1))), row)
	return lum


func _tally(step: float, row: ProbeRow) -> void:
	row.peak = maxf(row.peak, step)
	if step >= STRONG_STEP:
		row.strong += 1
	elif step >= SOFT_STEP:
		row.soft += 1


func _luminance(color: Color) -> float:
	return color.r * LUM_R + color.g * LUM_G + color.b * LUM_B


func _save_crop(region: Image, variant: String, target: float) -> String:
	var zoomed: Image = region.duplicate() as Image
	zoomed.resize(
		region.get_width() * CROP_ZOOM, region.get_height() * CROP_ZOOM, Image.INTERPOLATE_NEAREST
	)
	var file_name: String = "%s_%s.png" % [variant, _scale_text(target)]
	var path: String = _output_abs.path_join(file_name)
	var err: Error = zoomed.save_png(path)
	if err != OK:
		_fail("%s: save_png failed (%s)" % [file_name, error_string(err)])
		return ""
	return file_name


func _line(row: ProbeRow) -> String:
	return "[font-probe] %-9s scale=%.4f frame=%-9s oversampling=%.4f extent=%s bright/ink=%.4f soft/ink=%.4f strong/ink=%.4f" % [
		row.variant,
		row.scale,
		_size_text(row.frame),
		row.oversampling,
		_size_text(row.extent),
		row.bright_per_ink,
		row.soft_per_ink,
		row.strong_per_ink,
	]


func _size_text(size: Vector2i) -> String:
	return "%dx%d" % [size.x, size.y]


func _scale_text(scale: float) -> String:
	return "%.4fx" % scale


func _report() -> void:
	print("[font-probe] %d case(s), crops in %s" % [_rows.size(), _output_abs])
	for row: ProbeRow in _rows:
		var base: ProbeRow = _auto_at(row.target)
		if row.variant == "auto" or base == null or base.bright_per_ink <= 0.0:
			continue
		print("[font-probe] %-9s scale=%.4f bright/ink %.3fx  soft/ink %.3fx  layout %.3fx" % [
			row.variant,
			row.scale,
			row.bright_per_ink / base.bright_per_ink,
			row.soft_per_ink / maxf(base.soft_per_ink, 0.0001),
			float(row.extent.x) / maxf(float(base.extent.x), 1.0),
		])
	if not _failures.is_empty():
		print("[font-probe] FAILED: %d problem(s)" % _failures.size())
		for message: String in _failures:
			print("[font-probe]   ", message)


func _auto_at(target: float) -> ProbeRow:
	return _row_at("auto", target)


func _policy_at(target: float) -> ProbeRow:
	return _row_at("policy", target)


func _row_at(variant: String, target: float) -> ProbeRow:
	for row: ProbeRow in _rows:
		if row.variant == variant and is_equal_approx(row.target, target):
			return row
	return null


func _settle() -> void:
	for i: int in range(SETTLE_FRAMES):
		await RenderingServer.frame_post_draw


func _fail(message: String) -> void:
	_failures.append(message)
	push_error("[font-probe] %s" % message)


func _finish() -> void:
	get_tree().quit(0 if _failures.is_empty() else 1)
#endregion
