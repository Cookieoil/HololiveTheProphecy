class_name TooltipDisciplineTest
extends GdUnitTestSuite
## Locks the authoring rule in `.cline/rules/ui.md`: a tooltip is earned, and the chrome a
## player already reads never explains itself again.
##
## Two halves. The delay half pins that a tip carrying hidden state opens inside the short cap
## whatever stop the player picked, because a definition is read mid-decision. The label half
## mounts the battle and the options window and refuses a slab over a footer key, a close key,
## the End Turn plate, or any button whose whole tooltip is its own word.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SETTINGS_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"
## The General page's records, pointed at a folder this suite never creates, so a setting
## stored on the machine running the gate never reaches a battle these tests mount.
const GENERAL_DIR: String = "user://_tooltip_discipline_general"
## Buttons whose word is the whole story: the window's footer, a close key or the plate that
## hands the turn over carries no slab.
const CHROME_LABELS: Array[String] = [
	"X", "×", "Close", "Apply", "Cancel", "Restore Defaults", EndTurnButton.TEXT_SOURCE,
]
#endregion


#region Harness
func after_test() -> void:
	TooltipProfile.reset()


func _make_control(payload: String, essential: bool) -> Control:
	var control: Control = Control.new()
	add_child(control)
	auto_free(control)
	control.tooltip_text = payload
	if essential:
		control.set_meta(HudTooltipOverlay.TOOLTIP_ESSENTIAL_META, true)
	return control


# WALK: every Button under the root, so a slab over a key the player reads cannot hide.
func _label_repeats(root: Node, into: PackedStringArray) -> void:
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		var button: Button = node as Button
		if button != null:
			var label: String = button.text.strip_edges()
			var payload: String = button.tooltip_text.strip_edges()
			if not label.is_empty() and not payload.is_empty():
				if CHROME_LABELS.has(label):
					into.append("%s carries a slab over its own label" % str(button.get_path()))
				elif payload == label:
					into.append("%s repeats its own label" % str(button.get_path()))
		for child: Node in node.get_children():
			pending.append(child)
#endregion


#region The delay a hidden-state tip earns
func test_a_hidden_state_tip_never_waits_the_relaxed_stop() -> void:
	TooltipProfile.set_hover_delay(TooltipSettings.DELAYS[TooltipSettings.DELAYS.size() - 1])
	var essential: Control = _make_control("Shield\nAbsorbs damage.", true)
	assert_float(HudTooltipOverlay._delay_for(essential)).is_equal(
		HudTooltipOverlay.ESSENTIAL_MAX_DELAY_SEC
	)

	var plain: Control = _make_control("Menu\nOpen the options.", false)
	assert_float(HudTooltipOverlay._delay_for(plain)).is_equal(
		TooltipSettings.DELAYS[TooltipSettings.DELAYS.size() - 1]
	)


func test_the_instant_stop_opens_every_tip_at_once() -> void:
	TooltipProfile.set_hover_delay(0.0)
	var essential: Control = _make_control("Shield\nAbsorbs damage.", true)
	var plain: Control = _make_control("Menu\nOpen the options.", false)
	assert_float(HudTooltipOverlay._delay_for(essential)).is_equal(0.0)
	assert_float(HudTooltipOverlay._delay_for(plain)).is_equal(0.0)
#endregion


#region The chrome that explains itself
func test_a_labelled_control_never_explains_itself_twice() -> void:
	var problems: PackedStringArray = PackedStringArray()
	var packed_scene: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed_scene).is_not_null()
	if packed_scene == null:
		return
	var scene: BattleScene = packed_scene.instantiate() as BattleScene
	scene.language_settings_path_override = GENERAL_DIR.path_join("language.json")
	add_child(scene)
	auto_free(scene)
	_label_repeats(scene, problems)

	var packed_popup: PackedScene = load(SETTINGS_SCENE_PATH) as PackedScene
	assert_object(packed_popup).is_not_null()
	if packed_popup == null:
		return
	var popup: SettingsPopup = packed_popup.instantiate() as SettingsPopup
	add_child(popup)
	auto_free(popup)
	popup.refresh_hotkeys(HotkeySettings.new(GENERAL_DIR.path_join("hotkeys.json")))
	popup.refresh_graphics(GraphicsSettings.new(), [])
	popup.refresh_accessibility(AccessibilitySettings.new())
	popup.open_with(AudioSettings.new(GENERAL_DIR.path_join("audio.json")).to_dict())
	_label_repeats(popup, problems)

	assert_str("\n".join(problems)).is_empty()


## The two plates at the bottom of the hand: the visible word carries the action, so only the
## one with a rule behind it (Convert's action-for-merge trade) keeps a tip.
func test_the_plates_carry_only_the_tip_with_a_rule_behind_it() -> void:
	var packed_scene: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed_scene).is_not_null()
	if packed_scene == null:
		return
	var scene: BattleScene = packed_scene.instantiate() as BattleScene
	scene.language_settings_path_override = GENERAL_DIR.path_join("language.json")
	add_child(scene)
	auto_free(scene)
	var end_turn: Control = scene.get_node_or_null("HUD/EndTurnAnchor/EndTurnButton") as Control
	var convert_plate: Control = scene.get_node_or_null("HUD/EndTurnAnchor/ConvertButton") as Control
	assert_object(end_turn).is_not_null()
	assert_object(convert_plate).is_not_null()
	if end_turn == null or convert_plate == null:
		return
	assert_str(end_turn.tooltip_text).is_empty()
	assert_bool(HudTooltipOverlay.is_essential(convert_plate)).is_true()
	assert_str(convert_plate.tooltip_text).contains("\n")
#endregion
