class_name UiLayoutResolutionTest
extends GdUnitTestSuite
## Layout invariants that must hold at more than one viewport size: a button clipped off the
## screen, two buttons drawn on top of each other, or a label wider than the panel holding it.
## The rules are pinned on synthetic controls first, then the shipped battle scene is audited
## at 1280x720 and 1920x1080 logical canvases (the `content_scale_size` the stretch mode lays
## the UI out on), so a screen that only fits one resolution fails here without a human looking.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
const TIME_SCALE: float = 8.0
## Throwaway paths so booting the battle never reads or writes the machine's real answers.
const CONSENT_PATH: String = "user://_layouttest_consent.json"
const AUDIO_PATH: String = "user://_layouttest_audio.json"
const HOTKEY_PATH: String = "user://_layouttest_hotkeys.json"
const DISPLAY_DIR: String = "user://_layouttest_display"
const GENERAL_DIR: String = "user://_layouttest_general"
const BASE_VIEWPORT: Vector2i = Vector2i(1280, 720)
const VIEWPORTS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080)]


func after_test() -> void:
	Engine.time_scale = 1.0
	get_tree().root.content_scale_size = BASE_VIEWPORT
	BattleSpeedProfile.reset()
	AccessibilityProfile.reset()


func _screen(size: Vector2, children: Array[Control]) -> Control:
	var root: Control = Control.new()
	root.size = size
	for child: Control in children:
		root.add_child(child)
	add_child(root)
	auto_free(root)
	return root


func _button(rect: Rect2) -> Button:
	var button: Button = Button.new()
	button.position = rect.position
	button.size = rect.size
	return button


func test_buttons_inside_the_screen_are_clean() -> void:
	var root: Control = _screen(BASE_VIEWPORT, [_button(Rect2(20, 20, 120, 40))])
	assert_array(UiLayoutAudit.clipped_buttons(root, Rect2(Vector2.ZERO, BASE_VIEWPORT))).is_empty()
	assert_array(UiLayoutAudit.overlapping_buttons(root)).is_empty()


func test_a_button_past_the_screen_edge_is_named() -> void:
	var root: Control = _screen(BASE_VIEWPORT, [_button(Rect2(1230, 700, 120, 40))])
	var findings: PackedStringArray = UiLayoutAudit.clipped_buttons(root, Rect2(Vector2.ZERO, BASE_VIEWPORT))
	assert_int(findings.size()).is_equal(1)
	assert_bool(findings[0].contains("leaves the 1280x720 screen")).is_true()


func test_a_hidden_button_is_never_reported() -> void:
	var hidden: Button = _button(Rect2(1300, 800, 120, 40))
	hidden.visible = false
	var root: Control = _screen(BASE_VIEWPORT, [hidden])
	assert_array(UiLayoutAudit.clipped_buttons(root, Rect2(Vector2.ZERO, BASE_VIEWPORT))).is_empty()


func test_a_button_scrolled_inside_a_clipping_frame_is_not_a_finding() -> void:
	var frame: Panel = Panel.new()
	frame.position = Vector2(1200, 600)
	frame.size = Vector2(100, 100)
	frame.clip_contents = true
	frame.add_child(_button(Rect2(40, 60, 120, 40)))
	var root: Control = _screen(BASE_VIEWPORT, [frame])
	assert_array(UiLayoutAudit.clipped_buttons(root, Rect2(Vector2.ZERO, BASE_VIEWPORT))).is_empty()


func test_a_button_clipping_its_own_content_still_cannot_leave_the_screen() -> void:
	var button: Button = _button(Rect2(1230, 700, 120, 40))
	button.clip_contents = true
	var root: Control = _screen(BASE_VIEWPORT, [button])
	var findings: PackedStringArray = UiLayoutAudit.clipped_buttons(
		root, Rect2(Vector2.ZERO, BASE_VIEWPORT))
	assert_int(findings.size()).is_equal(1)
	assert_bool(findings[0].contains("leaves the 1280x720 screen")).is_true()


func test_two_buttons_on_top_of_each_other_are_named_once() -> void:
	var root: Control = _screen(BASE_VIEWPORT, [
		_button(Rect2(10, 10, 100, 40)),
		_button(Rect2(50, 20, 100, 40)),
	])
	var findings: PackedStringArray = UiLayoutAudit.overlapping_buttons(root)
	assert_int(findings.size()).is_equal(1)
	assert_bool(findings[0].contains("overlaps")).is_true()


func test_adjacent_buttons_touching_edges_do_not_overlap() -> void:
	var root: Control = _screen(BASE_VIEWPORT, [
		_button(Rect2(10, 10, 100, 40)),
		_button(Rect2(110, 10, 100, 40)),
	])
	assert_array(UiLayoutAudit.overlapping_buttons(root)).is_empty()


func test_a_label_wider_than_its_panel_is_named() -> void:
	var panel: Panel = Panel.new()
	panel.position = Vector2(10, 10)
	panel.size = Vector2(100, 40)
	var label: Label = Label.new()
	label.position = Vector2(4, 6)
	label.size = Vector2(300, 20)
	label.text = "a caption that does not fit"
	panel.add_child(label)
	var root: Control = _screen(BASE_VIEWPORT, [panel])
	var findings: PackedStringArray = UiLayoutAudit.overflowing_labels(root)
	assert_int(findings.size()).is_equal(1)
	assert_bool(findings[0].contains("label")).is_true()


func test_a_label_inside_a_layout_box_is_measured_against_its_panel() -> void:
	var panel: Panel = Panel.new()
	panel.position = Vector2(10, 10)
	panel.size = Vector2(100, 40)
	var row: HBoxContainer = HBoxContainer.new()
	panel.add_child(row)
	var label: Label = Label.new()
	label.size = Vector2(300, 20)
	label.text = "a caption that does not fit"
	row.add_child(label)
	var root: Control = _screen(BASE_VIEWPORT, [panel])
	var findings: PackedStringArray = UiLayoutAudit.overflowing_labels(root)
	assert_int(findings.size()).is_equal(1)
	assert_bool(findings[0].contains("label")).is_true()


func test_a_wrapped_or_clipped_label_is_not_a_finding() -> void:
	var panel: Panel = Panel.new()
	panel.position = Vector2(10, 10)
	panel.size = Vector2(100, 40)
	var wrapped: Label = Label.new()
	wrapped.size = Vector2(300, 20)
	wrapped.text = "a caption that wraps"
	wrapped.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(wrapped)
	var clipped: Label = Label.new()
	clipped.size = Vector2(300, 20)
	clipped.text = "a caption that clips"
	clipped.clip_text = true
	panel.add_child(clipped)
	var root: Control = _screen(BASE_VIEWPORT, [panel])
	assert_array(UiLayoutAudit.overflowing_labels(root)).is_empty()


func _mount() -> BattleScene:
	Engine.time_scale = TIME_SCALE
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	scene.language_settings_path_override = GENERAL_DIR.path_join("language.json")
	add_child(scene)
	auto_free(scene)
	return scene


func _wait_for_board(scene: BattleScene) -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		await get_tree().process_frame
		if scene.game_manager == null or scene.game_manager.state == null:
			continue
		if scene.game_manager.state.hand.size() > 0:
			return true
	return false


func _audit_at(scene: BattleScene, viewport: Vector2i) -> PackedStringArray:
	get_tree().root.content_scale_size = viewport
	for i: int in range(SETTLE_FRAMES):
		await get_tree().process_frame
	var bounds: Rect2 = Rect2(Vector2.ZERO, scene.get_viewport().get_visible_rect().size)
	var findings: PackedStringArray = PackedStringArray()
	findings.append_array(UiLayoutAudit.clipped_buttons(scene, bounds))
	findings.append_array(UiLayoutAudit.overlapping_buttons(scene))
	findings.append_array(UiLayoutAudit.overflowing_labels(scene))
	return findings


func _visible_buttons(node: Node) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		var button: BaseButton = child as BaseButton
		if button != null and button.is_visible_in_tree() and button.size.x > 0.0:
			count += 1
		count += _visible_buttons(child)
	return count


func test_the_battle_scene_keeps_its_hud_on_screen_at_each_viewport() -> void:
	var scene: BattleScene = _mount()
	assert_object(scene).is_not_null()
	if scene == null:
		return
	assert_bool(await _wait_for_board(scene)).is_true()
	assert_int(_visible_buttons(scene)).is_greater(0)
	for viewport: Vector2i in VIEWPORTS:
		var findings: PackedStringArray = await _audit_at(scene, viewport)
		assert_vector(scene.get_viewport().get_visible_rect().size).is_equal(Vector2(viewport))
		assert_array(findings).override_failure_message(
			"viewport %dx%d: %s" % [viewport.x, viewport.y, ", ".join(findings)]
		).is_empty()

