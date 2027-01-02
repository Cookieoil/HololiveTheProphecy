class_name HudTooltipTest
extends GdUnitTestSuite
## Locks the top-bar hover tooltips (HudTooltip) and the slab they are drawn on (the
## project theme in UiTheme.tres, which also carries the interface's font chain).
##
## Every icon in the bar is the same placeholder logo, so each stat and each icon-only
## action button describes itself in a tooltip instead of printing a word on the button.
## HudTooltip builds the content and `HudTooltipOverlay` draws it, painting the project theme's
## `TooltipPanel` panel behind it. Left as the built-in theme that panel is 50% black with 8 px
## horizontal and 2 px vertical content margins, so the slab would sit on a dark band that leaks
## past its outline - worse on the sides than on the top and bottom. The project theme replaces
## that panel with the debug menu's chrome, which is what these tests protect: same palette,
## square, evenly padded and never expanded.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"
const SCRIPT_PATH: String = "res://Scenes/HUD/HudTooltip.gd"
const THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"
## The General page's two records, pointed at a folder this suite never creates: the loader
## reads a missing file as the shipped defaults, so the pace or language stored on the machine
## running the gate is never applied to a battle these tests mount.
const GENERAL_DIR: String = "user://_hud_tooltip_general"
## Project setting that puts the theme in charge of the engine's tooltip popup.
const THEME_SETTING: String = "gui/theme/custom"
## Project setting for how long a hover has to last before the tooltip appears.
const TOOLTIP_DELAY_SETTING: String = "gui/timers/tooltip_delay_sec"
## Theme type and item the engine's tooltip popup asks for its background.
const THEME_TYPE: String = "TooltipPanel"
const THEME_ITEM: String = "panel"
## Most characters one line of a hover tooltip may hold: a 48-char line is about as wide as the
## slab draws at the body font size before `HudTooltip` wraps it.
const TOOLTIP_LINE_MAX_CHARS: int = 48
## Most characters a whole tooltip body may hold, so a hover cannot become a paragraph.
const TOOLTIP_BODY_MAX_CHARS: int = 120
## One body the interface font draws past `HudTooltip.MAX_LINE_WIDTH`, and one it draws well under
## it while running past the 48-character budget. A character count wraps the second and leaves the
## first as a banner, which is why the renderer measures the rendered width instead.
const WIDE_LINE: String = "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"
const NARROW_LINE: String = "iiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii"
## The slab's own chrome - a 10 px content margin and a 2 px border on each side - so a wrapped
## slab is checked against the width it wraps at.
const SLAB_CHROME_LIMIT: float = 24.0
## The microcopy surfaces the budget governs. A definition card (a status badge, the skill
## callout, the glossary stack) and the F1 tester palette are prose surfaces with their own
## width cap, so the sweep does not reach them.
const BUDGET_ROOTS: Array[String] = [
	"HUD/TopBar",
	"HUD/EndTurnAnchor/EndTurnButton",
	"HUD/EndTurnAnchor/ConvertButton",
	"DebugLayer/DebugButton",
]
## Top-bar widgets that must show a hover tooltip, in bar order. The turn's two leaves left the
## bar for the hand's corner (`Scenes/HUD/EndTurnButton.gd`, `Scenes/HUD/ConvertButton.gd`), so
## their slabs are held by `GDTest/EndTurnButtonTest.gd` and `GDTest/ConvertButtonTest.gd`.
const TOOLTIP_WIDGETS: Array[String] = [
	"HUD/TopBar/Margin/HBox/LeftGroup/WaveStat",
	"HUD/TopBar/Margin/HBox/LeftGroup/DiceStat",
	"HUD/TopBar/Margin/HBox/CenterGroup/ActionsStat",
	"HUD/TopBar/Margin/HBox/CenterGroup/MergesStat",
	"HUD/TopBar/Margin/HBox/CenterGroup/DeckStat",
	"HUD/TopBar/Margin/HBox/CenterGroup/DiscardStat",
	"HUD/TopBar/Margin/HBox/RightGroup/SettingsButton",
]
## The bar's icon-only action buttons, in bar order. The inventory is built by
## `Scenes/BattleScene/InventoryBinding.gd` rather than the scene, and it wears the same square.
const ICON_BUTTONS: Array[String] = [
	InventoryBinding.BUTTON_NAME, "SettingsButton",
]


func before_test() -> void:
	TooltipProfile.set_hover_delay(0.0)


func after_test() -> void:
	TooltipProfile.reset()


## Minimal mode keeps only the tooltips that carry hidden state a player cannot read off the
## screen; a status definition and a recipe survive, a plain HUD label does not.
func test_only_hidden_state_tooltips_survive_minimal_mode() -> void:
	var plain: Control = Control.new()
	add_child(plain)
	auto_free(plain)
	plain.tooltip_text = "Actions\nLeft this turn."
	assert_bool(HudTooltipOverlay.is_essential(plain)).is_false()

	var essential: Control = Control.new()
	add_child(essential)
	auto_free(essential)
	essential.tooltip_text = "Shield\nAbsorbs damage."
	essential.set_meta(HudTooltipOverlay.TOOLTIP_ESSENTIAL_META, true)
	assert_bool(HudTooltipOverlay.is_essential(essential)).is_true()

	var recipe: Control = Control.new()
	add_child(recipe)
	auto_free(recipe)
	recipe.set_meta(HudTooltipOverlay.TOOLTIP_BUILDER_META, func() -> Control: return Control.new())
	assert_bool(HudTooltipOverlay.is_essential(recipe)).is_true()


func _make_content(tooltip_text: String) -> Control:
	var content: Control = HudTooltip.build_tooltip_content(tooltip_text)
	add_child(content)
	return content


func _instantiate_battle_scene() -> Node:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	assert_object(scene).is_not_null()
	if scene == null:
		return null
	scene.language_settings_path_override = GENERAL_DIR.path_join("language.json")
	add_child(scene)
	auto_free(scene)
	return scene


func _labels(panel: Control) -> Array[Label]:
	var labels: Array[Label] = []
	for node: Node in panel.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null:
			labels.append(label)
	return labels


func _tooltip_slab() -> StyleBoxFlat:
	var theme: Theme = load(THEME_PATH) as Theme
	assert_object(theme).is_not_null()
	if theme == null:
		return null
	return theme.get_stylebox(THEME_ITEM, THEME_TYPE) as StyleBoxFlat


func _make_callout() -> SkillTooltipPopup:
	var popup: SkillTooltipPopup = SkillTooltipPopup.new()
	add_child(popup)
	return popup


func test_the_callout_builds_one_slot_per_line_of_text() -> void:
	var popup: SkillTooltipPopup = _make_callout()
	assert_int(popup.get_child_count()).is_equal(1)
	assert_object(popup.get_child(0)).is_equal(popup._margin)
	assert_int(popup._margin.get_child_count()).is_equal(1)
	assert_object(popup._margin.get_child(0)).is_equal(popup._vbox)

	var slots: Array[Node] = popup._vbox.get_children()
	assert_int(slots.size()).is_equal(6)
	assert_bool(slots[0] is HBoxContainer).is_true()
	assert_object(slots[1]).is_equal(popup._subtitle_label)
	assert_bool(slots[2] is ColorRect).is_true()
	assert_object(slots[3]).is_equal(popup._body_rtl)
	assert_object(slots[4]).is_equal(popup._footer_sep)
	assert_object(slots[5]).is_equal(popup._footer_rtl)

	var title_row: HBoxContainer = slots[0]
	assert_int(title_row.get_child_count()).is_equal(2)
	assert_object(title_row.get_child(0)).is_equal(popup._header_label)
	assert_object(title_row.get_child(1)).is_equal(popup._icons_box)
	assert_bool(popup._icons_box.visible).is_false()


## The two rich-text slots have to stay plain wrappers: no scrollbar, a height that
## follows the text, and the line spacing that keeps an inline keyword icon off the line
## above it.
func test_the_callout_body_wraps_its_text_instead_of_scrolling() -> void:
	var popup: SkillTooltipPopup = _make_callout()
	for rtl: RichTextLabel in [popup._body_rtl, popup._footer_rtl]:
		assert_bool(rtl.bbcode_enabled).is_true()
		assert_bool(rtl.fit_content).is_true()
		assert_bool(rtl.scroll_active).is_false()
		assert_int(rtl.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
		assert_bool(rtl.mouse_filter == Control.MOUSE_FILTER_IGNORE).is_true()
	assert_int(popup._body_rtl.get_theme_font_size("normal_font_size")).is_equal(13)
	assert_int(popup._body_rtl.get_theme_font_size("bold_font_size")).is_equal(14)
	assert_int(popup._body_rtl.get_theme_constant("line_separation")).is_equal(3)
	assert_int(popup._footer_rtl.get_theme_font_size("normal_font_size")).is_equal(12)
	assert_int(popup._header_label.get_theme_font_size("font_size")).is_equal(14)
	assert_int(popup._subtitle_label.get_theme_font_size("font_size")).is_equal(12)


## Empty optional lines collapse instead of leaving a gap or an orphaned rule, which is
## what makes the same panel serve a skill with and without a footer.
func test_an_empty_subtitle_or_footer_collapses_its_slot() -> void:
	var popup: SkillTooltipPopup = _make_callout()
	popup.show_callout({
		"header": "Skill 1 (Odd)",
		"subtitle": "",
		"body": "Deal 6 damage.",
		"footer": "",
		"accent": Color(1.0, 0.34, 0.32),
	}, Rect2(Vector2(100.0, 100.0), Vector2(40.0, 40.0)))
	assert_str(popup._header_label.text).is_equal("Skill 1 (Odd)")
	assert_bool(popup._subtitle_label.visible).is_false()
	assert_bool(popup._footer_rtl.visible).is_false()
	assert_bool(popup._footer_sep.visible).is_false()
	assert_str(popup._body_rtl.text).is_equal("Deal 6 damage.")

	popup.show_callout({
		"header": "Ultimate",
		"subtitle": "20 Moxie",
		"body": "Deal 13 damage.",
		"footer": "Moxie: 0 / 20",
	}, Rect2(Vector2(100.0, 100.0), Vector2(40.0, 40.0)))
	assert_bool(popup._subtitle_label.visible).is_true()
	assert_bool(popup._footer_rtl.visible).is_true()
	assert_bool(popup._footer_sep.visible).is_true()
	popup.hide_callout()
	assert_bool(popup.visible).is_false()


func test_two_lines_become_a_title_and_a_description() -> void:
	var content: Control = _make_content("End Turn\nEnd your turn to start the enemy turn.")
	assert_bool(content is VBoxContainer).is_true()

	var labels: Array[Label] = _labels(content)
	assert_int(labels.size()).is_equal(2)
	assert_str(labels[0].text).is_equal("End Turn")
	assert_str(labels[1].text).is_equal("End your turn to start the enemy turn.")


func test_one_line_is_a_description_only() -> void:
	var content: Control = _make_content("Convert 1 action into 1 merge.")
	var labels: Array[Label] = _labels(content)
	assert_int(labels.size()).is_equal(1)
	assert_str(labels[0].text).is_equal("Convert 1 action into 1 merge.")


## The requested background: the debug menu's chrome, not Godot's built-in tooltip look.
## Because the overlay paints its own slab, this is what the player actually sees behind a hover.
func test_slab_reuses_the_debug_menu_background() -> void:
	var box: StyleBoxFlat = _tooltip_slab()
	assert_bool(box != null).is_true()
	if box == null:
		return

	assert_bool(box.bg_color.is_equal_approx(DebugMenuPopup.PANEL_BG)).is_true()
	# THEME: tooltip border = debug menu colour, opaque; popup draws it 5x fainter.
	var border: Color = DebugMenuPopup.PANEL_BORDER
	var backdrop: Color = DebugMenuPopup.PANEL_BG
	var outline := Color(
		border.r * border.a + backdrop.r * (1.0 - border.a),
		border.g * border.a + backdrop.g * (1.0 - border.a),
		border.b * border.a + backdrop.b * (1.0 - border.a),
		1.0
	)
	assert_bool(box.border_color.is_equal_approx(outline)).is_true()
	assert_bool(box.border_color.a == 1.0).is_true()
	assert_int(box.border_width_left).is_equal(DebugMenuPopup.BORDER_WIDTH)
	assert_int(box.border_width_top).is_equal(DebugMenuPopup.BORDER_WIDTH)
	assert_int(box.border_width_right).is_equal(DebugMenuPopup.BORDER_WIDTH)
	assert_int(box.border_width_bottom).is_equal(DebugMenuPopup.BORDER_WIDTH)
	assert_int(box.corner_radius_top_left).is_equal(0)
	assert_int(box.corner_radius_top_right).is_equal(0)
	assert_int(box.corner_radius_bottom_left).is_equal(0)
	assert_int(box.corner_radius_bottom_right).is_equal(0)
	assert_int(int(box.content_margin_left)).is_equal(DebugMenuPopup.PADDING)
	assert_int(int(box.content_margin_top)).is_equal(DebugMenuPopup.PADDING)
	assert_int(int(box.content_margin_right)).is_equal(DebugMenuPopup.PADDING)
	assert_int(int(box.content_margin_bottom)).is_equal(DebugMenuPopup.PADDING)
	assert_bool(box.anti_aliasing).is_false()


## The leak itself: an expand margin grows the background past the slab's own border, so
## the slab must never carry one.
func test_slab_never_grows_past_its_own_border() -> void:
	var box: StyleBoxFlat = _tooltip_slab()
	assert_bool(box != null).is_true()
	if box == null:
		return

	assert_int(int(box.expand_margin_left)).is_equal(0)
	assert_int(int(box.expand_margin_top)).is_equal(0)
	assert_int(int(box.expand_margin_right)).is_equal(0)
	assert_int(int(box.expand_margin_bottom)).is_equal(0)


## Wiring: the overlay reads the slab as the *project* theme (a theme on the scene reaches only
## Controls below it, and the overlay hangs off a CanvasLayer), so the project setting has to
## point at it and the slab has to resolve for any control.
func test_project_theme_reaches_the_tooltip_panel() -> void:
	assert_str(str(ProjectSettings.get_setting(THEME_SETTING, ""))).is_equal(THEME_PATH)

	var probe: Control = auto_free(Control.new())
	var box: StyleBoxFlat = probe.get_theme_stylebox(THEME_ITEM, THEME_TYPE) as StyleBoxFlat
	assert_bool(box != null).is_true()
	if box == null:
		return
	assert_bool(box.bg_color.is_equal_approx(DebugMenuPopup.PANEL_BG)).is_true()
	assert_int(int(box.content_margin_left)).is_equal(DebugMenuPopup.PADDING)
	assert_int(int(box.expand_margin_top)).is_equal(0)


## The overlay's slab is the project theme's panel, so the chrome these tests measure is also
## the chrome a hover paints on the board.
func test_the_overlay_paints_the_project_tooltip_panel() -> void:
	var overlay: HudTooltipOverlay = auto_free(HudTooltipOverlay.new())
	add_child(overlay)
	var slab: PanelContainer = overlay.slab()
	assert_object(slab).is_not_null()
	if slab == null:
		return
	var box: StyleBoxFlat = slab.get_theme_stylebox(HudTooltipOverlay.THEME_ITEM) as StyleBoxFlat
	assert_bool(box != null).is_true()
	if box == null:
		return
	assert_bool(box.bg_color.is_equal_approx(DebugMenuPopup.PANEL_BG)).is_true()
	assert_int(int(box.content_margin_left)).is_equal(DebugMenuPopup.PADDING)
	assert_int(box.border_width_top).is_equal(DebugMenuPopup.BORDER_WIDTH)
	assert_bool(box.anti_aliasing).is_false()


## PIXEL: every slab edge must land on a whole physical pixel at any viewport stretch scale, so
## the 2 px outline rasterizes at one thickness on all four sides across all top-bar tooltips.
func test_the_slab_edges_snap_to_physical_pixels() -> void:
	var overlay: HudTooltipOverlay = auto_free(HudTooltipOverlay.new())
	add_child(overlay)
	var identity := Transform2D.IDENTITY
	var snapped_id_origin: Vector2 = overlay._snap_origin(Vector2(100.4, 47.6), identity)
	assert_bool(snapped_id_origin.is_equal_approx(Vector2(100.0, 48.0))).is_true()
	var snapped_id_size: Vector2 = overlay._snap_size(Vector2(100.4, 47.6), identity)
	assert_bool(snapped_id_size.is_equal_approx(Vector2(101.0, 48.0))).is_true()

	var half_scale := Transform2D(0.0, Vector2(1.5, 1.5), 0.0, Vector2.ZERO)
	var snapped_origin: Vector2 = overlay._snap_origin(Vector2(100.5, 47.4), half_scale)
	assert_float(snapped_origin.x * 1.5).is_equal_approx(roundf(snapped_origin.x * 1.5), 0.001)
	assert_float(snapped_origin.y * 1.5).is_equal_approx(roundf(snapped_origin.y * 1.5), 0.001)
	var snapped_size: Vector2 = overlay._snap_size(Vector2(100.4, 47.4), half_scale)
	assert_float(snapped_size.x * 1.5).is_equal_approx(ceilf(snapped_size.x * 1.5), 0.001)
	assert_float(snapped_size.y * 1.5).is_equal_approx(ceilf(snapped_size.y * 1.5), 0.001)
	assert_float(snapped_size.x * 1.5).is_equal_approx(roundf(snapped_size.x * 1.5), 0.001)
	assert_float(snapped_size.y * 1.5).is_equal_approx(roundf(snapped_size.y * 1.5), 0.001)


## The engine's own tooltip popup must never be built: it would paint a second, soft slab over the
## one the board draws. Its timer is parked beyond any session rather than shortened, because the
## slab has to appear instantly *and* the engine has to stay out of the way. An absent setting
## would fall back to the engine's 0.5 s default, which is one more reason it is asserted here.
func test_the_engine_tooltip_popup_is_parked() -> void:
	var parked: Variant = ProjectSettings.get_setting(TOOLTIP_DELAY_SETTING, -1.0)
	assert_bool(parked is float).is_true()
	if not parked is float:
		return
	var seconds: float = parked
	assert_bool(seconds >= HudTooltipOverlay.ENGINE_TOOLTIP_DELAY_SEC).is_true()


## The opt-out: an empty `_get_tooltip()` is what stops Godot building its own tooltip popup -
## the embedded Window whose label is the soft one in the report.
func test_the_widget_opts_out_of_the_engine_tooltip_popup() -> void:
	var tooltip: HudTooltip = auto_free(HudTooltip.new())
	assert_str(tooltip._get_tooltip(Vector2.ZERO)).is_empty()
	tooltip.tooltip_text = "Actions\nActions left this turn."
	assert_str(tooltip.tooltip_text).is_not_empty()


## The tooltip is opened *by* a hover, so neither it nor its children may take that hover.
func test_tooltip_never_eats_the_hover() -> void:
	var content: Control = _make_content("Merges\nMerges left this turn.")
	assert_int(content.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	for node: Node in content.find_children("*", "Control", true, false):
		var child: Control = node as Control
		if child != null:
			assert_int(child.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_top_bar_widgets_carry_the_hover_tooltip() -> void:
	var scene: Node = _instantiate_battle_scene()
	assert_object(scene).is_not_null()
	if scene == null:
		return

	var script: Script = load(SCRIPT_PATH) as Script
	for path: String in TOOLTIP_WIDGETS:
		var widget: Control = scene.get_node_or_null(path) as Control
		assert_object(widget).is_not_null()
		if widget == null:
			continue
		assert_bool(widget.get_script() == script).is_true()
		assert_bool(widget.tooltip_text.contains("\n")).is_true()

		var content: Control = HudTooltip.build_tooltip_content(widget.tooltip_text)
		assert_bool(content != null).is_true()
		if content == null:
			continue
		add_child(content)
		assert_bool(_labels(content).size() >= 2).is_true()


func _collect_payloads(root: Node, into: Array[Dictionary]) -> void:
	var pending: Array[Node] = []
	pending.append(root)
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		var control: Control = node as Control
		if control != null and not control.tooltip_text.strip_edges().is_empty():
			into.append({"where": str(control.get_path()), "payload": control.tooltip_text})
		for child: Node in node.get_children():
			pending.append(child)


func _budget_violations(where: String, payload: String) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var lines: PackedStringArray = payload.strip_edges().split("\n")
	for index: int in range(lines.size()):
		var line: String = lines[index].strip_edges()
		if line.length() > TOOLTIP_LINE_MAX_CHARS:
			problems.append("%s: line %d is %d chars (%s)" % [where, index + 1, line.length(), line])
	var body: int = 0
	for index: int in range(1, lines.size()):
		body += lines[index].strip_edges().length()
	if body > TOOLTIP_BODY_MAX_CHARS:
		problems.append("%s: body is %d chars" % [where, body])
	return problems


## A short description hugs its text; a wide one - a translation, or a definition the copy
## cannot shorten - wraps inside the slab instead of stretching it into a banner. The rendered
## width decides, so a line of narrow glyphs stays on one line and a line of wide ones does not.
func test_a_wide_line_wraps_instead_of_widening_the_slab() -> void:
	var short_labels: Array[Label] = _labels(_make_content("End Turn\nPass the turn to the enemy."))
	assert_int(short_labels.size()).is_equal(2)
	assert_int(short_labels[1].autowrap_mode).is_equal(TextServer.AUTOWRAP_OFF)
	assert_float(short_labels[1].custom_minimum_size.x).is_equal(0.0)

	var wide_labels: Array[Label] = _labels(_make_content("Wide\n" + WIDE_LINE))
	assert_int(wide_labels.size()).is_equal(2)
	assert_int(wide_labels[1].autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
	assert_float(wide_labels[1].custom_minimum_size.x).is_equal(HudTooltip.MAX_LINE_WIDTH)
	var one_line: float = HudTooltip.interface_font().get_multiline_string_size(
		"word", HORIZONTAL_ALIGNMENT_LEFT, -1, HudTooltip.BODY_FONT_SIZE
	).y
	assert_float(wide_labels[1].custom_minimum_size.y).is_greater(one_line * 1.5)

	var narrow_labels: Array[Label] = _labels(_make_content("Narrow\n" + NARROW_LINE))
	assert_int(narrow_labels.size()).is_equal(2)
	assert_int(narrow_labels[1].autowrap_mode).is_equal(TextServer.AUTOWRAP_OFF)
	assert_float(narrow_labels[1].custom_minimum_size.x).is_equal(0.0)


## A wrapped body has to make the slab *taller*, not just narrower: an autowrapping Label reports a
## one-line minimum height, so a slab sized from it would draw the second line past its own border.
## A real pointer on a widget by the bottom edge also has to leave the clamped slab inside the
## window it was fitted to.
func test_a_wrapped_body_fits_the_slab_and_stays_on_screen() -> void:
	var overlay: HudTooltipOverlay = HudTooltipOverlay.new()
	add_child(overlay)
	auto_free(overlay)
	var anchor: Control = Control.new()
	anchor.tooltip_text = "Aspect Ratio\n" + WIDE_LINE
	add_child(anchor)
	auto_free(anchor)
	var screen := Rect2(Vector2.ZERO, overlay.get_viewport_rect().size)
	anchor.position = Vector2(screen.size.x - 80.0, screen.size.y - 40.0)
	anchor.size = Vector2(40.0, 20.0)
	await get_tree().process_frame

	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(self)
	driver.hover_control(anchor)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(overlay.is_open()).is_true()
	var slab: PanelContainer = overlay.slab()
	assert_bool(screen.encloses(slab.get_global_rect())).override_failure_message(
		"slab %s is not inside %s" % [slab.get_global_rect(), screen]
	).is_true()
	assert_float(slab.size.x).is_less_equal(HudTooltip.MAX_LINE_WIDTH + SLAB_CHROME_LIMIT)
	var labels: Array[Label] = _labels(slab)
	assert_int(labels.size()).is_equal(2)
	var body: Label = labels[1]
	assert_int(body.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
	assert_int(body.get_line_count()).is_greater(1)
	var needed: float = HudTooltip.interface_font().get_multiline_string_size(
		body.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		HudTooltip.MAX_LINE_WIDTH,
		HudTooltip.BODY_FONT_SIZE,
		-1,
		HudTooltip.WRAP_BREAK_FLAGS
	).y
	assert_float(body.size.y).is_greater_equal(needed - 1.0)
	driver.move_to(Vector2(8.0, 8.0))


func _sweep_controller_states(popup: SettingsPopup, into: Array[Dictionary]) -> void:
	var path: String = GENERAL_DIR.path_join("controller.json")
	var enabled: Array[bool] = [true, false, true]
	var steam: Array[Dictionary] = [
		{},
		{},
		{
			SteamInputDetector.KEY_ACTIVE: true,
			SteamInputDetector.KEY_CAN_OPEN: true,
		},
	]
	for index: int in range(enabled.size()):
		var settings: ControllerSettings = ControllerSettings.new(path)
		settings.controller_enabled = enabled[index]
		popup.refresh_controller(settings, steam[index])
		_collect_payloads(popup, into)


# SCOPE: mounting the inventory popup here is heavy, so its tooltip is read at the declaration.
func _inventory_payloads() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({
		"where": "InventoryBinding.SOURCE_BUTTON_TOOLTIP",
		"payload": InventoryBinding.SOURCE_BUTTON_TOOLTIP % "I",
	})
	out.append({
		"where": "InventoryBinding.SOURCE_BUTTON_TOOLTIP_UNBOUND",
		"payload": InventoryBinding.SOURCE_BUTTON_TOOLTIP_UNBOUND,
	})
	out.append({
		"where": "InventoryPopup.SOURCE_ROTATE_HINT",
		"payload": InventoryItemVisuals.copy(
			InventoryPopup.KEY_ROTATE_HINT, InventoryPopup.SOURCE_ROTATE_HINT
		),
	})
	return out


func _payload_text(payloads: Array[Dictionary]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for entry: Dictionary in payloads:
		parts.append(str(entry.get("payload", "")))
	return "\n".join(parts)


## Every tooltip the player meets on the top bar, the options window and the display dialog has
## to fit the written budget: a scannable line, and a body short enough to read between two
## moves. A wall of prose there is the failure this locks (`.cline/rules/ui.md`).
##
## The Controller page draws a different second line per state - the action hint, the
## controller-off reason and Steam Input's lock - so all three are mounted and each one is named
## below: a sweep that silently reached only one of them would pass while the other two rotted.
func test_every_microcopy_tooltip_fits_the_written_budget() -> void:
	var payloads: Array[Dictionary] = []
	var scene: Node = _instantiate_battle_scene()
	if scene != null:
		for path: String in BUDGET_ROOTS:
			var root: Control = scene.get_node_or_null(path) as Control
			assert_object(root).is_not_null()
			if root != null:
				_collect_payloads(root, payloads)

	var packed: PackedScene = load(POPUP_SCENE_PATH) as PackedScene
	var popup: SettingsPopup = packed.instantiate() as SettingsPopup
	add_child(popup)
	auto_free(popup)
	popup.refresh_hotkeys(HotkeySettings.new(GENERAL_DIR.path_join("hotkeys.json")))
	popup.refresh_graphics(GraphicsSettings.new(), [])
	popup.refresh_accessibility(AccessibilitySettings.new())
	_sweep_controller_states(popup, payloads)
	popup.open_with(AudioSettings.new(GENERAL_DIR.path_join("audio.json")).to_dict())
	_collect_payloads(popup, payloads)

	var dialog: DisplayRevertDialog = DisplayRevertDialog.new()
	add_child(dialog)
	auto_free(dialog)
	_collect_payloads(dialog, payloads)
	payloads.append_array(_inventory_payloads())

	var text: String = _payload_text(payloads)
	assert_bool(
		text.contains(ControllerSettings.action_hint(ControllerSettings.ACTION_CONFIRM))
	).is_true()
	assert_bool(text.contains(ControllerTabView.DISABLED_PROMPT)).is_true()
	assert_bool(text.contains(ControllerTabView.LOCKED_PROMPT)).is_true()
	assert_int(payloads.size()).is_greater_equal(20)

	var problems: PackedStringArray = PackedStringArray()
	for entry: Dictionary in payloads:
		problems.append_array(
			_budget_violations(str(entry.get("where", "")), str(entry.get("payload", "")))
		)
	assert_str("\n".join(problems)).is_empty()


## The word moved out of the buttons: they are icon-only squares now that the tooltip
## names them.
func test_action_buttons_are_labelless_icons() -> void:
	var scene: Node = _instantiate_battle_scene()
	assert_object(scene).is_not_null()
	if scene == null:
		return

	for button_name: String in ICON_BUTTONS:
		var path: String = "HUD/TopBar/Margin/HBox/RightGroup/%s" % button_name
		var button: Button = scene.get_node_or_null(path) as Button
		assert_object(button).is_not_null()
		if button == null:
			continue
		assert_str(button.text).is_empty()
		assert_bool(button.icon != null).is_true()
		assert_bool(button.expand_icon).is_true()
		assert_bool(button.custom_minimum_size.x <= 34.0).is_true()
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var box: StyleBox = button.get_theme_stylebox(state)
			assert_int(int(box.get_margin(SIDE_LEFT))).is_equal(0)
			assert_int(int(box.get_margin(SIDE_TOP))).is_equal(0)


## Flat icon buttons need another cue that they are clickable: hovering brightens the
## icon (self_modulate above white) and leaving restores it, like the ultimate orbs.
func test_action_buttons_light_up_on_hover() -> void:
	var scene: Node = _instantiate_battle_scene()
	assert_object(scene).is_not_null()
	if scene == null:
		return

	for button_name: String in ICON_BUTTONS:
		var path: String = "HUD/TopBar/Margin/HBox/RightGroup/%s" % button_name
		var button: Button = scene.get_node_or_null(path) as Button
		assert_object(button).is_not_null()
		if button == null:
			continue
		assert_bool(button.self_modulate.is_equal_approx(Color.WHITE)).is_true()

		button.mouse_entered.emit()
		assert_bool(button.self_modulate.r > 1.0).is_true()
		assert_bool(button.self_modulate.g > 1.0).is_true()
		assert_bool(button.self_modulate.b > 1.0).is_true()

		button.mouse_exited.emit()
		assert_bool(button.self_modulate.is_equal_approx(Color.WHITE)).is_true()


## A chained card draws its own title and body, so the stack reads as a footnote to the
## callout rather than a second copy of it.
func test_the_keyword_stack_builds_one_card_per_entry() -> void:
	var stack: KeywordTooltipStack = auto_free(KeywordTooltipStack.new())
	add_child(stack)
	var cards: Array = [
		{
			"id": "gloom",
			"title": "Gloom",
			"body": "Loses 1 HP per stack at the end of every round.",
			"accent": Color(0.75, 0.52, 0.98),
			"is_debuff": true,
			"depth": 0,
		},
		{
			"id": "shield",
			"title": "Shield",
			"body": "Absorbs damage before HP.",
			"accent": Color(0.55, 0.80, 0.98),
			"is_debuff": false,
			"depth": 1,
		},
	]
	var shown: int = stack.show_keywords(
		cards, Rect2(Vector2(600.0, 300.0), Vector2(310.0, 90.0)), true
	)
	assert_int(shown).is_equal(2)
	assert_bool(stack.is_open()).is_true()
	assert_int(stack.card_count()).is_equal(2)
	var titles: Array[String] = []
	for label: Label in _labels(stack):
		titles.append(label.text)
	assert_array(titles).contains(["Gloom", "Shield"])

	stack.hide_keywords()
	assert_bool(stack.is_open()).is_false()
	assert_int(stack.card_count()).is_equal(0)


## The stack is opened *by* a hover, so its own surface and the empty space between its cards
## may never take that hover away from the widget it is describing. Only a card's body asks for
## the pointer, and only once `set_interactive(true)` says the player is inspecting - closed for
## inspection, a card that lands under the hand cannot swallow the drag that opened it.
func test_the_keyword_stack_never_takes_the_pointer_it_was_opened_by() -> void:
	var stack: KeywordTooltipStack = auto_free(KeywordTooltipStack.new())
	add_child(stack)
	assert_int(stack.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	stack.show_keywords(
		[{"title": "Gloom", "body": "Loses 1 HP.", "id": "gloom"}],
		Rect2(Vector2(600.0, 300.0), Vector2(310.0, 90.0)), false
	)
	assert_int(stack.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	for child: Node in stack.find_children("*", "Control", true, false):
		var control: Control = child as Control
		if control != null and control.is_visible_in_tree():
			assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)

	stack.set_interactive(true)
	for node: Node in stack.find_children("*", "RichTextLabel", true, false):
		var body: RichTextLabel = node as RichTextLabel
		if body != null:
			assert_int(body.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_int(stack.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)

	stack.set_interactive(false)
	for node: Node in stack.find_children("*", "RichTextLabel", true, false):
		var body: RichTextLabel = node as RichTextLabel
		if body != null:
			assert_int(body.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


## The card body is the only surface that carries links, so it is the only one that ever asks
## for the pointer - and the callout hides that ask again the moment it closes.
func test_the_callout_takes_the_pointer_only_while_it_is_interactive() -> void:
	var popup: SkillTooltipPopup = _make_callout()
	assert_bool(popup.is_interactive()).is_false()
	popup.set_interactive(true)
	assert_bool(popup.is_interactive()).is_true()
	assert_int(popup._body_rtl.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_int(popup.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	popup.hide_callout()
	assert_bool(popup.is_interactive()).is_false()


## Nothing to explain closes the stack instead of leaving an empty slab on the board.
func test_the_keyword_stack_closes_when_there_is_nothing_to_say() -> void:
	var stack: KeywordTooltipStack = auto_free(KeywordTooltipStack.new())
	add_child(stack)
	assert_int(stack.show_keywords([], Rect2(), true)).is_equal(0)
	assert_bool(stack.is_open()).is_false()


#region Keyword stack placement
const STACK_CALLOUT: Rect2 = Rect2(Vector2(500.0, 200.0), Vector2(310.0, 90.0))
const STACK_CARDS: Array = [
	{"title": "Gloom", "body": "Loses 1 HP per stack at the end of every round."},
	{"title": "Shield", "body": "Absorbs damage before HP.", "is_debuff": false},
]


func _make_stack() -> KeywordTooltipStack:
	var stack: KeywordTooltipStack = auto_free(KeywordTooltipStack.new())
	add_child(stack)
	return stack


## The stack belongs on the far side of the callout from the anchor, so a hover never covers
## the sentence it is explaining.
func test_the_stack_docks_away_from_the_callout() -> void:
	var stack: KeywordTooltipStack = _make_stack()
	stack.show_keywords(STACK_CARDS, STACK_CALLOUT, true)
	assert_float(stack.position.x).is_equal_approx(
		STACK_CALLOUT.end.x + KeywordTooltipStack.GAP_FROM_CALLOUT, 0.5
	)

	stack.show_keywords(STACK_CARDS, STACK_CALLOUT, false)
	assert_float(stack.position.x).is_equal_approx(
		STACK_CALLOUT.position.x - KeywordTooltipStack.GAP_FROM_CALLOUT - stack.size.x, 0.5
	)


## The callout slides its last 7 px into place *after* it reports its geometry, and the
## stack docks on that same opening frame. A rect read live would be the pre-slide one,
## which is exactly how the two borders ended up touching once the slide finished.
func test_the_callout_reports_the_rect_it_settles_on() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	var callout: SkillTooltipPopup = auto_free(SkillTooltipPopup.new())
	add_child(callout)
	var anchor := Rect2(Vector2(200.0, 240.0), Vector2(90.0, 60.0))
	callout.show_callout({"header": "Skill 1 (Odd)", "body": "Deal 5 Damage."}, anchor)

	assert_bool(callout.is_arrow_on_left()).is_true()
	var settled: Rect2 = callout.get_callout_rect()
	assert_float(settled.position.x).is_equal_approx(anchor.end.x + 8.0, 0.5)
	assert_float(settled.position.y).is_equal_approx(callout.position.y, 0.5)
	assert_float(settled.size.x).is_equal_approx(callout.size.x, 0.5)
	assert_float(callout.position.x).is_equal_approx(settled.position.x - 7.0, 0.5)


## The gap the stack keeps from a real callout, measured against the rect the callout
## settles on. Both slabs carry a border, so a hairline between them reads as one smeared
## edge rather than as two panels.
func test_the_stack_keeps_its_gap_from_a_settled_callout() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	var callout: SkillTooltipPopup = auto_free(SkillTooltipPopup.new())
	add_child(callout)
	var anchor := Rect2(Vector2(200.0, 240.0), Vector2(90.0, 60.0))
	callout.show_callout({"header": "Skill 1 (Odd)", "body": "Deal 5 Damage."}, anchor)

	var stack: KeywordTooltipStack = _make_stack()
	stack.show_keywords(STACK_CARDS, callout.get_callout_rect(), callout.is_arrow_on_left())

	assert_float(KeywordTooltipStack.GAP_FROM_CALLOUT).is_greater_equal(10.0)
	assert_float(stack.position.x - callout.get_callout_rect().end.x).is_equal_approx(
		KeywordTooltipStack.GAP_FROM_CALLOUT, 0.5
	)
	assert_bool(stack.get_global_rect().intersects(callout.get_callout_rect())).is_false()


## A callout against the right edge has no room on its far side, so the stack flips back to
## the near side rather than running off the window.
func test_the_stack_flips_when_the_window_edge_is_closer_than_a_card() -> void:
	var stack: KeywordTooltipStack = _make_stack()
	var callout := Rect2(Vector2(1000.0, 200.0), Vector2(310.0, 90.0))
	stack.show_keywords(STACK_CARDS, callout, true)
	assert_float(stack.position.x).is_less(callout.position.x)
	assert_float(stack.get_global_rect().end.x).is_less(callout.position.x + 1.0)


## Wherever the callout sits, the stack stays inside the window with its own margin - the
## same flip-to-fit rule the callout uses, because the two are read together.
func test_the_stack_stays_inside_the_window() -> void:
	var stack: KeywordTooltipStack = _make_stack()
	var area: Rect2 = stack.get_viewport_rect()
	for callout: Rect2 in [
		Rect2(Vector2(0.0, -400.0), Vector2(310.0, 90.0)),
		Rect2(Vector2(0.0, 5000.0), Vector2(310.0, 90.0)),
		Rect2(Vector2(area.size.x - 310.0, area.size.y - 90.0), Vector2(310.0, 90.0)),
	]:
		stack.show_keywords(STACK_CARDS, callout, false)
		assert_bool(area.encloses(stack.get_global_rect())).is_true()
		assert_float(stack.position.x).is_greater_equal(KeywordTooltipStack.SCREEN_MARGIN)
		assert_float(stack.position.y).is_greater_equal(KeywordTooltipStack.SCREEN_MARGIN)


## A second hover rebuilds the column instead of appending to the last one, so a skill that
## names one term cannot leave the previous skill's cards behind.
func test_showing_again_replaces_the_old_cards() -> void:
	var stack: KeywordTooltipStack = _make_stack()
	assert_int(stack.show_keywords(STACK_CARDS, STACK_CALLOUT, true)).is_equal(2)
	assert_int(stack.show_keywords([STACK_CARDS[0]], STACK_CALLOUT, true)).is_equal(1)

	var gloom_titles: int = 0
	for label: Label in _labels(stack):
		if label.text == "Gloom":
			gloom_titles += 1
	assert_int(gloom_titles).is_equal(1)


## High-contrast text lifts the card's slate and its ink, so the glossary stays as readable
## as the rest of the interface for a player who asked for it.
func test_the_stack_follows_the_high_contrast_palette() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	var plain: KeywordTooltipStack = _make_stack()
	plain.show_keywords(STACK_CARDS, STACK_CALLOUT, true)
	var plain_box: StyleBoxFlat = _card_box(plain)
	assert_bool(plain_box != null).is_true()
	if plain_box != null:
		assert_bool(plain_box.bg_color.is_equal_approx(KeywordTooltipStack.PANEL_COLOR)).is_true()

	AccessibilityProfile.high_contrast_text = true
	var lit: KeywordTooltipStack = _make_stack()
	lit.show_keywords(STACK_CARDS, STACK_CALLOUT, true)
	var lit_box: StyleBoxFlat = _card_box(lit)
	assert_bool(lit_box != null).is_true()
	if lit_box != null:
		assert_bool(lit_box.bg_color.is_equal_approx(
			KeywordTooltipStack.PANEL_COLOR_CONTRAST)).is_true()
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()


func _card_box(stack: KeywordTooltipStack) -> StyleBoxFlat:
	for node: Node in stack.find_children("*", "PanelContainer", true, false):
		var frame: PanelContainer = node as PanelContainer
		if frame != null:
			return frame.get_theme_stylebox("panel") as StyleBoxFlat
	return null
#endregion

