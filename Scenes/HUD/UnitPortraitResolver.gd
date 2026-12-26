class_name UnitPortraitResolver
extends RefCounted
## Finds the portrait a Moxie orb (or a rail badge) shows for one unit.
##
## Split out of `Scenes/HUD/BattleOverlayController.gd`: reading a portrait is a lookup over
## the unit's data, the `UnitUI` node and finally its sprite, and the controller is the scene's
## wiring seam - the walk it does not need to hold. Static and node-free, so a test can resolve
## a portrait without mounting a battle.

#region Constants
## Properties a unit's data may carry the portrait under, most specific first.
const DATA_PROPS: Array[String] = ["portrait", "avatar", "icon", "unit_portrait", "texture"]
## Properties the `UnitUI` node itself may expose it under.
const UI_PROPS: Array[String] = ["portrait", "portrait_texture"]
## A chrome node's name says it is not the character: an intent, a shield, a status, an icon.
const CHROME_HINTS: Array[String] = ["intent", "shield", "status", "icon"]
## A texture smaller than this is a badge, not the character's art.
const MIN_TEXTURE_EDGE: float = 32.0
#endregion


#region Public Methods
## The portrait for `unit`, or null when neither the model, the node nor its art carries one.
static func for_unit(unit: Unit, uui: UnitUI) -> Texture2D:
	if unit != null and unit.data != null:
		for prop: String in DATA_PROPS:
			var raw: Variant = unit.data.get(prop)
			if raw is Texture2D:
				var from_data: Texture2D = raw
				return from_data
	if uui == null or not is_instance_valid(uui):
		return null
	for prop: String in UI_PROPS:
		var raw: Variant = uui.get(prop)
		if raw is Texture2D:
			var from_ui: Texture2D = raw
			return from_ui
	return from_node(uui)


## The portrait under `root`, walked node by node. Public so a test can pin the walk - which
## sprite counts, which chrome node is skipped - without mounting a battle.
static func from_node(root: Node) -> Texture2D:
	if root == null:
		return null
	return _find_in_node(root)
#endregion


#region Private Methods
static func _find_in_node(root: Node) -> Texture2D:
	for child: Node in root.get_children():
		if _is_chrome_node(child):
			continue
		var own: Texture2D = _texture_of(child)
		if own != null:
			return own
		var nested: Texture2D = _find_in_node(child)
		if nested != null:
			return nested
	return null


# CHROME: a node named for an intent, a shield, a status or an icon is never the portrait.
static func _is_chrome_node(node: Node) -> bool:
	var node_name: String = node.name.to_lower()
	for hint: String in CHROME_HINTS:
		if node_name.contains(hint):
			return true
	return false


static func _texture_of(node: Node) -> Texture2D:
	if node is AnimatedSprite2D:
		return _animation_frame(node as AnimatedSprite2D)
	if node is Sprite2D:
		return _sprite_texture(node as Sprite2D)
	if node is TextureRect:
		return _rect_texture(node as TextureRect)
	return null


static func _animation_frame(sprite: AnimatedSprite2D) -> Texture2D:
	if sprite.sprite_frames == null:
		return null
	var animation: StringName = sprite.animation
	if not sprite.sprite_frames.has_animation(animation):
		var names: PackedStringArray = sprite.sprite_frames.get_animation_names()
		if names.is_empty():
			return null
		animation = names[0]
	if not sprite.sprite_frames.has_animation(animation):
		return null
	if sprite.sprite_frames.get_frame_count(animation) <= 0:
		return null
	return sprite.sprite_frames.get_frame_texture(animation, 0)


static func _sprite_texture(sprite: Sprite2D) -> Texture2D:
	if sprite.texture == null:
		return null
	if not (sprite.hframes > 1 or sprite.vframes > 1 or sprite.region_enabled):
		return sprite.texture
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = sprite.texture
	if sprite.region_enabled:
		atlas.region = sprite.region_rect
	else:
		var frame_width: float = sprite.texture.get_width() / float(maxi(1, sprite.hframes))
		var frame_height: float = sprite.texture.get_height() / float(maxi(1, sprite.vframes))
		atlas.region = Rect2(0.0, 0.0, frame_width, frame_height)
	return atlas


static func _rect_texture(rect: TextureRect) -> Texture2D:
	if rect.texture == null or rect.size.x < MIN_TEXTURE_EDGE or rect.size.y < MIN_TEXTURE_EDGE:
		return null
	return rect.texture
#endregion
