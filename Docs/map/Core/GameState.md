<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/GameState.gd` — `class_name GameState` extends `RefCounted`

`799` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L67 `_flag_definitions: Dictionary = {}`
- L68 `_flag_overrides: Dictionary = {}`
- L73 `hooks: HookPipeline = HookPipeline.new()` — The modifier pipeline every combat number and combat event goes through. It is held here rather than by the manager because the board is what it composes from,…
- L77 `modifiers: Array[CombatModifier] = []` — Run-level modifiers: inventory items, turn buffs, anything that belongs to the run rather than to a unit. A unit's own modifiers - its statuses, its value modif…
- L82 `inventory: GridInventory = GridInventory.new()` — The squad's shared bag. Everything *placed* in it changes every ally's numbers and a stash entry changes nothing, so what the squad gets is decided by what the…
- L83 `_item_definitions: Dictionary = {}`

Public API:
- L87-90 `set_run_seed(value: int) -> void` — Seeds the run's generator. Call before the deck is built.
- L97-106 `rng_for(stream: String) -> RandomNumberGenerator` — The generator `stream` draws from, cached per stream name so a purpose keeps its place in its own sequence. Returns the run's single `rng` - the pre-flag behavi…
- L110-116 `shuffle_cards(cards: Array[Card]) -> void` — Seeded Fisher-Yates so a shuffle is reproducible from `run_seed`.
- L120-126 `shuffle_units(units: Array[Unit]) -> void` — Seeded Fisher-Yates for units (enemy targeting), mirroring shuffle_cards.
- L132-136 `initialize_allies(ally_data: Array[UnitData]) -> void` — Clear all allies from previous round, then add the allies into the allies unit array
- L141-146 `initialize_enemies(enemy_data: Array[UnitData]) -> void` — Clear all enemies from previous round, then add the enemies into the enemies unit array
- L152-170 `build_deck(decklist: Array = CURRENT_DECKLIST) -> void` — Clear are current cards in game Create a new deck with new default cards Numbers are coerced with int() because JSON parses every number as float.
- L171-172 `set_dice_progression(prog: Array[int]) -> void`
- L182-195 `draw_n_cards(count: int) -> Array[Card]` — Draw cards in hand up to count. Draws `count` cards into hand and returns them. A run-out deck is refilled from the discard pile first; drawing stops early once…
- L199-205 `draw_cards_to_limit(hand_limit: int = -1) -> Array[Card]` — Draw until hand reaches hand_limit. Returns drawn cards.
- L229-232 `discard_card(card: Card) -> void` — Removes the card from the hand and discards its underlying base cards.
- L238-248 `play_card_on_ally(card: Card, _ally: Unit) -> bool` — Removes card from hand, deducts action if needed. Returns false if the play is illegal (not allowed).
- L251-254 `end_player_turn_cleanup() -> void` — Move played cards to discard pile, clearing temporary buffs and unpacking any merged cards back into their base components.
- L259-265 `spawn_debug_card(value: int, merged: bool = false, double_merged: bool = false) -> Card` — Tester/debug hook: builds a card outside the deck's source set, registered with no merge sources so it evaporates when played or discarded instead of poisoning…
- L274-277 `can_cross_merge(a: Card, b: Card) -> bool` — True when two distinct unmerged cards are both in hand: the cross-merge precondition.
- L282-289 `can_double_merge(merged_card: Card, other_card: Card) -> bool` — True when one merged card and a distinct other card in hand share an effective value.
- L296-300 `can_merge_pair(a: Card, b: Card) -> bool` — This wrapper returns true if the pair can merge in either direction. It doesn't matters which card is chosen first or second.
- L309-324 `cross_merge(a: Card, b: Card) -> Card` — cross merge logic Two unmerged (a,b) → one merged (c). Returns the new card. The new card set as a merged card The two cards used for merging are removed from h…
- L328-345 `double_merge(merged_card: Card, other_card: Card) -> Card` — Double merge: merged + same-value card -> double-merged (value + 1, free play). The result is a merged card; both inputs leave the hand and their base cards are…
- L349-365 `try_merge(a: Card, b: Card) -> Card` — Router for merging: detects the merge kind and returns the merged card (or null). The result takes the dropped-on card's slot (`b`), so a merge never teleports…
- L383-391 `get_highest_card_in_hand(exclude: Card = null) -> Card` — Returns the card with the highest effective value in hand, or null. If `exclude` is provided, that card is skipped (used during hover previews where the card be…
- L393-399 `get_lowest_card_in_hand() -> Card` — Returns the card with the lowest effective value in hand, or null.
- L401-409 `get_top_n_cards(n: int) -> Array[Card]` — Returns the N highest-value cards in hand (sorted descending).
- L415-416 `hook_active() -> bool` — True when this run resolved the staged `hook_pipeline` flag on. Off is the legacy arithmetic, byte for byte, so a run can be rolled back without touching the bo…
- L427-440 `modified_value(kind: StringName, base: int, source: Unit = null, target: Unit = null, card: Card = null) -> int` — Sends one combat number through the modifier pipeline and returns what the effect should use. With no modifiers - and with the flag off - it returns `base` unch…
- L445-449 `dispatch_hook(event: HookEvent) -> Array[Dictionary]` — Runs one lifecycle hook and returns the lines its observers wrote, for the caller to print. `Core/` never reaches the UI, so a headless battle runs the same hoo…
- L458-460 `static scaled_value(value: int, divisor: int = 1) -> int` — Integer division, minimum 1
- L462-468 `get_living_allies() -> Array[Unit]`
- L469-475 `get_living_enemies() -> Array[Unit]`
- L477-479 `get_dice_size(turn_index: int) -> int` — Returns the dice size for a given turn (0-based index).
- L481-485 `all_enemies_dead() -> bool`
- L487-492 `all_allies_dead() -> bool`
- L493-523 `get_merge_error(a: Card, b: Card) -> String`
- L535-570 `apply_config(config: Dictionary) -> void` — Applies a config.json-shaped dictionary to this run. The caller passes the flag definitions and any tester overrides in the same dictionary (`flag_definitions`,…
- L576-580 `sync_inventory_modifiers() -> void` — Rebuilds the run-level item modifiers from the bag's grid. Call it after anything moves an item: the pipeline reads `modifiers` on every evaluation and caches n…
- L585-593 `grant_item(item_id: String) -> PlacedItem` — Gives the run one item, placing it in the first free spot and stashing it when the bag is full. Returns the instance, or null when the id names no item the run…
- L597-598 `item_definitions() -> Dictionary` — The item definitions this run was loaded with, keyed by item id.
- L602-603 `item_definition(item_id: String) -> ItemDefinition` — One item definition by id, or null when the run has no such item.
- L608-612 `move_inventory_item(instance_id: int, cell: Vector2i, rotation: int) -> bool` — Moves one instance to `cell`, turned `rotation`, and re-syncs the bag's modifiers. False when the footprint does not fit there, so a refused drop can never lose…
- L617-621 `stash_inventory_item(instance_id: int) -> bool` — Hands a placed instance back to the stash, where it grants nothing. False when there was no such placed instance.
- L627-632 `craft_inventory_item(recipe_id: String) -> PlacedItem` — Crafts one recipe out of the bag and returns the instance it built, or null when the components are not all there. The finished item lands where its first compo…
- L637-642 `static seed_from_config(config: Dictionary) -> int` — The run seed: an explicit `seed` in the config (so a specific battle can be replayed), otherwise a fresh random value.
- L702-703 `refresh_flags() -> void` — Re-resolves `flags` from the stored registry and overrides. `apply_config` calls it, and so does the tester tool that flips a flag, so both paths agree by const…
- L708-713 `set_flag_override(flag_name: String, enabled: bool) -> bool` — Forces one staged flag on or off for this run. Returns false for a name the run does not know, so a stale panel cannot invent a flag.
- L718-729 `flag_report() -> Dictionary` — The flags this run knows about, with their current value and what they are trying to find out, for the tester panel.
- L737-742 `debug_set_flag(args: Dictionary) -> String` — Applies a tester tool's `set_flag` request and returns the line to log. The run is already flagged as debug-tainted by the debug action that carried this, so an…
- L749-750 `rng_streams() -> Dictionary` — The named generators this run has already opened. Exposed so a run checkpoint can pin where each purpose stands in its own sequence; the returned dictionary *is…
- L756-757 `single_rng_position() -> Array[int]` — Where the run's single generator stands: its seed and its state, as the two integers a checkpoint has to carry. The generator itself stays here, so a snapshot n…
- L762-764 `restore_single_rng(seed_value: int, state_value: int) -> void` — Puts the single generator back where a checkpoint left it. Seed first, because assigning a seed is what resets the state the engine derives from it.
- L770-773 `store_rng_stream(stream: String, generator: RandomNumberGenerator) -> void` — Puts one named generator back into the run's table, replacing whatever the stream had. A restored run therefore keeps every purpose's place instead of restartin…
- L778-779 `merge_table() -> Dictionary` — Which base cards each live merged card unpacks into. Exposed for the same reason as rng_streams(): a hand saved mid-merge has to come back a merged card, not tw…
- L783-797 `restore_merge_table(table: Dictionary) -> void` — Rebuilds the merge table from a restored one, keeping only entries that are still cards.

Private:
- L206-214 `_extract_base_cards`
- L216-225 `_reset_and_discard`
- L368-376 `_merge_slot`
- L453-454 `_to_int`
- L645-646 `_config_int`
- L649-650 `_coerce_int`
- L653-670 `_config_decklist`
- L673-681 `_config_int_list`
- L684-689 `_dict_from`
- L692-697 `_array_from`

Uses: Card, CombatModifier, FeatureFlags, GridInventory, HookEvent, HookPipeline, InventoryLoadout, ItemDefinition, JsonCoerce, ModifierQuery, PlacedItem, RunRng, Unit, UnitData
Used by: Core/DataLoader.gd, Core/EnemyIntent.gd, Core/GameUI.gd, Core/Hooks/HookEvent.gd, Core/Hooks/HookPipeline.gd, Core/Hooks/ModifierQuery.gd, Core/Inventory/InventorySockets.gd, Core/Inventory/StoneRunner.gd, Core/Save/RunCheckpoint.gd, Core/Save/RunSaveSerializer.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/AccessibilityPlaytestTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/BattleSceneSoakTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/DataLoaderTest.gd, GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/FeatureFlagsTest.gd, GDTest/GameStateMergeTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemSocketTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/KitProseFormatterTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunRngTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/SkillCameraTargetsTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TopBarHoverPopTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/Cards/CardUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventorySidebar.gd, Scenes/HUD/InventoryStashView.gd, Scenes/HUD/UnitInspectorPanel.gd, Skills/EffectBlock.gd, Skills/SkillContext.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/GameDataValidator.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

