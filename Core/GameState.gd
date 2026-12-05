class_name GameState
extends RefCounted
## Pure game state. No nodes, no signals, no rendering.
## All mutation happens through methods that return result
## The presentation layer can react to.

const MAX_HAND_SIZE: int = 7
const ACTIONS_PER_TURN: int = 3
const MERGES_PER_TURN: int = 2

## Deck composition: [[value, count], ...]
const DEFAULT_DECKLIST: Array = [
	[2, 7],
	[3, 5],
	[5, 3],
]

## Active deck composition; replaced from config.json by GameManager.
var CURRENT_DECKLIST: Array = DEFAULT_DECKLIST.duplicate(true)
 ## Dice sides per turn index (0-based). Clamped at last entry.
var turn_dice_progression: Array[int] = [6, 10, 14, 18]
var dice_size_modifier: int = 0

## Runtime State
var allies: Array[Unit] = []
var enemies: Array[Unit] = []
var deck: Array[Card] = []
var hand: Array[Card] = []
var discard: Array[Card] = []
var played_this_turn: Array[Card] = []
var _merged_sources: Dictionary[Card, Array] = {}

## Draw cards
var max_hand_size: int = MAX_HAND_SIZE
var actions_per_turn: int = ACTIONS_PER_TURN
var merges_per_turn: int = MERGES_PER_TURN

enum WaveTransition { 
	FULL_TURN, 
	IMMEDIATE_SKIP
}

## JSON/config string -> WaveTransition (config.json stores readable names).
const WAVE_MODE_MAP: Dictionary = {
	"full_turn": WaveTransition.FULL_TURN,
	"immediate_skip": WaveTransition.IMMEDIATE_SKIP,
}

var wave_definitions: Array = []
var wave_transition_mode: int = WaveTransition.FULL_TURN
var actions_left: int = 0
var merges_left: int = 0
var next_skill_bonus: int = 0
var current_wave: int = 0
var turn_number: int = 0

## Deterministic run seed and the generator every shuffle and roll goes through, so
## a run can be replayed exactly from its seed (Array.shuffle() and the global RNG
## cannot be reproduced after the fact).
var run_seed: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _rng_streams: Dictionary = {}
## The staged feature flags that are ON for this run (name -> true), resolved by
## apply_config() from res://Data/json/features.json. Empty means no experiment is
## active, and an unknown flag is never active. See Core/FeatureFlags.gd.
var flags: Dictionary = {}
# The registry this run resolved from, and the overrides forced on it, kept so a
# tester tool can re-resolve mid-run instead of only at setup.
var _flag_definitions: Dictionary = {}
var _flag_overrides: Dictionary = {}

## The modifier pipeline every combat number and combat event goes through. It is held here
## rather than by the manager because the board is what it composes from, so the modifier list
## can never describe a board that has moved on. See Core/Hooks/HookPipeline.gd.
var hooks: HookPipeline = HookPipeline.new()
## Run-level modifiers: inventory items, turn buffs, anything that belongs to the run rather than
## to a unit. A unit's own modifiers - its statuses, its value modifier - are collected from the
## board on every evaluation, so they need no entry here.
var modifiers: Array[CombatModifier] = []

## The squad's shared bag. Everything *placed* in it changes every ally's numbers and a stash
## entry changes nothing, so what the squad gets is decided by what the player packed in. See
## Core/Inventory/GridInventory.gd.
var inventory: GridInventory = GridInventory.new()
var _item_definitions: Dictionary = {}


## Seeds the run's generator. Call before the deck is built.
func set_run_seed(value: int) -> void:
	run_seed = value
	rng.seed = value
	_rng_streams.clear()


## The generator `stream` draws from, cached per stream name so a purpose keeps its place in
## its own sequence. Returns the run's single `rng` - the pre-flag behaviour, byte for byte -
## unless the staged `named_rng_streams` flag is on for this run; a new seed (set_run_seed)
## derives every stream again.
func rng_for(stream: String) -> RandomNumberGenerator:
	if not FeatureFlags.is_active(flags, RunRng.FLAG):
		return rng
	var cached: Variant = _rng_streams.get(stream, null)
	if cached is RandomNumberGenerator:
		var existing: RandomNumberGenerator = cached
		return existing
	var created: RandomNumberGenerator = RunRng.make_stream(run_seed, stream)
	_rng_streams[stream] = created
	return created


## Seeded Fisher-Yates so a shuffle is reproducible from `run_seed`.
func shuffle_cards(cards: Array[Card]) -> void:
	var generator: RandomNumberGenerator = rng_for(RunRng.STREAM_DECK)
	for index: int in range(cards.size() - 1, 0, -1):
		var swap_index: int = generator.randi_range(0, index)
		var held: Card = cards[index]
		cards[index] = cards[swap_index]
		cards[swap_index] = held


## Seeded Fisher-Yates for units (enemy targeting), mirroring shuffle_cards.
func shuffle_units(units: Array[Unit]) -> void:
	var generator: RandomNumberGenerator = rng_for(RunRng.STREAM_ENEMY_TARGET)
	for index: int in range(units.size() - 1, 0, -1):
		var swap_index: int = generator.randi_range(0, index)
		var held: Unit = units[index]
		units[index] = units[swap_index]
		units[swap_index] = held

#region Initialisation
## Clear all allies from previous round, 
## then add the allies into the allies unit array
## @param Array[UnitData] - an array contains all unit data
func initialize_allies(ally_data: Array[UnitData]) -> void:
	allies.clear()
	for i: int in ally_data.size():
		var u: Unit = Unit.new(ally_data[i], i)
		allies.append(u)

## Clear all enemies from previous round, 
## then add the enemies into the enemies unit array
## @param Array[UnitData] - an array contains all unit data
func initialize_enemies(enemy_data: Array[UnitData]) -> void:
	enemies.clear()
	for i: int in enemy_data.size():
		var u: Unit = Unit.new(enemy_data[i], i)
		u.is_ally = false
		enemies.append(u)

## Clear are current cards in game
## Create a new deck with new default cards
## Numbers are coerced with int() because JSON parses every number as float.
## @param Array - an array contains all default cards (number count and value)
func build_deck(decklist: Array = CURRENT_DECKLIST) -> void:
	Card.reset_id_counter()
	deck.clear()
	hand.clear()
	discard.clear()
	played_this_turn.clear()
	_merged_sources.clear()
	for entry: Variant in decklist:
		if not (entry is Array):
			continue
		var pair: Array = entry
		if pair.size() < 2:
			continue
		var value: int = _to_int(pair[0], 0)
		var count: int = _to_int(pair[1], 0)
		for i: int in count:
			deck.append(Card.new(value))
	shuffle_cards(deck)
	
func set_dice_progression(prog: Array[int]) -> void:
	if not prog.is_empty(): turn_dice_progression.assign(prog)

#endregion

#region Card Operations
## Draw cards in hand up to count. 
## Returns the cards drawn.
## Reshuffle when the deck runs out, then clear the discard pile.
## Add the new drawn card into the draw list and hand.
## @param int - the amount of cards drawn
## @return Array[Card] - an array of drawn cards
func draw_n_cards(count: int) -> Array[Card]:
	var drawn: Array[Card] = []
	for i: int in count:
		if deck.is_empty():
			if discard.is_empty():
				# Breaks the loop, no cards left in the game
				break
			# Copies the discard pile into the deck
			deck = discard.duplicate()
			discard.clear()
			shuffle_cards(deck)
		# pop_back is faster than pop_front
		# draw one card at the end of the array list
		var c: Card = deck.pop_back()
		hand.append(c)
		drawn.append(c)
	return drawn
	
## Draw until hand reaches hand_limit. Returns drawn cards.
## @param int - the hand limit
## @return Array[Card] - call draw_n_cards to returns an array of cards
func draw_cards_to_limit(hand_limit: int = -1) -> Array[Card]:
	var limit: int = max_hand_size if hand_limit < 0 else hand_limit
	var to_draw: int = limit - hand.size()
	if to_draw <= 0:
		return []
	return draw_n_cards(to_draw)
	
func _extract_base_cards(card: Card) -> Array[Card]:
	if _merged_sources.has(card):
		var sources: Array[Card] = []
		var sub_cards: Array = _merged_sources[card]
		for sub: Card in sub_cards:
			sources.append_array(_extract_base_cards(sub))
		_merged_sources.erase(card)
		return sources
	return [card]

func _reset_and_discard(card: Card) -> void:
	if card == null:
		return
	for base_card: Card in _extract_base_cards(card):
		base_card.clear_temp_buffs()
		base_card.current_value = base_card.base_value
		base_card.is_merged = false
		base_card.is_double_merged = false
		if not discard.has(base_card):
			discard.append(base_card)

## Removes the card from the hand and discards its underlying base cards.
## @param card - the card to discard
func discard_card(card: Card) -> void:
	hand.erase(card)
	_reset_and_discard(card)
	
## Removes card from hand, deducts action if needed.
## Returns false if the play is illegal (not allowed).
## @param card - the card played on an ally
## @param ally - the ally that got played
## @return bool - true if the card can be played, false otherwise
func play_card_on_ally(card: Card, _ally: Unit) -> bool:
	if not hand.has(card):
		return false
	if card.costs_action():
		if actions_left <= 0:
			return false
		actions_left -= 1
	hand.erase(card)
	played_this_turn.append(card)
	return true
	
## Move played cards to discard pile, clearing temporary buffs and
## unpacking any merged cards back into their base components.
func end_player_turn_cleanup() -> void:
	for card: Card in played_this_turn:
		_reset_and_discard(card)
	played_this_turn.clear()


## Tester/debug hook: builds a card that lives outside the deck's source set.
##
## The card is registered with *no* merge sources, so `_extract_base_cards()` makes
## it evaporate when it is played or discarded instead of pushing its value into the
## discard pile. Without that, a spawned "20 DMV" token would decompose into a
## permanent 20-value base card and quietly poison the deck on the next reshuffle.
## @param value         the card's value (min 1)
## @param merged        true for an MV card
## @param double_merged true for a DMV card
## @return Card - the spawned card, already registered as ephemeral
func spawn_debug_card(value: int, merged: bool = false, double_merged: bool = false) -> Card:
	var card: Card = Card.new(maxi(1, value))
	card.is_merged = merged or double_merged
	card.is_double_merged = double_merged
	var no_sources: Array[Card] = []
	_merged_sources[card] = no_sources
	return card

#endregion

#region Merge Operations
## cross merge checker
## Check two chosen cards if they're qualified to cross merge:
## 1. a and b must be base cards
## 2. a and b must be in hand
## 3. a and b are two seperate cards
## @param a - the first card to merged
## @param b - the second card to merged
## @return bool - true if can cross merged, false otherwise
func can_cross_merge(a: Card, b: Card) -> bool:
	# the backlash \ is the line continuation
	return not a.is_merged and not b.is_merged \
		and hand.has(a) and hand.has(b) and a != b
		
## double merge checker
## Check two chosen cards if they're qualified to double merge:
## 1. merged_card must be a merged card
## 2. merged_card and other_card must be in hand
## 3. merged_card and other_card are two seperate cards
## @param merged_card - the merged card
## @param other_card - the merged or unmerged card
## @return bool - true if can double merged, false otherwise
func can_double_merge(merged_card: Card, other_card: Card) -> bool:
	if not merged_card.is_merged:
		return false
	if not hand.has(merged_card) or not hand.has(other_card):
		return false
	if merged_card == other_card:
		return false
	return merged_card.get_effective_value() == other_card.get_effective_value()

## This wrapper returns true if the pair can merge in either direction.
## It doesn't matters which card is chosen first or second.
## @param a - the first card
## @param b - the second card
## @return bool - true if can cross merge or double merge, false otherwise
func can_merge_pair(a: Card, b: Card) -> bool:
	return can_cross_merge(a, b) \
		or can_double_merge(a, b) \
		or can_double_merge(b, a)
		
## cross merge logic
## Two unmerged (a,b) → one merged (c). Returns the new card.
## The new card set as a merged card
## The two cards used for merging are removed from hand.
## Source base cards are recorded so they can be restored on discard.
## @param a - the first unmerged card
## @param b - the second unmerged card
## @return Card - the merged card from cross merging
func cross_merge(a: Card, b: Card) -> Card:
	var c := Card.new(0)
	c.current_value = a.get_effective_value() + b.get_effective_value()
	c.base_value = c.current_value
	c.is_merged = true

	var sources: Array[Card] = []
	sources.append_array(_extract_base_cards(a))
	sources.append_array(_extract_base_cards(b))
	_merged_sources[c] = sources

	hand.erase(a)
	hand.erase(b)
	hand.append(c)
	return c
	
## double merge logic
## merged + same-value → double-merged (value + 1, free play). 
## Returns the new card.
## The new card set as a merged card
## The two cards used for merging are removed from hand.
## Source base cards are recorded so they can be restored on discard.
## @param merged_card - the first merged card
## @param other_card - the second same-value card (merged or unmerged)
## @return Card - the merged card from double merging (value + 1, free play).
func double_merge(merged_card: Card, other_card: Card) -> Card:
	var c := Card.new(0)
	c.current_value = merged_card.get_effective_value() \
		+ other_card.get_effective_value() + 1
	c.base_value = c.current_value
	c.is_merged = true
	c.is_double_merged = true

	var sources: Array[Card] = []
	sources.append_array(_extract_base_cards(merged_card))
	sources.append_array(_extract_base_cards(other_card))
	_merged_sources[c] = sources

	hand.erase(merged_card)
	hand.erase(other_card)
	hand.append(c)
	return c
	
## This function is the router for merging mechanics.
## It uses merge checker funcs to see:
## 1. what kind of merge player is trying to do.
## 2. if that merge is valid, merge the cards 
##    and returns the merged card.
## 3. don't merge if there's no valid merge.
##
## The merged card takes the slot of the card the player merged *into* (`b`, the
## drop target), so a merge never teleports the result to the far right of hand.
## @param a - the card that was dragged
## @param b - the card it was dropped onto
## @return Card - the merged card
func try_merge(a: Card, b: Card) -> Card:
	# Where the target sat, counted among the cards that survive the merge.
	var slot: int = _merge_slot(a, b)

	var merged: Card = null
	if can_cross_merge(a, b):
		merged = cross_merge(a, b)
	elif can_double_merge(a, b):
		merged = double_merge(a, b)
	elif can_double_merge(b, a):
		merged = double_merge(b, a)

	if merged == null:
		return null

	# The merge helpers append their result; slide it back into the target slot.
	hand.erase(merged)
	hand.insert(clampi(slot, 0, hand.size()), merged)
	return merged


func _merge_slot(a: Card, b: Card) -> int:
	var slot: int = 0
	for card: Card in hand:
		if card == b:
			break
		if card == a:
			continue
		slot += 1
	return slot
#endregion

#region Hand Queries
## Returns the card with the highest effective value in hand, or null.
## If `exclude` is provided, that card is skipped (used during hover previews
## where the card being dragged should not count toward its own damage bonus).
func get_highest_card_in_hand(exclude: Card = null) -> Card:
	var best: Card = null
	for c: Card in hand:
		if c == exclude:
			continue
		if best == null or c.get_effective_value() > best.get_effective_value():
			best = c
	return best
	
## Returns the card with the lowest effective value in hand, or null.
func get_lowest_card_in_hand() -> Card:
	var worst: Card = null
	for c: Card in hand:
		if worst == null or c.get_effective_value() < worst.get_effective_value():
			worst = c
	return worst
	
## Returns the N highest-value cards in hand (sorted descending).
func get_top_n_cards(n: int) -> Array[Card]:
	var sorted_hand: Array[Card] = hand.duplicate()
	sorted_hand.sort_custom(func(a: Card, b: Card) -> bool:
		return a.get_effective_value() > b.get_effective_value()
	)
	var result: Array[Card] = []
	for i: int in mini(n, sorted_hand.size()):
		result.append(sorted_hand[i])
	return result
#endregion

#region Combat Hooks
## True when this run resolved the staged `hook_pipeline` flag on. Off is the legacy
## arithmetic, byte for byte, so a run can be rolled back without touching the board.
func hook_active() -> bool:
	return FeatureFlags.is_active(flags, HookPipeline.FLAG)


## Sends one combat number through the modifier pipeline and returns what the effect should
## use. With no modifiers - and with the flag off - it returns `base` unchanged, so a call
## site needs no branch of its own and the control path is exactly the old number.
## @param kind    one of the `ModifierQuery` kind constants (DAMAGE, SHIELD, CARD_VALUE, ...)
## @param base    the number the effect asked for
## @param source  who is acting, when the number has an actor
## @param target  who it lands on, when it has one
## @param card    the card being played, when one is
func modified_value(
	kind: StringName,
	base: int,
	source: Unit = null,
	target: Unit = null,
	card: Card = null
) -> int:
	if not hook_active():
		return base
	var query: ModifierQuery = ModifierQuery.new(kind, base, self)
	query.source = source
	query.target = target
	query.card = card
	return hooks.evaluate(query)


## Runs one lifecycle hook and returns the lines its observers wrote, for the caller to print.
## `Core/` never reaches the UI, so a headless battle runs the same hooks and prints nothing.
func dispatch_hook(event: HookEvent) -> Array[Dictionary]:
	if not hook_active() or event == null:
		return []
	event.state = self
	return hooks.dispatch(event)
#endregion

#region Helpers
# Coerces a Variant into an int. JSON always parses numbers as floats, so this
# is the safe way to feed JSON values into typed integer fields.
static func _to_int(value: Variant, fallback: int = 0) -> int:
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	if value is bool:
		var bool_value: bool = value
		return 1 if bool_value else 0
	if value is String:
		var text: String = value
		if text.is_valid_int():
			return text.to_int()
		if text.is_valid_float():
			return int(text.to_float())
	return fallback


## Integer division, minimum 1
static func scaled_value(value: int, divisor: int = 1) -> int:
	var safe_divisor: int = divisor if divisor > 0 else 1
	return maxi(1, int(float(value) / float(safe_divisor)))

func get_living_allies() -> Array[Unit]:
	var result: Array[Unit] = []
	for u: Unit in allies:
		if not u.is_dead:
			result.append(u)
	return result
	
func get_living_enemies() -> Array[Unit]:
	var result: Array[Unit] = []
	for u: Unit in enemies:
		if not u.is_dead:
			result.append(u)
	return result
	
## Returns the dice size for a given turn (0-based index).
func get_dice_size(turn_index: int) -> int:
	var idx: int = mini(turn_index, turn_dice_progression.size() - 1)
	return turn_dice_progression[idx] + dice_size_modifier

func all_enemies_dead() -> bool:
	for u: Unit in enemies:
		if not u.is_dead:
			return false
	return true

func all_allies_dead() -> bool:
	for u: Unit in allies:
		if not u.is_dead:
			return false
	return true
	
func get_merge_error(a: Card, b: Card) -> String:
	if not hand.has(a) or not hand.has(b):
		return "One or both cards are not in your hand."
	if a == b:
		return "You cannot merge a card with itself."
	if merges_left <= 0:
		return "You have no merges remaining this turn."
	
	# Check cross merge (both unmerged, distinct)
	if not a.is_merged and not b.is_merged:
		return ""  # valid – cross merge is allowed
	
	# At least one is merged – check double merge conditions
	var a_val: int = a.get_effective_value()
	var b_val: int = b.get_effective_value()
	
	# Exactly one is merged → the merged card's value must match the unmerged card's value
	if a.is_merged != b.is_merged:
		var merged: Card = a if a.is_merged else b
		var unmerged: Card = b if a.is_merged else a
		if merged.get_effective_value() == unmerged.get_effective_value():
			return ""  # valid double merge
		else:
			return "Merged card value (%d) doesn't match unmerged card value (%d)." % [
				merged.get_effective_value(), unmerged.get_effective_value()
			]
	
	# Both are merged – they must have the same effective value
	if a.is_merged and b.is_merged:
		if a_val == b_val:
			return ""  # valid double merge
		else:
			return "Both cards are merged but their values differ (%d vs %d)." % [a_val, b_val]
	
	return "Cannot merge these cards."  # fallback (should never be reached)
#endregion


## Applies a config.json-shaped dictionary to this run. The caller passes the flag
## definitions and any tester overrides in the same dictionary (`flag_definitions`,
## `flag_overrides`), so the state owns its own configuration and GameManager stays
## a turn machine. Call after set_run_seed(): the flag rollout is keyed on the seed,
## which makes an experiment reproducible instead of needing a player identifier.
##
## The bag it hands the run comes from two lists: `starting_items` is placed on the grid, and
## `starting_stash` opens in the tray instead - the item a player has to make room for, so a run can
## start with a spare piece without spending a cell on it.
func apply_config(config: Dictionary) -> void:
	if config.is_empty():
		return
	max_hand_size = maxi(1, _config_int(config, "hand_size", MAX_HAND_SIZE))
	actions_per_turn = maxi(0, _config_int(config, "actions_per_turn", ACTIONS_PER_TURN))
	merges_per_turn = maxi(0, _config_int(config, "merges_per_turn", MERGES_PER_TURN))

	var decklist: Array = _config_decklist(config)
	if not decklist.is_empty():
		CURRENT_DECKLIST = decklist

	var progression: Array[int] = _config_int_list(config, "dice_progression")
	if not progression.is_empty():
		set_dice_progression(progression)

	if config.has("wave_transition_mode"):
		var mode_key: String = str(config["wave_transition_mode"]).strip_edges().to_lower()
		wave_transition_mode = WAVE_MODE_MAP.get(mode_key, WaveTransition.FULL_TURN)

	# Keep the registry and the overrides so the tester tools can re-resolve mid-run
	# through the same code path a setup-time resolve uses.
	_flag_definitions = _dict_from(config, "flag_definitions")
	_flag_overrides = _dict_from(config, "flag_overrides")
	refresh_flags()

	inventory.resize(
		_coerce_int(config.get("inventory_width", GridInventory.DEFAULT_WIDTH), GridInventory.DEFAULT_WIDTH),
		_coerce_int(config.get("inventory_height", GridInventory.DEFAULT_HEIGHT), GridInventory.DEFAULT_HEIGHT)
	)
	inventory.clear()
	_item_definitions = _dict_from(config, "item_definitions")
	for raw_id: Variant in _array_from(config, "starting_items"):
		grant_item(str(raw_id))
	for raw_id: Variant in _array_from(config, "starting_stash"):
		var stashed: ItemDefinition = item_definition(str(raw_id))
		if stashed != null:
			inventory.stash_item(stashed)
	sync_inventory_modifiers()


## Rebuilds the run-level item modifiers from the bag's grid. Call it after anything moves an
## item: the pipeline reads `modifiers` on every evaluation and caches nothing, so a bonus
## reaches the very next number resolved and a tooltip preview shows the same one.
func sync_inventory_modifiers() -> void:
	modifiers = InventoryLoadout.without_items(modifiers)
	if not FeatureFlags.is_active(flags, InventoryLoadout.FLAG):
		return
	modifiers.append_array(InventoryLoadout.build(inventory, _item_definitions))


## Gives the run one item, placing it in the first free spot and stashing it when the bag is
## full. Returns the instance, or null when the id names no item the run was loaded with.
func grant_item(item_id: String) -> PlacedItem:
	var definition: ItemDefinition = item_definition(item_id)
	if definition == null:
		return null
	var instance: PlacedItem = inventory.place_first_fit(definition)
	if instance == null:
		instance = inventory.stash_item(definition)
	sync_inventory_modifiers()
	return instance


## The item definitions this run was loaded with, keyed by item id.
func item_definitions() -> Dictionary:
	return _item_definitions


## One item definition by id, or null when the run has no such item.
func item_definition(item_id: String) -> ItemDefinition:
	return ItemDefinition.find(_item_definitions, item_id)


## Moves one instance to `cell`, turned `rotation`, and re-syncs the bag's modifiers. False when
## the footprint does not fit there, so a refused drop can never lose an item.
func move_inventory_item(instance_id: int, cell: Vector2i, rotation: int) -> bool:
	if not inventory.move_instance(instance_id, cell, rotation):
		return false
	sync_inventory_modifiers()
	return true


## Hands a placed instance back to the stash, where it grants nothing. False when there was no
## such placed instance.
func stash_inventory_item(instance_id: int) -> bool:
	if inventory.unplace(instance_id) == null:
		return false
	sync_inventory_modifiers()
	return true


## Crafts one recipe out of the bag and returns the instance it built, or null when the components
## are not all there. The finished item lands where its first component sat, takes the first free
## spot if it cannot, and goes to the stash when the bag is full.
func craft_inventory_item(recipe_id: String) -> PlacedItem:
	var crafted: PlacedItem = inventory.craft(recipe_id, _item_definitions)
	if crafted == null:
		return null
	sync_inventory_modifiers()
	return crafted


## The run seed: an explicit `seed` in the config (so a specific battle can be
## replayed), otherwise a fresh random value.
static func seed_from_config(config: Dictionary) -> int:
	if config.has("seed"):
		return _coerce_int(config.get("seed"), 0)
	var generator: RandomNumberGenerator = RandomNumberGenerator.new()
	generator.randomize()
	return generator.randi()


# Reads an int config entry. JSON always parses numbers as float, so the value is
# coerced instead of assigned straight into a typed int field.
func _config_int(config: Dictionary, key: String, fallback: int) -> int:
	return _coerce_int(config.get(key, fallback), fallback)


static func _coerce_int(value: Variant, fallback: int) -> int:
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	if value is bool:
		var bool_value: bool = value
		return 1 if bool_value else 0
	if value is String:
		var text: String = value
		if text.is_valid_int():
			return text.to_int()
		if text.is_valid_float():
			return int(text.to_float())
	return fallback


func _config_decklist(config: Dictionary) -> Array:
	var parsed: Array = []
	var raw_list: Variant = config.get("decklist", [])
	if not (raw_list is Array):
		return parsed
	var entries: Array = raw_list
	for entry: Variant in entries:
		if not (entry is Array):
			continue
		var pair: Array = entry
		if pair.size() < 2:
			continue
		var card_value: int = _coerce_int(pair[0], 0)
		var card_count: int = _coerce_int(pair[1], 0)
		if card_count <= 0:
			continue
		parsed.append([card_value, card_count])
	return parsed


func _config_int_list(config: Dictionary, key: String) -> Array[int]:
	var parsed: Array[int] = []
	var raw_list: Variant = config.get(key, [])
	if not (raw_list is Array):
		return parsed
	var entries: Array = raw_list
	for entry: Variant in entries:
		parsed.append(_coerce_int(entry, 0))
	return parsed


func _dict_from(config: Dictionary, key: String) -> Dictionary:
	var raw: Variant = config.get(key, {})
	if raw is Dictionary:
		var found: Dictionary = raw
		return found
	return {}


func _array_from(config: Dictionary, key: String) -> Array:
	var raw: Variant = config.get(key, [])
	if raw is Array:
		var found: Array = raw
		return found
	return []


## Re-resolves `flags` from the stored registry and overrides. `apply_config` calls it,
## and so does the tester tool that flips a flag, so both paths agree by construction.
func refresh_flags() -> void:
	flags = FeatureFlags.evaluate(_flag_definitions, _flag_overrides, str(run_seed))


## Forces one staged flag on or off for this run. Returns false for a name the run does
## not know, so a stale panel cannot invent a flag.
func set_flag_override(flag_name: String, enabled: bool) -> bool:
	if not _flag_definitions.has(flag_name):
		return false
	_flag_overrides[flag_name] = enabled
	refresh_flags()
	return true


## The flags this run knows about, with their current value and what they are trying to
## find out, for the tester panel.
func flag_report() -> Dictionary:
	var report: Dictionary = {}
	var names: Array = _flag_definitions.keys()
	names.sort()
	for key: Variant in names:
		var flag_name: String = str(key)
		var entry: Dictionary = _flag_definitions[flag_name]
		report[flag_name] = {
			"enabled": flags.has(flag_name),
			"description": str(entry.get(FeatureFlags.KEY_DESCRIPTION, "")),
		}
	return report


## Applies a tester tool's `set_flag` request and returns the line to log.
##
## The run is already flagged as debug-tainted by the debug action that carried this,
## so an experiment flipped here never reaches a balance view - which matters, because
## the flags written on `run_started` are the ones the run began with.
func debug_set_flag(args: Dictionary) -> String:
	var flag_name: String = str(args.get("name", ""))
	var enabled: bool = _coerce_int(args.get("enabled", 1), 1) != 0
	if not set_flag_override(flag_name, enabled):
		return "Unknown flag '%s'." % flag_name
	return "Flag %s -> %s" % [flag_name, "on" if enabled else "off"]


#region Run Snapshot
## The named generators this run has already opened. Exposed so a run checkpoint can pin where
## each purpose stands in its own sequence; the returned dictionary *is* the run's table, so a
## caller reads it and never keeps it.
func rng_streams() -> Dictionary:
	return _rng_streams


## Where the run's single generator stands: its seed and its state, as the two integers a
## checkpoint has to carry. The generator itself stays here, so a snapshot never has to hold a
## random-number generator.
func single_rng_position() -> Array[int]:
	return [rng.seed, rng.state]


## Puts the single generator back where a checkpoint left it. Seed first, because assigning a seed
## is what resets the state the engine derives from it.
func restore_single_rng(seed_value: int, state_value: int) -> void:
	rng.seed = seed_value
	rng.state = state_value


## Puts one named generator back into the run's table, replacing whatever the stream had. A
## restored run therefore keeps every purpose's place instead of restarting each stream at its
## seed - which is the difference between continuing a run and replaying it.
func store_rng_stream(stream: String, generator: RandomNumberGenerator) -> void:
	if stream.is_empty() or generator == null:
		return
	_rng_streams[stream] = generator


## Which base cards each live merged card unpacks into. Exposed for the same reason as
## rng_streams(): a hand saved mid-merge has to come back a merged card, not two loose ones.
func merge_table() -> Dictionary:
	return _merged_sources


## Rebuilds the merge table from a restored one, keeping only entries that are still cards.
func restore_merge_table(table: Dictionary) -> void:
	_merged_sources.clear()
	for key: Variant in table.keys():
		if not (key is Card):
			continue
		var merged: Card = key
		var sources: Array[Card] = []
		var raw: Variant = table[key]
		if raw is Array:
			var entries: Array = raw
			for entry: Variant in entries:
				if entry is Card:
					var source: Card = entry
					sources.append(source)
		_merged_sources[merged] = sources
#endregion
