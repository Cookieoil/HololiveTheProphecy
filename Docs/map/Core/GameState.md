<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/GameState.gd` — `class_name GameState` extends `RefCounted`

`881` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure game state. No nodes, no signals, no rendering. All mutation happens through methods that return result The presentation layer can react to.

Sections: Initialisation · Card Operations · Merge Operations · Hand Queries · Combat Hooks · Helpers · Run Snapshot
- L38-41 `enum WaveTransition` = FULL_TURN, IMMEDIATE_SKIP

Constants:
- L7 `MAX_HAND_SIZE: int = 7`
- L8 `ACTIONS_PER_TURN: int = 3`
- L9 `MERGES_PER_TURN: int = 2`
- L12 `DEFAULT_DECKLIST: Array = [` — Deck composition: [[value, count], ...]
- L44 `WAVE_MODE_MAP: Dictionary = {` — JSON/config string -> WaveTransition (config.json stores readable names).

State:
- L19 `CURRENT_DECKLIST: Array = DEFAULT_DECKLIST.duplicate(true)` — Active deck composition; replaced from config.json by GameManager.
- L21 `turn_dice_progression: Array[int] = [6, 10, 14, 18]`
- L22 `dice_size_modifier: int = 0`
- L25 `allies: Array[Unit] = []` — Runtime State
- L26 `enemies: Array[Unit] = []`
- L27 `deck: Array[Card] = []`
- L28 `hand: Array[Card] = []`
- L29 `discard: Array[Card] = []`
- L30 `played_this_turn: Array[Card] = []`
- L31 `_merged_sources: Dictionary[Card, Array] = {}`
- L34 `max_hand_size: int = MAX_HAND_SIZE` — Draw cards
- L35 `actions_per_turn: int = ACTIONS_PER_TURN`
- L36 `merges_per_turn: int = MERGES_PER_TURN`
- L49 `wave_definitions: Array = []`
- L50 `wave_transition_mode: int = WaveTransition.FULL_TURN`
- L51 `actions_left: int = 0`
- L52 `merges_left: int = 0`
- L53 `next_skill_bonus: int = 0`
- L54 `current_wave: int = 0`
- L55 `turn_number: int = 0`
- L60 `run_seed: int = 0` — Deterministic run seed and the generator every shuffle and roll goes through, so a run can be replayed exactly from its seed (Array.shuffle() and the global RNG…
- L61 `rng: RandomNumberGenerator = RandomNumberGenerator.new()`
- L62 `_rng_streams: Dictionary = {}`
- L66 `flags: Dictionary = {}` — The staged feature flags that are ON for this run (name -> true), resolved by apply_config() from res://Data/json/features.json. Empty means no experiment is ac…
- L69 `_flag_definitions: Dictionary = {}`
- L70 `_flag_overrides: Dictionary = {}`
- L75 `hooks: HookPipeline = HookPipeline.new()` — The modifier pipeline every combat number and combat event goes through. It is held here rather than by the manager because the board is what it composes from,…
- L79 `modifiers: Array[CombatModifier] = []` — Run-level modifiers: inventory items, turn buffs, anything that belongs to the run rather than to a unit. A unit's own modifiers - its statuses, its value modif…
- L84 `inventory: GridInventory = GridInventory.new()` — The squad's shared bag. Everything *placed* in it changes every ally's numbers and a stash entry changes nothing, so what the squad gets is decided by what the…
- L85 `_item_definitions: Dictionary = {}`

Public API:
- L89-92 `set_run_seed(value: int) -> void` — Seeds the run's generator. Call before the deck is built.
- L99-108 `rng_for(stream: String) -> RandomNumberGenerator` — The generator `stream` draws from, cached per stream name so a purpose keeps its place in its own sequence. Returns the run's single `rng` - the pre-flag behavi…
- L112-118 `shuffle_cards(cards: Array[Card]) -> void` — Seeded Fisher-Yates so a shuffle is reproducible from `run_seed`.
- L122-128 `shuffle_units(units: Array[Unit]) -> void` — Seeded Fisher-Yates for units (enemy targeting), mirroring shuffle_cards.
- L134-138 `initialize_allies(ally_data: Array[UnitData]) -> void` — Clear all allies from previous round, then add the allies into the allies unit array
- L143-148 `initialize_enemies(enemy_data: Array[UnitData]) -> void` — Clear all enemies from previous round, then add the enemies into the enemies unit array
- L154-172 `build_deck(decklist: Array = CURRENT_DECKLIST) -> void` — Clear are current cards in game Create a new deck with new default cards Numbers are coerced with int() because JSON parses every number as float.
- L173-174 `set_dice_progression(prog: Array[int]) -> void`
- L185-202 `draw_n_cards(count: int) -> Array[Card]` — Draw cards in hand up to count. Returns the cards drawn. Reshuffle when the deck runs out, then clear the discard pile. Add the new drawn card into the draw lis…
- L206-212 `draw_cards_to_limit(hand_limit: int = -1) -> Array[Card]` — Draw until hand reaches hand_limit. Returns drawn cards.
- L236-239 `discard_card(card: Card) -> void` — Removes the card from the hand and discards its underlying base cards.
- L245-255 `play_card_on_ally(card: Card, _ally: Unit) -> bool` — Removes card from hand, deducts action if needed. Returns false if the play is illegal (not allowed).
- L258-261 `end_player_turn_cleanup() -> void` — Move played cards to discard pile, clearing temporary buffs and unpacking any merged cards back into their base components.
- L274-280 `spawn_debug_card(value: int, merged: bool = false, double_merged: bool = false) -> Card` — Tester/debug hook: builds a card that lives outside the deck's source set. The card is registered with *no* merge sources, so `_extract_base_cards()` makes it e…
- L293-297 `can_cross_merge(a: Card, b: Card) -> bool` — cross merge checker Check two chosen cards if they're qualified to cross merge: 1. a and b must be base cards 2. a and b must be in hand 3. a and b are two sepe…
- L306-313 `can_double_merge(merged_card: Card, other_card: Card) -> bool` — double merge checker Check two chosen cards if they're qualified to double merge: 1. merged_card must be a merged card 2. merged_card and other_card must be in…
- L320-324 `can_merge_pair(a: Card, b: Card) -> bool` — This wrapper returns true if the pair can merge in either direction. It doesn't matters which card is chosen first or second.
- L333-348 `cross_merge(a: Card, b: Card) -> Card` — cross merge logic Two unmerged (a,b) → one merged (c). Returns the new card. The new card set as a merged card The two cards used for merging are removed from h…
- L358-375 `double_merge(merged_card: Card, other_card: Card) -> Card` — double merge logic merged + same-value → double-merged (value + 1, free play). Returns the new card. The new card set as a merged card The two cards used for me…
- L388-406 `try_merge(a: Card, b: Card) -> Card` — This function is the router for merging mechanics. It uses merge checker funcs to see: 1. what kind of merge player is trying to do. 2. if that merge is valid,…
- L424-432 `get_highest_card_in_hand(exclude: Card = null) -> Card` — Returns the card with the highest effective value in hand, or null. If `exclude` is provided, that card is skipped (used during hover previews where the card be…
- L434-440 `get_lowest_card_in_hand() -> Card` — Returns the card with the lowest effective value in hand, or null.
- L442-450 `get_top_n_cards(n: int) -> Array[Card]` — Returns the N highest-value cards in hand (sorted descending).
- L456-457 `hook_active() -> bool` — True when this run resolved the staged `hook_pipeline` flag on. Off is the legacy arithmetic, byte for byte, so a run can be rolled back without touching the bo…
- L468-481 `modified_value(kind: StringName, base: int, source: Unit = null, target: Unit = null, card: Card = null) -> int` — Sends one combat number through the modifier pipeline and returns what the effect should use. With no modifiers - and with the flag off - it returns `base` unch…
- L486-490 `dispatch_hook(event: HookEvent) -> Array[Dictionary]` — Runs one lifecycle hook and returns the lines its observers wrote, for the caller to print. `Core/` never reaches the UI, so a headless battle runs the same hoo…
- L516-518 `static scaled_value(value: int, divisor: int = 1) -> int` — Integer division, minimum 1
- L520-526 `get_living_allies() -> Array[Unit]`
- L527-533 `get_living_enemies() -> Array[Unit]`
- L535-537 `get_dice_size(turn_index: int) -> int` — Returns the dice size for a given turn (0-based index).
- L539-543 `all_enemies_dead() -> bool`
- L545-550 `all_allies_dead() -> bool`
- L551-585 `get_merge_error(a: Card, b: Card) -> String`
- L598-635 `apply_config(config: Dictionary) -> void` — Applies a config.json-shaped dictionary to this run. The caller passes the flag definitions and any tester overrides in the same dictionary (`flag_definitions`,…
- L641-645 `sync_inventory_modifiers() -> void` — Rebuilds the run-level item modifiers from the bag's grid. Call it after anything moves an item: the pipeline reads `modifiers` on every evaluation and caches n…
- L650-658 `grant_item(item_id: String) -> PlacedItem` — Gives the run one item, placing it in the first free spot and stashing it when the bag is full. Returns the instance, or null when the id names no item the run…
- L662-663 `item_definitions() -> Dictionary` — The item definitions this run was loaded with, keyed by item id.
- L667-668 `item_definition(item_id: String) -> ItemDefinition` — One item definition by id, or null when the run has no such item.
- L673-677 `move_inventory_item(instance_id: int, cell: Vector2i, rotation: int) -> bool` — Moves one instance to `cell`, turned `rotation`, and re-syncs the bag's modifiers. False when the footprint does not fit there, so a refused drop can never lose…
- L682-686 `stash_inventory_item(instance_id: int) -> bool` — Hands a placed instance back to the stash, where it grants nothing. False when there was no such placed instance.
- L692-697 `craft_inventory_item(recipe_id: String) -> PlacedItem` — Crafts one recipe out of the bag and returns the instance it built, or null when the components are not all there. The finished item lands where its first compo…
- L702-707 `static seed_from_config(config: Dictionary) -> int` — The run seed: an explicit `seed` in the config (so a specific battle can be replayed), otherwise a fresh random value.
- L784-785 `refresh_flags() -> void` — Re-resolves `flags` from the stored registry and overrides. `apply_config` calls it, and so does the tester tool that flips a flag, so both paths agree by const…
- L790-795 `set_flag_override(flag_name: String, enabled: bool) -> bool` — Forces one staged flag on or off for this run. Returns false for a name the run does not know, so a stale panel cannot invent a flag.
- L800-811 `flag_report() -> Dictionary` — The flags this run knows about, with their current value and what they are trying to find out, for the tester panel.
- L819-824 `debug_set_flag(args: Dictionary) -> String` — Applies a tester tool's `set_flag` request and returns the line to log. The run is already flagged as debug-tainted by the debug action that carried this, so an…
- L831-832 `rng_streams() -> Dictionary` — The named generators this run has already opened. Exposed so a run checkpoint can pin where each purpose stands in its own sequence; the returned dictionary *is…
- L838-839 `single_rng_position() -> Array[int]` — Where the run's single generator stands: its seed and its state, as the two integers a checkpoint has to carry. The generator itself stays here, so a snapshot n…
- L844-846 `restore_single_rng(seed_value: int, state_value: int) -> void` — Puts the single generator back where a checkpoint left it. Seed first, because assigning a seed is what resets the state the engine derives from it.
- L852-855 `store_rng_stream(stream: String, generator: RandomNumberGenerator) -> void` — Puts one named generator back into the run's table, replacing whatever the stream had. A restored run therefore keeps every purpose's place instead of restartin…
- L860-861 `merge_table() -> Dictionary` — Which base cards each live merged card unpacks into. Exposed for the same reason as rng_streams(): a hand saved mid-merge has to come back a merged card, not tw…
- L865-879 `restore_merge_table(table: Dictionary) -> void` — Rebuilds the merge table from a restored one, keeping only entries that are still cards.

Private:
- L213-221 `_extract_base_cards`
- L223-232 `_reset_and_discard`
- L409-417 `_merge_slot`
- L496-512 `_to_int`
- L712-713 `_config_int`
- L716-732 `_coerce_int`
- L735-752 `_config_decklist`
- L755-763 `_config_int_list`
- L766-771 `_dict_from`
- L774-779 `_array_from`

Uses: Card, CombatModifier, FeatureFlags, GridInventory, HookEvent, HookPipeline, InventoryLoadout, ItemDefinition, ModifierQuery, PlacedItem, RunRng, Unit, UnitData
Used by: Core/DataLoader.gd, Core/EnemyIntent.gd, Core/GameUI.gd, Core/Hooks/HookEvent.gd, Core/Hooks/HookPipeline.gd, Core/Hooks/ModifierQuery.gd, Core/Inventory/InventorySockets.gd, Core/Inventory/StoneRunner.gd, Core/Save/RunCheckpoint.gd, Core/Save/RunSaveSerializer.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/AccessibilityPlaytestTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/DataLoaderTest.gd, GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/FeatureFlagsTest.gd, GDTest/GameStateMergeTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemSocketTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunRngTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TurnLoopTest.gd, Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/Cards/CardUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd, Skills/EffectBlock.gd, Skills/SkillContext.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/GameDataValidator.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

