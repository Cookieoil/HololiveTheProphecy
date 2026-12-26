class_name ConsentGateBinding
extends RefCounted
## The launch-time telemetry disclosure, and the outbox uploader behind it.
##
## Split out of `Scenes/BattleScene/BattleScene.gd` for the same reason the pause-menu and
## run-save bindings are: the scene stays the seam every subsystem hangs from, and this half
## needs it only for a canvas and a parent. What it owns is one launch-time decision and the
## one moment a finished run is safe to push - a finished battle, after `TelemetryManager.end_run`
## has sealed the run file, plus the launch pass that recovers what a crash left in the spool.
##
## The disclosure is shown once per *launch*, not once ever, so a returning player still sees
## what they are allowing and can change their mind; a scene reload ("Play Again") belongs to
## the same launch and is skipped by the popup's own flag. A headless run never blocks on a
## modal, which is what keeps the automated gates from hanging on it.

#region Constants
## Above the HUD, the tooltip layer, the tester palette, the options window and the pause menu,
## so nothing can draw over the one surface that owns the screen until it is answered.
const LAYER: int = UiLayers.CONSENT_GATE
const LAYER_NAME: String = "ConsentLayer"
const POPUP_NAME: String = "ConsentPopup"
const UPLOADER_NAME: String = "TelemetryUploader"
#endregion

#region Public Variables
## The disclosure itself, exposed because every playtest dismisses it by clicking the button a
## player clicks rather than by calling into it.
var popup: TelemetryConsentPopup
var layer: CanvasLayer
## Inert (no request at all) until `telemetry/endpoint` is configured, so a local-only build
## never talks to a network.
var uploader: TelemetryUploader
#endregion

#region Public Methods
## Builds the disclosure and its uploader. `path_override` points the player's stored answer at
## a throwaway file, so a capture or a playtest never overwrites the real one.
func setup(scene: Node, path_override: String = "") -> void:
	if scene == null:
		return
	layer = CanvasLayer.new()
	layer.name = LAYER_NAME
	layer.layer = LAYER
	scene.add_child(layer)

	popup = TelemetryConsentPopup.new()
	popup.name = POPUP_NAME
	if not path_override.is_empty():
		popup.consent = TelemetryConsent.load_from(path_override)
	layer.add_child(popup)

	uploader = TelemetryUploader.new()
	uploader.name = UPLOADER_NAME
	scene.add_child(uploader)
	EventBus.game_over.connect(_on_game_over)


## Shows the disclosure when it still has to be answered. Callers `await` this to hold the
## battle until the player decides, and the outbox is only drained after an explicit "Agree".
func run() -> void:
	if not should_prompt():
		_drain()
		return
	popup.open()
	await popup.decided
	_drain()


## True when this launch still has to ask. Headless runs never do.
func should_prompt() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if popup == null:
		return false
	return TelemetryConsentPopup.should_prompt_this_launch()
#endregion

#region Private Methods
func _drain() -> void:
	if uploader != null:
		uploader.drain()
#endregion

#region Signal Handlers
func _on_game_over(_victory: bool) -> void:
	_drain()
#endregion
