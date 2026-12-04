class_name AccessibilityProfileCoverageTest
extends GdUnitTestSuite
## Locks the reach of Core/Accessibility/AccessibilityProfile.gd: every switch has to
## arrive at everything the player watches, not only at the two widgets that shipped first.
##
## Each case pins one surface by a value the widget itself produced - the tween it built,
## the colour it painted, the shader parameter it uploaded - so a change that quietly
## stops reading the profile fails here rather than only on a photosensitive player's
## monitor. Nothing here boots a battle: the widgets are built directly.

const CARD_UI_SCENE: String = "res://Scenes/Cards/CardUI.tscn"
const UNIT_UI_SCENE: String = "res://Scenes/BattleUnit/UnitUI.tscn"
const CALLOUT_ANCHOR: Rect2 = Rect2(Vector2(40.0, 40.0), Vector2(60.0, 40.0))
## A whole animation squeezed by reduced motion has to be over inside one small step, while
## the shipped one is still travelling. The step is short enough that only a near-instant
## duration can finish in it, so the two sides of a case cannot drift together.
const SMALL_STEP_SECONDS: float = 0.05


func after_test() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()


func _callout_data() -> Dictionary:
	return {
		"header": "Striker 1",
		"subtitle": "Deal 4 damage.",
		"body": "Deal [b]4[/b] damage to one enemy.",
		"footer": "Merged: deal 8 damage.",
		"accent": Color(0.49, 0.83, 0.99),
	}


func _make_callout() -> SkillTooltipPopup:
	var popup: SkillTooltipPopup = auto_free(SkillTooltipPopup.new())
	add_child(popup)
	return popup


func _make_card_ui(card_value: int) -> CardUI:
	var scene: PackedScene = load(CARD_UI_SCENE) as PackedScene
	var node: Node = auto_free(scene.instantiate())
	add_child(node)
	var ui: CardUI = node as CardUI
	ui.setup(Card.new(card_value), null)
	return ui


func _make_unit_ui() -> UnitUI:
	var scene: PackedScene = load(UNIT_UI_SCENE) as PackedScene
	var node: Node = auto_free(scene.instantiate())
	add_child(node)
	return node as UnitUI


func _make_orb() -> MoxieOrbUI:
	var data: UnitData = UnitData.new()
	data.display_name = "Normal Enemy"
	data.is_enemy = true
	data.max_moxie = 20
	data.ultimate = SkillData.new()
	var orb: MoxieOrbUI = auto_free(MoxieOrbUI.new())
	add_child(orb)
	orb.bind_unit(Unit.new(data), "E1")
	return orb


## The deal flight and the row slide are the two animations the option was added for, so
## they are the two that must never wait out the shipped duration. A near-instant animation
## has to be over inside one small frame step; the shipped one is still travelling.
func test_the_deal_flight_and_the_row_slide_are_near_instant_for_a_reduced_motion_player() -> void:
	AccessibilityProfile.reduced_motion = true
	var fast: CardUI = _make_card_ui(3)
	fast.play_draw_animation(Vector2(700.0, -40.0), 0.068, 2)
	var flight: Tween = fast._animator._draw_tween
	assert_object(flight).is_not_null()
	flight.custom_step(SMALL_STEP_SECONDS)
	assert_bool(flight.is_valid()).is_true()
	assert_bool(flight.is_running()).is_false()

	fast.slide_to(Vector2(40.0, 0.0), 0.22)
	var slide: Tween = fast._slide_tween
	assert_object(slide).is_not_null()
	slide.custom_step(SMALL_STEP_SECONDS)
	assert_bool(slide.is_valid()).is_true()
	assert_bool(slide.is_running()).is_false()

	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	var full: CardUI = _make_card_ui(4)
	full.play_draw_animation(Vector2(700.0, -40.0), 0.068, 0)
	var shipped: Tween = full._animator._draw_tween
	assert_object(shipped).is_not_null()
	shipped.custom_step(SMALL_STEP_SECONDS)
	assert_bool(shipped.is_running()).is_true()


## The callout used to slide in from a few pixels away on every hover. That slide is the
## motion a reduced-motion player asked to skip, so the panel has to land where it belongs
## on the very first frame instead of fading in from an offset.
func test_the_skill_callout_slides_in_normally_and_snaps_for_a_reduced_motion_player() -> void:
	var popup: SkillTooltipPopup = _make_callout()
	popup.show_callout(_callout_data(), CALLOUT_ANCHOR)
	assert_object(popup._open_tween).is_not_null()
	assert_float(popup.modulate.a).is_equal(0.0)

	AccessibilityProfile.reduced_motion = true
	popup.hide_callout()
	popup.show_callout(_callout_data(), CALLOUT_ANCHOR)
	assert_object(popup._open_tween).is_null()
	assert_float(popup.modulate.a).is_equal(1.0)
	assert_bool(popup.visible).is_true()


## A cast ripple is a bright expanding ring, and the plasma inside an orb's ring never
## stops rotating. Both are turned off for a player who cannot have either, while the
## crystals, the colours and the fill level stay exactly where they were.
func test_a_reduced_motion_orb_holds_a_still_ring_and_skips_its_cast_burst() -> void:
	var orb: MoxieOrbUI = _make_orb()
	orb.play_cast_burst()
	assert_float(orb._burst_timer).is_greater(0.0)
	var flowing: float = orb._ring_mat.get_shader_parameter("flow_speed")
	assert_float(flowing).is_equal_approx(MoxieOrbUI.RING_FLOW_SPEED, 0.001)

	AccessibilityProfile.reduced_motion = true
	AccessibilityProfile.reduce_flashes = true
	orb.refresh_accessibility()
	assert_float(orb._burst_timer).is_equal(0.0)
	var still: float = orb._ring_mat.get_shader_parameter("flow_speed")
	assert_float(still).is_equal(0.0)


## High-contrast text reached only the battle log at first. The callout is read over the
## board art, so its four text surfaces move to the second palette together and the slab
## stops letting the board tint them.
func test_high_contrast_lifts_the_skill_callout_off_its_own_slab() -> void:
	var popup: SkillTooltipPopup = _make_callout()
	popup.show_callout(_callout_data(), CALLOUT_ANCHOR)
	assert_that(popup._subtitle_label.get_theme_color("font_color")).is_equal(
		SkillTooltipPopup.NORMAL_SUBTITLE
	)
	assert_that(popup._body_rtl.get_theme_color("default_color")).is_equal(
		SkillTooltipPopup.NORMAL_BODY
	)
	assert_bool(popup._footer_rtl.has_theme_color_override("default_color")).is_false()
	assert_float(popup._panel_alpha()).is_equal(SkillTooltipPopup.PANEL_ALPHA)

	AccessibilityProfile.high_contrast_text = true
	popup.show_callout(_callout_data(), CALLOUT_ANCHOR)
	assert_that(popup._subtitle_label.get_theme_color("font_color")).is_equal(
		SkillTooltipPopup.HIGH_CONTRAST_SUBTITLE
	)
	assert_that(popup._body_rtl.get_theme_color("default_color")).is_equal(
		SkillTooltipPopup.HIGH_CONTRAST_BODY
	)
	assert_bool(popup._footer_rtl.has_theme_color_override("default_color")).is_true()
	assert_float(popup._panel_alpha()).is_equal(SkillTooltipPopup.PANEL_ALPHA_HIGH_CONTRAST)


## The top bar's hover tooltip is built fresh for every hover, so it can read the profile
## at build time without any refresh path of its own.
func test_high_contrast_brightens_the_top_bar_tooltip() -> void:
	var payload: String = "End Turn\nEnd your turn to start the enemy turn."
	var shipped: Control = HudTooltip.build_tooltip_content(payload)
	var shipped_title: Label = shipped.get_child(0) as Label
	var shipped_body: Label = shipped.get_child(1) as Label
	assert_that(shipped_title.get_theme_color("font_color")).is_equal(HudTooltip.TITLE_COLOR)
	assert_that(shipped_body.get_theme_color("font_color")).is_equal(HudTooltip.BODY_COLOR)
	shipped.queue_free()

	AccessibilityProfile.high_contrast_text = true
	var bright: Control = HudTooltip.build_tooltip_content(payload)
	var bright_title: Label = bright.get_child(0) as Label
	var bright_body: Label = bright.get_child(1) as Label
	assert_that(bright_title.get_theme_color("font_color")).is_equal(
		HudTooltip.TITLE_COLOR_CONTRAST
	)
	assert_that(bright_body.get_theme_color("font_color")).is_equal(HudTooltip.BODY_COLOR_CONTRAST)
	bright.queue_free()


## The result cutscene is the longest animation in the game and the one a player cannot
## skip, so reduced motion has to compress it without stranding the prompt: it becomes
## interactive only when the cutscene's tween reports that it finished.
func test_the_result_cutscene_runs_at_once_and_drops_the_ghost_imprint() -> void:
	AccessibilityProfile.reduced_motion = true
	var overlay: BattleResultOverlay = auto_free(BattleResultOverlay.new())
	add_child(overlay)

	await overlay.play_cutscene(true)

	assert_bool(overlay.is_showing()).is_true()
	assert_object(overlay._ghost_tween).is_null()
	assert_float(overlay._title_ghost.modulate.a).is_equal(0.0)
	assert_bool(overlay._prompt.interactive).is_true()


## An enemy's intent badge is text over a portrait, so high-contrast text has to reach it
## too - and it has to reach the badge that is already on screen, not only the next one.
func test_a_high_contrast_intent_badge_is_repainted_where_it_stands() -> void:
	var ui: UnitUI = _make_unit_ui()
	assert_that(ui.intent_label.get_theme_color("font_color")).is_equal(UnitUI.INTENT_ACTION_COLOR)
	assert_int(ui.intent_label.get_theme_constant("outline_size")).is_equal(
		UnitUI.INTENT_OUTLINE_SIZE
	)

	AccessibilityProfile.high_contrast_text = true
	ui.refresh_accessibility()
	assert_that(ui.intent_label.get_theme_color("font_color")).is_equal(
		UnitUI.INTENT_ACTION_CONTRAST
	)
	assert_int(ui.intent_label.get_theme_constant("outline_size")).is_equal(
		UnitUI.INTENT_OUTLINE_SIZE_CONTRAST
	)

	ui.set_intent_ult_warning(true)
	assert_that(ui.intent_label.get_theme_color("font_color")).is_equal(
		UnitUI.INTENT_WARNING_CONTRAST
	)

	ui.set_intent_ult_warning(false)
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	ui.refresh_accessibility()
	assert_that(ui.intent_label.get_theme_color("font_color")).is_equal(UnitUI.INTENT_ACTION_COLOR)
	assert_int(ui.intent_label.get_theme_constant("outline_size")).is_equal(
		UnitUI.INTENT_OUTLINE_SIZE
	)
