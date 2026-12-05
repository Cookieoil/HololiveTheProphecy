class_name InventoryBonusView
extends VBoxContainer
## The squad bonus: what the items placed in the bag add to every ally, and - kept apart, because it
## is not a bonus - what they take off the enemy side.
##
## Drawn as the numbers themselves, one bare icon per stat with its name and signed value beside it,
## rather than as a sentence: the fold answers "what is this bag worth", and a sentence makes a
## player pick the numbers back out of prose. Rebuilt from the bag on every refresh, so an item that
## moves on the grid is answered in the same frame.
##
## Split out of the bag window for the reason the inspector and the tray were: the window already
## owns the grid, the gestures and the bench, and a readout that is rebuilt whole is easier to keep
## honest on its own. It reads the bag and never writes it.

#region Constants
const ROW_FONT_SIZE: int = 11
const ROW_SEPARATION: int = 4
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR

const KEY_EMPTY: String = "ui.inventory.summary.empty"
const SOURCE_EMPTY: String = "No bonus yet - place an item to share it."
const KEY_ENEMIES: String = "ui.inventory.summary.enemies"
const SOURCE_ENEMIES: String = "Enemy side"
#endregion

#region Public Variables
## The run whose bag is being read. Set by `setup`.
var state: GameState
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "InventoryBonus"
	add_theme_constant_override("separation", ROW_SEPARATION)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
#endregion

#region Public Methods
## Binds the view to `run` and redraws it.
func setup(run: GameState) -> void:
	state = run
	refresh()


## Redraws the numbers from the bag as it stands. Cheap enough to run on every change: it rebuilds a
## handful of tiles, never the bag.
func refresh() -> void:
	_clear()
	if state == null:
		return
	var definitions: Dictionary = state.item_definitions()
	var allies: Dictionary = state.inventory.totals_for_scope(definitions, ItemDefinition.SCOPE_ALLIES)
	var enemies: Dictionary = state.inventory.totals_for_scope(definitions, ItemDefinition.SCOPE_ENEMIES)
	if allies.is_empty() and enemies.is_empty():
		add_child(InventoryItemVisuals.wrapped_label(
			InventoryItemVisuals.copy(KEY_EMPTY, SOURCE_EMPTY), ROW_FONT_SIZE,
			SECTION_COLOR, "SummaryEmpty"
		))
		return
	if not allies.is_empty():
		var allied: Control = InventoryItemVisuals.stat_named_row(allies)
		allied.name = "BonusAllies"
		add_child(allied)
	if not enemies.is_empty():
		var caption: Label = InventoryItemVisuals.label(
			InventoryItemVisuals.copy(KEY_ENEMIES, SOURCE_ENEMIES), ROW_FONT_SIZE, SECTION_COLOR
		)
		caption.name = "BonusEnemiesCaption"
		add_child(caption)
		var hostile: Control = InventoryItemVisuals.stat_named_row(enemies)
		hostile.name = "BonusEnemies"
		add_child(hostile)
#endregion

#region Private Methods
func _clear() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
#endregion
