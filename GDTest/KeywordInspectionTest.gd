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
