extends Node
## Renders the canonical battle screens to PNGs for the "align visually" loop.
##
## Every normal gate is headless, and Godot's headless display driver is the dummy
## renderer: it rasterises nothing, so a layout or shader regression cannot show up
## there. This runner opens the real OpenGL (`gl_compatibility`) renderer instead,
## mounts a *seeded* battle, walks it through its canonical states and writes one
## PNG per state under `res://reports/ui-snapshots/` with a manifest.
##
## It is a scene on purpose, not a `--script`: a main-loop script compiles its
## dependencies before the autoload singletons exist, and the battle scene needs
## EventBus to compile.
##
## Usage (Windows, off-screen, no audio):
##   godot --audio-driver Dummy --position -4000,-4000 --path . \
##     res://Tools/snapshot_runner.tscn
## Usage (CI, on a virtual framebuffer):
##   xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 --path . \
##     res://Tools/snapshot_runner.tscn
##
## Add `--fixed-fps 60` when the shots are going to be compared rather than looked at:
## the frame delta stops depending on how fast the machine is, which is what makes two
## captures of the same code comparable pixel for pixel (Tools/compare_snapshots.py).
##
## Add `-- --output-dir <path>` to write somewhere other than reports/ui-snapshots/, so a
## branch can be captured next to its baseline (`.../before`, `.../after`).
##
## Exit code 0 = every shot rendered and passed the sanity checks, 1 otherwise.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const OUTPUT_DIR: String = "res://reports/ui-snapshots"
const MANIFEST_NAME: String = "manifest.json"
## Throwaway consent file: a capture must never touch the real `user://` answer.
const CONSENT_FILE_NAME: String = "_snapshot_consent.json"
## Throwaway audio mix: a capture must never overwrite the real `user://` mix.
const AUDIO_FILE_NAME: String = "_snapshot_audio.json"
## Throwaway keybinds: a capture must never overwrite the real `user://` binds.
const HOTKEY_FILE_NAME: String = "_snapshot_hotkeys.json"
## Throwaway pad bindings, for the same reason as the keybinds above.
const CONTROLLER_FILE_NAME: String = "_snapshot_controller.json"
## Throwaway language choice: a capture must never overwrite the real `user://` answer.
const LANGUAGE_FILE_NAME: String = "_snapshot_language.json"
const DISPLAY_DIR_NAME: String = "display"
## Throwaway run checkpoint, for the same reason as the answer files above: a capture must neither
## resume nor overwrite the developer's real run.
const SAVE_FILE_NAME: String = "_snapshot_run_save.json"
## Flags a shot needs whatever canary bucket the run's seed lands in. Empty because every flag
## these shots reach has graduated to a full rollout, so the registry already turns it on; a new
## canary adds its name here, and the kill switch still filters it.
const FORCED_FLAGS: Dictionary = {}
## A fixed seed makes the dealt hand, the rolls and the enemy intents identical on
## every machine, so two captures of the same code are comparable.
const SEED: int = 424242
## Frames to wait after a state changes so layout and the deal animation have
## settled before the pixels are read.
const SETTLE_FRAMES: int = 45
## Hard cap on waiting for a state, so a broken build cannot hang CI forever.
const MAX_WAIT_FRAMES: int = 600
## The project window size the snapshots are taken at.
const WINDOW_SIZE: Vector2i = Vector2i(1280, 720)
## A blank frame is dummy-renderer output; this many distinct sampled colours
## proves the real renderer drew the screen.
const MIN_DISTINCT_COLORS: int = 8
const COLOR_SAMPLE_STEP: int = 24
## Short settles for the shots that photograph something mid-animation (a cast ripple, a
## card in flight). At 60 frames a second these are fractions of a second by design.
const EFFECT_SETTLE_FRAMES: int = 12
const FLIGHT_SETTLE_FRAMES: int = 16
const MERGE_FOLD_FRAMES: int = 14
const MERGE_REVEAL_FRAMES: int = 10
## Short settle for the bar shot, so the shield gain and the heal lead are still filling
## rather than finished while a landed hit's chip is up.
const BAR_SETTLE_FRAMES: int = 6
## How long the bar shot waits before a hit lands, in seconds: long enough for the chip
## and the flash to be on screen, short enough to still be mid-reaction.
const BAR_HIT_DELAY: float = 0.05
## How far into the death shatter the bar shot stops: the split, the beam and the flying
## shards are all still on screen at this point.
const SHATTER_SHOT_FRAMES: int = 6
## Stagger between two cards leaving the deck, in seconds, for the deal-in shot. Chosen
## so one frame catches several different points of the flight (see `_capture_card_flight`).
const FLIGHT_STAGGER: float = 0.08
const ARG_OUTPUT_DIR: String = "--output-dir"
## Runtime budgets sampled from Performance monitors on every shot. Hardware frame time is
## deliberately not gated: software GL on a CI runner is noisy, while these counters are
## deterministic and catch a node leak, a UI rebuild or an unbounded texture cache.
## Measured peak on the seeded capture: 1290 nodes, 397 draw calls, 360 MB static, 279 MB VRAM.
const MAX_ORPHAN_NODES: int = 0
const MAX_NODE_COUNT: int = 1600
const MAX_DRAW_CALLS: int = 500
const MAX_STATIC_MEMORY_MB: float = 512.0
const MAX_VIDEO_MEMORY_MB: float = 384.0
const BYTES_PER_MB: float = 1048576.0

#endregion

#region Private Variables
var _output_abs: String = ""
var _shots: Array[Dictionary] = []
var _failures: PackedStringArray = PackedStringArray()
var _peak: Dictionary[String, float] = {
	"fps": 0.0,
	"orphan_nodes": 0.0,
	"node_count": 0.0,
	"draw_calls": 0.0,
	"static_memory_mb": 0.0,
	"video_memory_mb": 0.0,
}
var _breached_budgets: Array[String] = []
#endregion

#region Lifecycle Methods
func _ready() -> void:
	_output_abs = ReportsDir.prepare(_output_dir())
	if _output_abs.is_empty():
		get_tree().quit(1)
		return
	await _capture()
#endregion

#region Private Methods
func _output_dir() -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in range(args.size()):
		if args[i] == ARG_OUTPUT_DIR and i + 1 < args.size():
			return args[i + 1]
	return OUTPUT_DIR

func _capture() -> void:
	var scene: BattleScene = _open_scene()
	if scene == null:
		_finish()
		return

	if await _wait_for_consent(scene):
		await _settle()
		_shot("01_consent_modal.png")
		scene.consent_popup.decide(false)
	else:
		_fail("the consent disclosure never opened (run without --headless)")

	if await _wait_for_board(scene):
		await _settle()
		_shot("02_battle_turn_start.png")
	else:
		_fail("the battle board never reached the player-action state")

	if await _show_ultimate_callout(scene):
		await _settle()
		_shot("03_ultimate_callout.png")
		scene.battle_overlay.dismiss_tooltip()
	else:
		_fail("no ally Ultimate orb was available for the callout shot")

	scene.debug_menu.open_menu()
	await _settle()
	_shot("04_debug_menu.png")
	if scene.debug_menu.show_tab("Flags"):
		await _settle()
		_shot("05_debug_flags.png")
	else:
		_fail("the debug palette has no Flags tab")
	scene.debug_menu.close_menu()

	scene.open_settings()
	await _settle()
	await _capture_general_tab(scene)
	if scene.settings_popup.show_tab(SoundTabView.TAB_TITLE):
		await _settle()
		_shot("05b_settings_sound.png")
	else:
		_fail("the settings window has no Sound tab")
	await _capture_graphics_tab(scene)
	await _capture_accessibility_tab(scene)
	await _capture_hotkeys_tab(scene)
	await _capture_controller_tab(scene)
	await _capture_unsaved_settings(scene)
	scene.settings_popup.cancel()

	await _capture_orb_states(scene)
	await _capture_cast_effects(scene)
	await _capture_card_flight(scene)
	await _capture_card_merge(scene)
	await _capture_unit_bars(scene)
	await _capture_pile_viewer(scene)
	await _capture_unit_inspector(scene)
	await _capture_inspector_keyword(scene)

	await scene.show_battle_result(true)
	await _settle()
	_shot("12_victory_cutscene.png")

	_finish()


func _capture_unsaved_settings(scene: BattleScene) -> void:
	var raw: Variant = scene.settings_popup.sound_view.sliders.get(AudioSettings.BUS_MUSIC)
	if not raw is HSlider:
		_fail("the settings window has no Music slider to dirty")
		return
	var music_slider: HSlider = raw
	music_slider.value = 40
	await _settle()
	_shot("05c_settings_unsaved.png")


func _capture_hotkeys_tab(scene: BattleScene) -> void:
	if not scene.settings_popup.show_tab(HotkeysTabView.TAB_TITLE):
		_fail("the settings window has no Hotkeys tab")
		return
	scene.hotkey_settings.set_quick_cast(HotkeySettings.ACTION_CARD_1, true)
	scene.settings_popup.refresh_hotkeys(scene.hotkey_settings)
	await _settle()
	_shot("05d_settings_hotkeys.png")


func _capture_general_tab(scene: BattleScene) -> void:
	if not scene.settings_popup.show_tab(GeneralTabView.TAB_TITLE):
		_fail("the settings window has no General tab")
		return
	await _settle()
	_shot("05a_settings_general.png")
	scene.settings_popup.general_view.language_dropdown.open()
	await _settle()
	_shot("05i_settings_language_list.png")
	scene.settings_popup.general_view.language_dropdown.close()
	await _settle()
	await _capture_general_preview(scene, "ja", "05j_settings_preview_japanese.png")
	await _capture_general_preview(scene, "zh_CN", "05k_settings_preview_chinese.png")
	await _capture_general_preview(scene, LanguageSettings.DEFAULT_LOCALE, "")


func _capture_general_preview(scene: BattleScene, locale: String, file_name: String) -> void:
	scene.general_options.settings.set_locale(locale)
	scene.general_options.apply_locale()
	scene.general_options.refresh()
	await _settle()
	if not file_name.is_empty():
		_shot(file_name)


func _capture_graphics_tab(scene: BattleScene) -> void:
	if not scene.settings_popup.show_tab(GraphicsTabView.TAB_TITLE):
		_fail("the settings window has no Graphics tab")
		return
	await _settle()
	_shot("05f_settings_graphics.png")
	scene.settings_popup.graphics_view.aspect_option.open()
	await _settle()
	_shot("05h_settings_dropdown.png")
	scene.settings_popup.graphics_view.aspect_option.close()
	await _settle()


func _capture_accessibility_tab(scene: BattleScene) -> void:
	if not scene.settings_popup.show_tab(AccessibilityTabView.TAB_TITLE):
		_fail("the settings window has no Accessibility tab")
		return
	await _settle()
	_shot("05g_settings_accessibility.png")


func _capture_controller_tab(scene: BattleScene) -> void:
	if not scene.settings_popup.show_tab(ControllerTabView.TAB_TITLE):
		_fail("the settings window has no Controller tab")
		return
	await _settle()
	_shot("05e_settings_controller.png")


func _capture_orb_states(scene: BattleScene) -> void:
	var allies: Array[UnitUI] = _unit_uis(scene, true)
	var enemies: Array[UnitUI] = _unit_uis(scene, false)
	if allies.is_empty() or enemies.is_empty():
		_fail("the board has no UnitUI nodes to charge")
		return

	_fill_moxie(allies[0])
	var enemy: UnitUI = enemies[0]
	enemy.unit.gain_moxie(maxi(0, enemy.unit.max_moxie - 6))
	var orb: MoxieOrbUI = _orb_for(scene, enemy.unit)
	if orb != null:
		orb.set_preview_gain(6)
	enemy.set_intent_ult_warning(true)

	await _settle()
	_shot("06_orb_states.png")


func _capture_cast_effects(scene: BattleScene) -> void:
	for orb: MoxieOrbUI in _orbs(scene):
		orb.play_cast_burst()
	scene.battle_overlay.get_skill_tooltip().show_callout(
		_callout_data(), Rect2(Vector2(1230.0, 300.0), Vector2(40.0, 40.0))
	)
	await _wait_frames(EFFECT_SETTLE_FRAMES)
	_shot("07_cast_effects.png")
	scene.battle_overlay.get_skill_tooltip().hide_callout()


func _capture_card_flight(scene: BattleScene) -> void:
	var cards: Array[CardUI] = []
	for child: Node in scene.hand_bar.cards_row.get_children():
		var ui: CardUI = child as CardUI
		if ui != null:
			cards.append(ui)
	if cards.is_empty():
		_fail("the hand is empty, so there is nothing to deal")
		return
	for i: int in range(cards.size()):
		cards[i].play_draw_animation(
			Vector2(700.0, -40.0), FLIGHT_STAGGER * float(i), i, cards.size()
		)
	await _wait_frames(FLIGHT_SETTLE_FRAMES)
	_shot("08_card_flight.png")
	await _settle()


func _capture_card_merge(scene: BattleScene) -> void:
	var state: GameState = scene.game_manager.state
	var pair: Array[Card] = _mergeable_pair(state.hand)
	if pair.is_empty():
		_fail("the seeded hand has no mergeable pair to photograph")
		return
	var merged: Card = state.try_merge(pair[0], pair[1])
	if merged == null:
		_fail("try_merge returned null for a mergeable pair")
		return
	scene.hand_bar.play_merge(pair[0], pair[1], merged, state.hand)
	await _wait_frames(MERGE_FOLD_FRAMES)
	_shot("09_card_merge_fold.png")
	await _wait_frames(MERGE_REVEAL_FRAMES)
	_shot("10_card_merge_reveal.png")
	await _settle()


func _mergeable_pair(hand: Array[Card]) -> Array[Card]:
	for i: int in range(hand.size()):
		if hand[i].is_double_merged:
			continue
		for j: int in range(i + 1, hand.size()):
			if not hand[j].is_double_merged:
				return [hand[i], hand[j]]
	return []


func _capture_unit_bars(scene: BattleScene) -> void:
	var allies: Array[UnitUI] = _unit_uis(scene, true)
	var enemies: Array[UnitUI] = _unit_uis(scene, false)
	if allies.is_empty():
		_fail("the board has no ally UnitUI to drive the health bar with")
		return

	_drive_shield_gain(allies[0])
	_drive_heal_and_badges(allies[mini(1, allies.size() - 1)])
	_drive_damage_chip(allies[mini(2, allies.size() - 1)])
	if enemies.size() >= 2:
		_drive_shield_absorbed_hit(enemies[1])

	await _wait_frames(BAR_SETTLE_FRAMES)
	if enemies.is_empty():
		_fail("the board has no enemy UnitUI to shatter")
	else:
		_drive_death_shatter(enemies[0])
		await _wait_frames(SHATTER_SHOT_FRAMES)
	_shot("11_unit_bars_and_badges.png")
	await _settle()


func _capture_pile_viewer(scene: BattleScene) -> void:
	var viewer: PileViewerBinding = scene.battle_overlay.pile_viewer
	if not viewer.open(PileViewerPopup.TAB_DECK):
		_fail("the top-bar deck stat did not open the pile viewer")
		return
	await _settle()
	_shot("13_pile_viewer.png")
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(scene)
	var tile: Control = viewer.popup.deck_grid.get_child(0) as Control
	if tile == null:
		_fail("the draw pile rendered no tile to hover")
		return
	driver.hover_control(tile)
	await _settle()
	_shot("14_pile_viewer_hover.png")
	driver.move_to(Vector2(2.0, 2.0))
	await _settle()
	viewer.close_if_open()
	await _settle()


# SHOT: the frame beside each row; gate 13 proves the click, this is the picture of the result.
func _capture_unit_inspector(scene: BattleScene) -> void:
	var inspector: UnitInspectorBinding = scene.battle_overlay.unit_inspector
	var allies: Array[UnitUI] = _unit_uis(scene, true)
	var enemies: Array[UnitUI] = _unit_uis(scene, false)
	if allies.is_empty() or enemies.is_empty():
		_fail("the board has no UnitUI to open the inspector on")
		return
	if not await _open_inspector(scene, inspector, allies[0]):
		return
	_shot("15_unit_inspector_ally.png")
	inspector.close_if_open()
	await _settle()
	var scaling: UnitUI = _scaling_kit_ally(allies)
	if scaling != null and await _open_inspector(scene, inspector, scaling):
		_shot("15b_unit_inspector_ally_scaling.png")
		inspector.close_if_open()
		await _settle()
	allies[0].unit.apply_status(Unit.STATUS_REGENERATION, 3)
	allies[0].unit.apply_status("gloom", 2)
	if await _open_inspector(scene, inspector, allies[0]):
		_shot("18_unit_inspector_statuses.png")
		inspector.close_if_open()
		await _settle()
	allies[0].unit.clear_statuses()
	await _settle()
	if not await _open_inspector(scene, inspector, enemies[0]):
		return
	_shot("16_unit_inspector_enemy.png")
	inspector.close_if_open()
	await _settle()


func _scaling_kit_ally(allies: Array[UnitUI]) -> UnitUI:
	for ally: UnitUI in allies:
		if ally.unit == null or ally.unit.data == null or ally.unit.data.skill_1 == null:
			continue
		if ally.unit.data.skill_1.description.contains("Highest Card"):
			return ally
	return null


# SHOT: the glossary card level with the term it explains, never over the face it describes.
func _capture_inspector_keyword(scene: BattleScene) -> void:
	var inspector: UnitInspectorBinding = scene.battle_overlay.unit_inspector
	var allies: Array[UnitUI] = _unit_uis(scene, true)
	if allies.is_empty():
		_fail("the board has no UnitUI to open the inspector on")
		return
	if not await _open_inspector(scene, inspector, allies[0]):
		return
	var panel: UnitInspectorPanel = inspector.popup
	var body: Control = panel.find_child("Body", true, false) as Control
	var frame: Rect2 = panel.frame_rect()
	if body == null:
		_fail("the frame drew no skill prose to link a term from")
		inspector.close_if_open()
		return
	var band: Rect2 = body.get_global_rect()
	panel.keyword_clicked.emit(
		"shield", Rect2(frame.position.x, band.position.y, frame.size.x, band.size.y)
	)
	await _settle()
	_shot("17_unit_inspector_keyword.png")
	inspector.close_if_open()
	await _settle()


func _open_inspector(
	scene: BattleScene, inspector: UnitInspectorBinding, ui: UnitUI
) -> bool:
	if not inspector.is_active(scene.game_manager.state):
		_fail("the unit_inspector flag is off, so there is no frame to photograph")
		return false
	var units: Dictionary[Unit, UnitUI] = _units_of(scene)
	var allies: Array[Unit] = []
	var enemies: Array[Unit] = []
	for unit: Unit in units.keys():
		if unit == null:
			continue
		if unit.is_ally:
			allies.append(unit)
		else:
			enemies.append(unit)
	var portraits: Dictionary[Unit, Texture2D] = _portraits_of(inspector, units)
	if not inspector.open_for(
		ui.unit, allies, enemies, portraits, AllyKitHitTest.body_rect(ui)
	):
		_fail("the inspector refused to open on %s" % ui.name)
		return false
	await _settle()
	if not inspector.is_open():
		_fail("the inspector did not stay open on %s" % ui.name)
		return false
	return true


func _portraits_of(
	inspector: UnitInspectorBinding, units: Dictionary[Unit, UnitUI]
) -> Dictionary[Unit, Texture2D]:
	var out: Dictionary[Unit, Texture2D] = {}
	if not inspector.portrait_source.is_valid():
		return out
	for unit: Unit in units.keys():
		var raw: Variant = inspector.portrait_source.call(units[unit], unit)
		if raw is Texture2D:
			var texture: Texture2D = raw
			out[unit] = texture
	return out


func _units_of(scene: BattleScene) -> Dictionary[Unit, UnitUI]:
	var out: Dictionary[Unit, UnitUI] = {}
	for ui: UnitUI in _unit_uis(scene, true):
		if ui != null and ui.unit != null:
			out[ui.unit] = ui
	for ui: UnitUI in _unit_uis(scene, false):
		if ui != null and ui.unit != null:
			out[ui.unit] = ui
	return out


func _drive_shield_gain(ui: UnitUI) -> void:
	if ui == null or ui.unit == null:
		return
	ui.unit.gain_shield(maxi(2, int(float(ui.unit.max_hp) / 3.0)))


func _drive_heal_and_badges(ui: UnitUI) -> void:
	if ui == null or ui.unit == null:
		return
	ui.unit.heal(ui.unit.missing_hp)
	ui.set_manual_statuses([
		{"id": "regeneration", "count": 2, "is_debuff": false},
		{"id": "gloom", "count": 120, "is_debuff": true},
	])


func _drive_damage_chip(ui: UnitUI) -> void:
	if ui == null or ui.unit == null:
		return
	ui.hit_flash_delay = BAR_HIT_DELAY
	ui.unit.take_damage(maxi(1, int(float(ui.unit.current_hp) / 4.0)))


func _drive_shield_absorbed_hit(ui: UnitUI) -> void:
	if ui == null or ui.unit == null:
		return
	ui.unit.gain_shield(maxi(2, int(float(ui.unit.max_hp) / 2.0)))
	ui.unit.take_damage(maxi(1, int(float(ui.unit.max_hp) / 4.0)))


func _drive_death_shatter(ui: UnitUI) -> void:
	if ui == null or ui.unit == null:
		return
	if ui.sprite != null and ui.sprite.get("death_animation_delay") != null:
		ui.sprite.set("death_animation_delay", 0.0)
	ui.unit.current_hp = 0


func _open_scene() -> BattleScene:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		_fail("cannot load %s" % SCENE_PATH)
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	if scene == null:
		_fail("the root of %s is not a BattleScene" % SCENE_PATH)
		return null
	scene.fixed_seed_override = SEED
	scene.consent_path_override = _output_abs.path_join(CONSENT_FILE_NAME)
	scene.audio_settings_path_override = _output_abs.path_join(AUDIO_FILE_NAME)
	scene.hotkey_settings_path_override = _fresh_scratch_path(HOTKEY_FILE_NAME)
	scene.controller_settings_path_override = _fresh_scratch_path(CONTROLLER_FILE_NAME)
	scene.display_settings_dir_override = _output_abs.path_join(DISPLAY_DIR_NAME)
	scene.language_settings_path_override = _fresh_scratch_path(LANGUAGE_FILE_NAME)
	_fresh_scratch_path(GameplaySettings.FILE_NAME)
	scene.flag_overrides = PlaytestFlags.defer_to_kill_switch(FORCED_FLAGS, DataLoader.db().flags)
	DirAccess.make_dir_recursive_absolute(scene.display_settings_dir_override)
	scene.steam_input_override = 0
	RunSaveStore.set_storage_override(RunSaveStore.clear_path(_fresh_scratch_path(SAVE_FILE_NAME)))
	add_child(scene)
	return scene


func _fresh_scratch_path(file_name: String) -> String:
	var path: String = _output_abs.path_join(file_name)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return path


func _wait_frames(count: int) -> void:
	for i: int in range(count):
		await RenderingServer.frame_post_draw


func _settle() -> void:
	await _wait_frames(SETTLE_FRAMES)


func _wait_for_consent(scene: BattleScene) -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		await RenderingServer.frame_post_draw
		if scene.consent_popup != null and scene.consent_popup.is_open():
			return true
	return false


func _wait_for_board(scene: BattleScene) -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		await RenderingServer.frame_post_draw
		if _board_is_ready(scene):
			return true
	return false


func _board_is_ready(scene: BattleScene) -> bool:
	if scene.game_manager == null or scene.game_manager.state == null:
		return false
	return scene.game_manager.state.hand.size() > 0


func _show_ultimate_callout(scene: BattleScene) -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		if scene.battle_overlay.show_ally_ultimate_callout(0):
			return true
		await RenderingServer.frame_post_draw
	return false


func _unit_uis(scene: BattleScene, allies: bool) -> Array[UnitUI]:
	var found: Array[UnitUI] = []
	var container: Node = scene.allies_container if allies else scene.enemies_container
	if container == null:
		return found
	for child: Node in container.get_children():
		var ui: UnitUI = child as UnitUI
		if ui != null:
			found.append(ui)
	return found


func _orbs(scene: BattleScene) -> Array[MoxieOrbUI]:
	var found: Array[MoxieOrbUI] = []
	for node: Node in scene.battle_overlay.find_children("*", "MoxieOrbUI", true, false):
		var orb: MoxieOrbUI = node as MoxieOrbUI
		if orb != null:
			found.append(orb)
	return found


func _orb_for(scene: BattleScene, unit: Unit) -> MoxieOrbUI:
	for orb: MoxieOrbUI in _orbs(scene):
		if orb.unit == unit:
			return orb
	return null


func _fill_moxie(ui: UnitUI) -> void:
	if ui == null or ui.unit == null:
		return
	ui.unit.gain_moxie(maxi(0, ui.unit.max_moxie - ui.unit.moxie))


func _callout_data() -> Dictionary:
	return {
		"header": "E1 · Normal Enemy",
		"subtitle": "Ultimate · 20 Moxie",
		"body": "Deal 6 Damage to all allies and apply [b]Gloom[/b] for 2 turns.",
		"footer": "Moxie: 14 / 20 (+6 roll preview)",
		"accent": Color(1.0, 0.34, 0.32),
	}



func _shot(file_name: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	if image == null:
		_fail("%s: the root viewport produced no image" % file_name)
		return
	if image.get_width() != WINDOW_SIZE.x or image.get_height() != WINDOW_SIZE.y:
		_fail("%s: expected %dx%d, got %dx%d" % [
			file_name,
			WINDOW_SIZE.x,
			WINDOW_SIZE.y,
			image.get_width(),
			image.get_height(),
		])
		return
	var path: String = _output_abs.path_join(file_name)
	var err: Error = image.save_png(path)
	if err != OK:
		_fail("%s: save_png failed (%s)" % [file_name, error_string(err)])
		return
	var distinct: int = _distinct_colors(image)
	if distinct < MIN_DISTINCT_COLORS:
		_fail("%s: only %d distinct sampled colours - the frame is blank" % [file_name, distinct])
		return
	_shots.append({
		"file": file_name,
		"width": image.get_width(),
		"height": image.get_height(),
		"bytes": _file_size(path),
		"sha256": FileAccess.get_sha256(path),
	})
	print("[snapshots] %s (%d distinct colours)" % [file_name, distinct])
	_sample_metrics(file_name)


func _distinct_colors(image: Image) -> int:
	var seen: Dictionary = {}
	var y: int = 0
	while y < image.get_height():
		var x: int = 0
		while x < image.get_width():
			seen[image.get_pixel(x, y).to_rgba32()] = true
			x += COLOR_SAMPLE_STEP
		y += COLOR_SAMPLE_STEP
	return seen.size()


func _file_size(path: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 0
	var size: int = file.get_length()
	file.close()
	return size


func _write_manifest() -> void:
	var manifest: Dictionary = {
		"seed": SEED,
		"window": {"width": WINDOW_SIZE.x, "height": WINDOW_SIZE.y},
		"shots": _shots,
		"metrics": _metrics_payload(),
		"failures": _failures,
	}
	var file: FileAccess = FileAccess.open(_output_abs.path_join(MANIFEST_NAME), FileAccess.WRITE)
	if file == null:
		_fail("cannot write %s" % MANIFEST_NAME)
		return
	file.store_string(JSON.stringify(manifest, "  "))
	file.close()


func _sample_metrics(file_name: String) -> void:
	var static_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / BYTES_PER_MB
	var video_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / BYTES_PER_MB
	var samples: Dictionary[String, float] = {
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"orphan_nodes": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"node_count": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"static_memory_mb": static_mb,
		"video_memory_mb": video_mb,
	}
	for key: String in samples.keys():
		_peak[key] = maxf(_peak[key], samples[key])
	_check_budget(file_name, "orphan_nodes", samples["orphan_nodes"], float(MAX_ORPHAN_NODES))
	_check_budget(file_name, "node_count", samples["node_count"], float(MAX_NODE_COUNT))
	_check_budget(file_name, "draw_calls", samples["draw_calls"], float(MAX_DRAW_CALLS))
	_check_budget(file_name, "static_memory_mb", static_mb, MAX_STATIC_MEMORY_MB)
	_check_budget(file_name, "video_memory_mb", video_mb, MAX_VIDEO_MEMORY_MB)


func _check_budget(file_name: String, key: String, value: float, limit: float) -> void:
	if value <= limit:
		return
	if _breached_budgets.has(key):
		return
	_breached_budgets.append(key)
	_fail("budget %s exceeded at %s: %.2f > %.2f" % [key, file_name, value, limit])


func _metrics_payload() -> Dictionary:
	return {
		"peak": {
			"fps": snappedf(_peak["fps"], 0.01),
			"orphan_nodes": int(_peak["orphan_nodes"]),
			"node_count": int(_peak["node_count"]),
			"draw_calls": int(_peak["draw_calls"]),
			"static_memory_mb": snappedf(_peak["static_memory_mb"], 0.01),
			"video_memory_mb": snappedf(_peak["video_memory_mb"], 0.01),
		},
		"budget": {
			"orphan_nodes": MAX_ORPHAN_NODES,
			"node_count": MAX_NODE_COUNT,
			"draw_calls": MAX_DRAW_CALLS,
			"static_memory_mb": MAX_STATIC_MEMORY_MB,
			"video_memory_mb": MAX_VIDEO_MEMORY_MB,
		},
	}


func _fail(message: String) -> void:
	_failures.append(message)
	push_error("[snapshots] %s" % message)


func _finish() -> void:
	_write_manifest()
	if _failures.is_empty():
		print("[snapshots] %d shot(s) written to %s" % [_shots.size(), _output_dir()])
		get_tree().quit(0)
		return
	print("[snapshots] FAILED: %d problem(s)" % _failures.size())
	get_tree().quit(1)
#endregion
