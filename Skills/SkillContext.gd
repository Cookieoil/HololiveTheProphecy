class_name SkillContext
extends RefCounted
## Runtime context passed to every EffectBlock.execute().
##   
## Three inter-block communication channels:
##   card_value     – mutable skill value (bonus damage adds here)
##   targets        – cached Unit targets shared across blocks
##   stored_value   – ephemeral int (e.g. discarded card value)
## Plus `camera_targets`, which is presentation only: a trailing self-effect overwrites the
## `targets` cache, and a camera reading that would frame the caster instead of the victim.

var caster: Unit
var targets: Array[Unit] = []
## The last set of units this skill picked or reached, kept for the camera cue that frames the
## action. Untouched by a `caster`/`none` block, so a shield gained after a hit cannot move the
## shot off what the hit landed on.
var camera_targets: Array[Unit] = []

var card: Card ## Null for enemy skills (they use dices)
var is_merged: bool = false 
var game_state: GameState

var card_value: int = 0
var stored_value: int = 0

## Async: `func(count: int, filter: Callable) -> Array[Unit]`. Asks the player to pick.
var pick_n_target: Callable = Callable()
## Async: `func(count: int, filter: Callable) -> Array[Card]`. Asks the player to pick.
var pick_n_card: Callable = Callable()
## Async: `func(cards: Array[Card]) -> void`. Presentation cue for cards the game
## selected automatically, so the player can see them even though no prompt was shown.
var flash_cards: Callable = Callable()
## Sync: `func(message: String) -> void`.
var log_message: Callable = Callable()

func _init(p_caster: Unit, p_card: Card, p_state: GameState) -> void:
	caster = p_caster
	card = p_card
	game_state = p_state
	if p_card:
		card_value = p_card.get_effective_value()
		is_merged = p_card.is_merged
	else:
		card_value = 0
		is_merged = false

func log(msg: String) -> void:
	if log_message.is_valid():
		log_message.call(msg)


## The units a camera cue should frame: what this skill reached, falling back to the target
## cache for a skill whose only targeting block was one of the cached modes.
func camera_focus() -> Array[Unit]:
	if not camera_targets.is_empty():
		return camera_targets
	return targets


## One combat number resolved through the run's modifier pipeline, with this skill's own
## caster, target and card already attached. A context with no run behind it - a lone caster
## in a unit test - returns `base`, so a block never needs a null check of its own.
## @param kind   one of the `ModifierQuery` kind constants (DAMAGE, SHIELD, HEAL, ...)
## @param base   the number the effect asked for
## @param target who it lands on, when the number has a target
func modified(kind: StringName, base: int, target: Unit = null) -> int:
	if game_state == null:
		return base
	return game_state.modified_value(kind, base, caster, target, card)


## Runs one lifecycle hook for the run this skill is resolving in, and writes whatever its
## observers produced to the battle log. `HookEvent` says what each hook means; the skill only
## has to say when it happened.
func note_hook(event: HookEvent) -> void:
	if game_state == null or event == null:
		return
	for record: Dictionary in game_state.dispatch_hook(event):
		self.log(str(record.get("text", "")))
