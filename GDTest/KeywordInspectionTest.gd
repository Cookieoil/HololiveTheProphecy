class_name KeywordInspectionTest
extends GdUnitTestSuite
## Locks the two surfaces a player points at, driven by real pointer input: the body of an open
## callout, and the body of the card it chained.
##
## The gesture here is a click, not a hover, and that is deliberate. `RichTextLabel` resolves its
## meta from the tracked cursor for `meta_hover_started`, and a headless run has no cursor to
## track, so a hover cannot be pushed into it from a test. A click arrives with its own position,
## which is the same route a finger and a pad take, so this suite proves the wiring every one of
## the three gestures ends in - and `GDTest/TooltipInspectionPlaytestTest.gd` drives the same
## click through the whole board.
##
## What is pinned here: a term is linked (the text carries the `[url=kw:...]` meta), the link is
## reachable with the pointer, and a callout that is closed for inspection never fires it at all
## - which is what keeps a card drag from being swallowed by the panel it opened.

#region Private Variables
var _clicks: Array[String] = []
var _driver: UiInteractionDriver
#endregion


func before_test() -> void:
	_clicks.clear()
	_driver = UiInteractionDriver.for_scene(self)


func after_test() -> void:
	_clicks.clear()


#region Helpers
func _make_callout(body: String) -> SkillTooltipPopup:
	var popup: SkillTooltipPopup = SkillTooltipPopup.new()
	add_child(popup)
	auto_free(popup)
	popup.keyword_clicked.connect(_on_clicked)
	popup.show_callout(
		{"header": "Ultimate", "subtitle": "", "body": body, "footer": "", "accent": Color.WHITE},
		Rect2(Vector2(200.0, 200.0), Vector2(40.0, 40.0))
	)
	return popup


func _make_stack(body: String, interactive: bool = true) -> KeywordTooltipStack:
	var stack: KeywordTooltipStack = KeywordTooltipStack.new()
	add_child(stack)
	auto_free(stack)
	stack.keyword_clicked.connect(_on_stack_clicked)
	stack.set_interactive(interactive)
	stack.show_keywords(
		[{"id": "true_damage", "title": "True Damage", "body": body, "depth": 0}],
		Rect2(Vector2(500.0, 200.0), Vector2(310.0, 90.0)),
		true
	)
	return stack


# The first glyph of a body, which is where a one-word fixture puts its only link.
func _body_point(body: RichTextLabel) -> Vector2:
	var area: Rect2 = body.get_global_rect()
	return Vector2(area.position.x + 2.0, area.position.y + 8.0)


func _body_of(stack: KeywordTooltipStack) -> RichTextLabel:
	var found: Array[Node] = stack.find_children("*", "RichTextLabel", true, false)
	if found.is_empty():
		return null
	return found[0] as RichTextLabel


func _on_clicked(keyword_id: String) -> void:
	_clicks.append(keyword_id)


func _on_stack_clicked(keyword_id: String, _depth: int) -> void:
	_clicks.append(keyword_id)
#endregion


#region The callout body
## A linked term in the callout is reachable with the pointer, and it names itself.
func test_clicking_a_linked_term_in_the_callout_announces_it() -> void:
	var popup: SkillTooltipPopup = _make_callout(KeywordGlossary.linkify("Gloom"))
	popup.set_interactive(true)
	assert_str(popup._body_rtl.text).contains("[url=kw:gloom]")

	_driver.click_at(_body_point(popup._body_rtl))
	await get_tree().process_frame
	assert_array(_clicks).contains_exactly(["gloom"])


## A body the player has not asked to inspect must not take the pointer at all, or a drop aimed
## through the panel would land on nothing. This is the state a card drag leaves it in.
func test_a_callout_that_is_not_interactive_never_announces_a_term() -> void:
	var popup: SkillTooltipPopup = _make_callout(KeywordGlossary.linkify("Gloom"))
	assert_bool(popup.is_interactive()).is_false()

	_driver.click_at(_body_point(popup._body_rtl))
	await get_tree().process_frame
	assert_array(_clicks).is_empty()


## Which surface the pointer is on is what keeps a term's card honest: the words are the only
## place a link exists, so this has to answer "inside the prose" and "off it" - and answer nothing
## at all while the panel is closed to the pointer.
func test_only_the_words_count_as_being_on_a_term() -> void:
	var popup: SkillTooltipPopup = _make_callout(KeywordGlossary.linkify("Gloom"))
	popup.set_interactive(true)
	var words: Rect2 = popup._body_rtl.get_global_rect()
	assert_bool(popup.is_pointer_on_body(words.get_center())).is_true()
	assert_bool(popup.is_pointer_on_body(Vector2(words.position.x - 12.0, words.get_center().y))).is_false()
	assert_bool(popup.is_pointer_on_body(Vector2(words.get_center().x, words.end.y + 12.0))).is_false()

	popup.set_interactive(false)
	assert_bool(popup.is_pointer_on_body(words.get_center())).is_false()
#endregion


#region The card body
## A definition that names another term links it too, so the chain can be followed one hop
## further without leaving the panel.
func test_clicking_a_linked_term_in_a_card_announces_it() -> void:
	var stack: KeywordTooltipStack = _make_stack(KeywordGlossary.linkify("Shield"))
	var body: RichTextLabel = _body_of(stack)
	assert_object(body).is_not_null()
	if body == null:
		return
	assert_str(body.text).contains("[url=kw:shield]")

	_driver.click_at(_body_point(body))
	await get_tree().process_frame
	assert_array(_clicks).contains_exactly(["shield"])


## A stack that has not been opened for inspection is inert, which is the state it is left in
## while the callout is only being previewed by a drag.
func test_a_card_that_is_not_interactive_never_announces_a_term() -> void:
	var stack: KeywordTooltipStack = _make_stack(KeywordGlossary.linkify("Shield"), false)
	var body: RichTextLabel = _body_of(stack)
	assert_object(body).is_not_null()
	if body == null:
		return
	_driver.click_at(_body_point(body))
	await get_tree().process_frame
	assert_array(_clicks).is_empty()
#endregion


#region The ally kit
## An ally's kit is one panel naming both slots, and the `[Value]` a held card would decide keeps
## its own words instead of being printed as the number 0 - "Deal Value damage" is true, "Deal 0
## damage" is not.
func test_an_ally_kit_names_both_slots_and_leaves_the_value_unresolved() -> void:
	var data: Dictionary = SkillPreviewFormatter.build_ally_skills_data(
		_ally(), _kit_state(), null, "A2"
	)
	assert_bool(data.is_empty()).is_false()
	var body: String = _string_of(data, "body")
	assert_str(_string_of(data, "header")).is_equal("A2 • Coach")
	assert_str(body).contains("Skill 1 (Odd)")
	assert_str(body).contains("Skill 2 (Even)")
	assert_str(body).contains("[color=%s]Value[/color]" % SkillPreviewFormatter.COL_NUM)
	assert_bool(body.contains("0 damage")).is_false()
	assert_str(body).contains("Merged: Draw 1 card.")


## The words the kit prints are the ones that open a card, so the hole this closes - an ally's
## skills naming terms nothing could explain - is closed by the panel itself.
func test_an_ally_kit_links_the_terms_either_slot_names() -> void:
	var data: Dictionary = SkillPreviewFormatter.build_ally_skills_data(
		_ally(), _kit_state(), null, ""
	)
	var body: String = _string_of(data, "body")
	assert_str(body).contains("[url=kw:gloom]")
	assert_str(body).contains("[url=kw:shield]")
	var raw: Variant = data.get("keywords", [])
	if raw is Array:
		var cards: Array = raw
		assert_int(cards.size()).is_equal(2)


## A unit with nothing to explain opens nothing.
func test_an_ally_kit_with_no_skills_is_empty() -> void:
	var data: Dictionary = SkillPreviewFormatter.build_ally_skills_data(
		Unit.new(UnitData.new()), _kit_state(), null, "A1"
	)
	assert_bool(data.is_empty()).is_true()


func _kit_state() -> GameState:
	var state: GameState = GameState.new()
	state.flags[SkillPreviewFormatter.KEYWORD_FLAG] = true
	return state


func _ally() -> Unit:
	var data: UnitData = UnitData.new()
	data.display_name = "Coach"
	var odd: SkillData = SkillData.new()
	odd.description = "Deal [Value] damage to an enemy and apply 2 Gloom."
	odd.merged_description = "Merged: Draw 1 card."
	var even: SkillData = SkillData.new()
	even.description = "Give all allies [Value - 1] Shield."
	data.skill_1 = odd
	data.skill_2 = even
	return Unit.new(data)


func _string_of(data: Dictionary, key: String) -> String:
	return str(data.get(key, ""))
#endregion
