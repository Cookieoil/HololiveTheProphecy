class_name BattleOverlayControllerTest
extends GdUnitTestSuite
## Locks how the overlay finds the scene it belongs to. `BattleOverlay` is a node in
## BattleScene.tscn, so the scene root owns it and the entity rows
## (`EntityOverlay/AlliesRow` and `EntityOverlay/EnemiesRow`) are resolved from that
## root: `owner` by default, or the `scene_root` a test injects.
##
## What it must never do is walk up into whatever happens to be its parent. A node that
## merely contains the controller does not get to decide which rows the battle binds, so
## the rows are resolved from an owned scene root or not at all.

const OVERLAY_SCENE_PATH: String = "res://Scenes/HUD/BattleOverlayController.tscn"


func _make_scene_root() -> Node:
	var root: Node = Node.new()
	var overlay: CanvasLayer = CanvasLayer.new()
	overlay.name = "EntityOverlay"
	for row_name: String in ["AlliesRow", "EnemiesRow"]:
		var row: HBoxContainer = HBoxContainer.new()
		row.name = row_name
		overlay.add_child(row)
	root.add_child(overlay)
	add_child(root)
	return root


func _instantiate_controller() -> BattleOverlayController:
	var packed: PackedScene = load(OVERLAY_SCENE_PATH) as PackedScene
	return packed.instantiate() as BattleOverlayController


func _make_controller() -> BattleOverlayController:
	var controller: BattleOverlayController = _instantiate_controller()
	add_child(controller)
	return controller


func _texture(width: int = 8, height: int = 8) -> Texture2D:
	var image: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 0.5, 0.25, 1.0))
	return ImageTexture.create_from_image(image)


func _row_holder() -> Node:
	var holder: Node = Node.new()
	add_child(holder)
	return holder


## The orb rails borrow the portrait the battle row already draws, because the unit list
## carries no art of its own. Whatever the row holds, this is what it can find: an
## animation frame, a slice of a sprite sheet, a plain sprite or a big enough TextureRect,
## and a plain texture is handed over as-is rather than copied into an atlas.
func test_the_portrait_lookup_understands_every_row_shape() -> void:
	var controller: BattleOverlayController = _make_controller()
	var source: Texture2D = _texture(16, 16)

	var animated_row: Node = _row_holder()
	var frames: SpriteFrames = SpriteFrames.new()
	frames.add_animation(&"idle")
	frames.add_frame(&"idle", source)
	var animated: AnimatedSprite2D = AnimatedSprite2D.new()
	animated.sprite_frames = frames
	animated.animation = &"idle"
	animated_row.add_child(animated)
	assert_object(controller._find_character_texture_in_node(animated_row)).is_equal(source)

	var sheet_row: Node = _row_holder()
	var sheet: Sprite2D = Sprite2D.new()
	sheet.texture = _texture(16, 8)
	sheet.hframes = 2
	sheet_row.add_child(sheet)
	var sliced: Texture2D = controller._find_character_texture_in_node(sheet_row)
	assert_bool(sliced is AtlasTexture).is_true()
	if sliced is AtlasTexture:
		var atlas: AtlasTexture = sliced
		assert_object(atlas.atlas).is_equal(sheet.texture)
		assert_float(atlas.region.size.x).is_equal_approx(8.0, 0.01)

	var plain_row: Node = _row_holder()
	var plain: Sprite2D = Sprite2D.new()
	plain.texture = source
	plain_row.add_child(plain)
	assert_object(controller._find_character_texture_in_node(plain_row)).is_equal(source)


func test_the_portrait_lookup_ignores_the_intent_and_status_chrome() -> void:
	var controller: BattleOverlayController = _make_controller()
	var chrome: Texture2D = _texture(64, 64)
	var row: Node = _row_holder()
	for name_value: String in ["IntentIcon", "ShieldBar", "StatusGrid", "IconRow"]:
		var decoy: TextureRect = TextureRect.new()
		decoy.name = name_value
		decoy.texture = chrome
		decoy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		decoy.size = Vector2(64.0, 64.0)
		row.add_child(decoy)
	assert_object(controller._find_character_texture_in_node(row)).is_null()

	var wrapper: MarginContainer = MarginContainer.new()
	wrapper.name = "BodyVBox"
	row.add_child(wrapper)
	var small: TextureRect = TextureRect.new()
	small.texture = chrome
	small.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	small.size = Vector2(16.0, 16.0)
	wrapper.add_child(small)
	assert_object(controller._find_character_texture_in_node(row)).is_null()

	var portrait: TextureRect = TextureRect.new()
	portrait.texture = chrome
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.size = Vector2(40.0, 40.0)
	wrapper.add_child(portrait)
	assert_object(controller._find_character_texture_in_node(row)).is_equal(chrome)


func test_injected_scene_root_binds_both_entity_rows() -> void:
	var root: Node = _make_scene_root()
	var controller: BattleOverlayController = _make_controller()
	controller.scene_root = root

	controller._auto_bind_scene_rows()

	assert_object(controller._allies_row).is_equal(root.get_node("EntityOverlay/AlliesRow"))
	assert_object(controller._enemies_row).is_equal(root.get_node("EntityOverlay/EnemiesRow"))


## The rows sit one node up in this tree - exactly where the removed upward walk used to
## look - and they are still not taken: row binding comes from an owned scene root,
## never from the parent a node happens to be dropped under.
func test_an_unowned_parent_does_not_supply_the_rows() -> void:
	var host: Node = _make_scene_root()
	var controller: BattleOverlayController = _instantiate_controller()
	host.add_child(controller)

	controller._auto_bind_scene_rows()

	assert_object(controller._allies_row).is_null()
	assert_object(controller._enemies_row).is_null()


## The rails, both orb rails and the tooltip widgets are the overlay scene, so the rail geometry
## and the `%` bindings cannot drift back into code.
func test_the_scene_owns_both_rails_and_the_tooltip_widgets() -> void:
	var controller: BattleOverlayController = _make_controller()
	var rails_layer: CanvasLayer = controller.get_node("MoxieRailsLayer") as CanvasLayer
	var tooltip_layer: CanvasLayer = controller.get_node("TooltipLayer") as CanvasLayer
	assert_object(rails_layer).is_not_null()
	assert_object(tooltip_layer).is_not_null()
	if rails_layer == null or tooltip_layer == null:
		return
	var enemy_rail: VBoxContainer = rails_layer.get_node("EnemyMoxieRail") as VBoxContainer
	var ally_rail: VBoxContainer = rails_layer.get_node("AllyMoxieRail") as VBoxContainer
	assert_object(enemy_rail).is_equal(controller._enemy_rail)
	assert_object(ally_rail).is_equal(controller._ally_rail)
	for rail: VBoxContainer in [enemy_rail, ally_rail]:
		assert_int(rail.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
		assert_int(rail.alignment).is_equal(BoxContainer.ALIGNMENT_CENTER)
		assert_float(rail.offset_right - rail.offset_left).is_greater_equal(
			MoxieOrbUI.MEDALLION_SIZE.x
		)
	assert_float(enemy_rail.anchor_left).is_equal_approx(0.0, 0.001)
	assert_float(ally_rail.anchor_left).is_equal_approx(1.0, 0.001)
	assert_float(ally_rail.offset_right).is_equal_approx(-enemy_rail.offset_left, 0.01)
	assert_object(controller.get_skill_tooltip()).is_equal(
		tooltip_layer.get_node("SkillTooltipPopup")
	)
	assert_object(controller.get_keyword_stack()).is_equal(
		tooltip_layer.get_node("KeywordTooltipStack")
	)
