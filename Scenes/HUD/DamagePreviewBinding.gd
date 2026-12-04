class_name DamagePreviewBinding
extends RefCounted
## Shows what the skill a player is aiming would take off its targets, before it resolves.
##
## The numbers come from `CombatDamagePreview`, which mutates nothing, and the pixels are
## drawn by `UnitHealthBar` (the projected drain and the lethal pulse). What lives here is
## the mapping from a Unit to the widget drawing it: the binding is handed the lookup and
## the state read as callables by BattleOverlayController, so it owns no scene, holds no
## node reference and a wave rebuild can never leave a ghost on a freed portrait.
##
## Behind a staged flag: `combat_damage_preview` in `Data/json/features.json`. Off for a
## run means a hover shows the callout alone, exactly as it shipped.

#region Constants
## Staged flag that bounds the preview (Data/json/features.json).
const FLAG_NAME: String = "combat_damage_preview"
#endregion

#region Public Variables
## Answers `func(unit: Unit) -> UnitUI`. Handed down, never walked to.
var unit_ui_lookup: Callable = Callable()
## Answers `func() -> GameState`.
var state_lookup: Callable = Callable()
#endregion

#region Private Variables
var _shown: Array[Unit] = []
#endregion


#region Public Methods
## Wires the binding to the board it reports on.
## @param p_unit_ui_lookup - `func(unit: Unit) -> UnitUI`, null when the unit is off board
## @param p_state_lookup   - `func() -> GameState`
func setup(p_unit_ui_lookup: Callable, p_state_lookup: Callable) -> void:
	unit_ui_lookup = p_unit_ui_lookup
	state_lookup = p_state_lookup


## Projects the card `card` played on `unit` onto every unit on the other side.
## @return true when at least one bar is showing a projection
func preview_card(unit: Unit, card: Card) -> bool:
	var state: GameState = _state()
	if state == null or unit == null or card == null or not _active(state):
		clear()
		return false
	var skill: SkillData = unit.data.skill_1 if card.is_odd() else unit.data.skill_2
	return _apply(CombatDamagePreview.preview_card(skill, unit, card, state, _opponents(state, unit)))


## Projects `unit`'s Ultimate onto the other side, the damage it would do if cast now.
func preview_ultimate(unit: Unit) -> bool:
	var state: GameState = _state()
	if state == null or unit == null or unit.data == null or unit.data.ultimate == null:
		clear()
		return false
	if not _active(state):
		clear()
		return false
	var result: Dictionary = CombatDamagePreview.preview(
		unit.data.ultimate, unit, 0, false, state, _opponents(state, unit)
	)
	return _apply(result)


## Projects an enemy's intent onto the player's living allies.
func preview_intent(intent: EnemyIntent) -> bool:
	var state: GameState = _state()
	if state == null or intent == null or not _active(state):
		clear()
		return false
	return _apply(CombatDamagePreview.preview_intent(intent, state, state.get_living_allies()))


## Releases every bar this binding projected, so the board reads as it is again.
func clear() -> void:
	for unit: Unit in _shown:
		if unit == null:
			continue
		var uui: UnitUI = _unit_ui(unit)
		if uui != null and uui.health_bar != null:
			uui.health_bar.clear_damage_preview()
	_shown.clear()


## True while at least one bar is showing a projection.
func is_showing() -> bool:
	return not _shown.is_empty()
#endregion


#region Private Methods
func _apply(result: Dictionary) -> bool:
	clear()
	var raw_rows: Variant = result.get("rows", {})
	if not (raw_rows is Dictionary):
		return false
	var rows: Dictionary = raw_rows
	for raw_unit: Variant in rows.keys():
		if not (raw_unit is Unit):
			continue
		var unit: Unit = raw_unit
		var uui: UnitUI = _unit_ui(unit)
		if uui == null or uui.health_bar == null:
			continue
		var raw_row: Variant = rows[raw_unit]
		if not (raw_row is Dictionary):
			continue
		var row: Dictionary = raw_row
		uui.health_bar.set_damage_preview(row)
		_shown.append(unit)
	return not _shown.is_empty()


func _opponents(state: GameState, unit: Unit) -> Array[Unit]:
	return state.get_living_enemies() if unit.is_ally else state.get_living_allies()


func _unit_ui(unit: Unit) -> UnitUI:
	if unit == null or not unit_ui_lookup.is_valid():
		return null
	var raw: Variant = unit_ui_lookup.call(unit)
	if raw is UnitUI:
		var uui: UnitUI = raw
		return uui
	return null


func _state() -> GameState:
	if not state_lookup.is_valid():
		return null
	var raw: Variant = state_lookup.call()
	if raw is GameState:
		var live_state: GameState = raw
		return live_state
	return null


func _active(state: GameState) -> bool:
	return FeatureFlags.is_active(state.flags, FLAG_NAME)
#endregion
