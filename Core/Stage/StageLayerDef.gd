class_name StageLayerDef
extends Resource
## One plane of the battle stage: a texture, how strongly it separates from the
## camera, and where it sits before the camera moves.
##
## `depth` is the whole idea of the multi-plane look. A plane at 0 never moves when
## the camera does, so it reads as infinitely far away. A plane at 1.0 travels with
## the camera and reads as the ground the units stand on. Above 1.0 it rushes past
## them and reads as foreground framing. Every other field is placement.
##
## Pure data on purpose: Scenes/BattleScene/BattleStage.gd turns a list of these
## into node trees, and Core/Stage/BattleCameraRig.gd does the parallax arithmetic
## against the same `depth`, so the two can be unit-tested apart from any scene.

#region Enums
## Where the plane's own edge is pinned inside the viewport.
enum Anchor {
	TOP = 0,
	CENTER = 1,
	BOTTOM = 2,
}
#endregion

#region Exports
@export var texture: Texture2D
## How much of the camera's travel this plane takes. 0 is sky-at-infinity, 1.0 is the
## unit row, above 1.0 is foreground framing that slides past faster than the board.
@export_range(0.0, 3.0, 0.01) var depth: float = 1.0
## The plane's own magnification of its source texture, before the camera zooms.
@export_range(0.1, 16.0, 0.05) var scale_factor: float = 1.0
@export var anchor: Anchor = Anchor.BOTTOM
## Pixels the plane is nudged by after anchoring and before the camera moves it.
@export var offset: Vector2 = Vector2.ZERO
@export var tint: Color = Color.WHITE
## Horizontal copies laid side by side. 0 asks for exactly as many as the worst-case
## camera travel needs, so a plane never runs out of art at the edge of a cut.
@export var copies: int = 0
## Drawn over the unit row instead of behind it. A foreground plane must never be a
## Control: Scenes/BattleScene/BattleStage.gd draws these as Node2D so they cannot
## swallow a click meant for a card.
@export var in_front: bool = false
## Keep the source texture's pixels crisp instead of smoothing them at 1x-4x. Pixel-art
## planes want this; a painted plane wants it off.
@export var nearest: bool = true
#endregion

#region Public Methods
## The plane's size in viewport pixels once `scale_factor` is applied.
func plane_size() -> Vector2:
	if texture == null:
		return Vector2.ZERO
	return Vector2(texture.get_width(), texture.get_height()) * scale_factor


## Where the plane sits before the camera moves it, given the viewport it is drawn on.
## The anchor decides which edge is pinned, so a bottom-anchored row of buildings keeps
## its baseline on the ground line however tall the source art is.
func anchored_position(viewport: Vector2) -> Vector2:
	var size: Vector2 = plane_size()
	var position: Vector2
	match anchor:
		Anchor.TOP:
			position = Vector2(viewport.x * 0.5, size.y * 0.5)
		Anchor.CENTER:
			position = viewport * 0.5
		_:
			position = Vector2(viewport.x * 0.5, viewport.y - size.y * 0.5)
	return position + offset


## How many side-by-side copies the plane needs to still cover `viewport` after the
## camera has travelled `travel` pixels, at this plane's depth. An explicit `copies`
## wins, so a designer can pin a deliberate tiling.
func needed_copies(viewport: Vector2, travel: float) -> int:
	if copies > 0:
		return copies
	var width: float = plane_size().x
	if width <= 0.0:
		return 1
	var covered: float = viewport.x + 2.0 * travel * depth
	return maxi(1, ceili(covered / width))
#endregion